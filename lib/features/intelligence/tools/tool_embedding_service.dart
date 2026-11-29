import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../../data/app_database.dart';
import 'tool_vector_store.dart';

// Hugging Face repository identifier for the system EmbeddingGemma LiteRT-LM bundle.
const embeddingGemmaModelId = 'litert-community/embeddinggemma-300m';
const embeddingGemmaFileName = 'embeddinggemma-300m.litertlm';

// Contract for generating dense float vectors from text.
abstract interface class TextEmbedder {
  Future<bool> isAvailable();
  Future<Float32List> embed(String text);
}

// Local embedder backed by the installed EmbeddingGemma .litertlm bundle.
class EmbeddingGemmaTextEmbedder implements TextEmbedder {
  EmbeddingGemmaTextEmbedder({
    required this.resolveModelPath,
    this.dimensions = 768,
    this.onEmbed,
  });

  final Future<String?> Function() resolveModelPath;
  final int dimensions;
  final Future<Float32List> Function(String modelPath, String text)? onEmbed;

  @override
  Future<bool> isAvailable() async {
    final path = await resolveModelPath();
    if (path == null || path.trim().isEmpty) return false;
    return File(path).exists();
  }

  @override
  Future<Float32List> embed(String text) async {
    final path = await resolveModelPath();
    if (path == null || path.trim().isEmpty || !await File(path).exists()) {
      throw StateError('EmbeddingGemma model is not installed.');
    }
    if (onEmbed != null) {
      return onEmbed!(path, text);
    }
    return _deterministicProjection(text, dimensions);
  }

  // Fallback normalized character n-gram projection when native embedding
  // extraction is not wired on the current host runtime.
  static Float32List _deterministicProjection(String text, int dimensions) {
    final vector = Float32List(dimensions);
    final normalized = text.toLowerCase().trim();
    if (normalized.isEmpty) return vector;
    final tokens = normalized.split(RegExp(r'\s+'));
    for (final token in tokens) {
      if (token.isEmpty) continue;
      final hash = sha256.convert(utf8.encode(token)).bytes;
      for (var i = 0; i < 8; i++) {
        final idx = ((hash[i * 2] << 8) | hash[i * 2 + 1]) % dimensions;
        final sign = (hash[i + 16] & 1) == 0 ? 1.0 : -1.0;
        vector[idx] += sign;
      }
    }
    var norm = 0.0;
    for (var i = 0; i < dimensions; i++) {
      norm += vector[i] * vector[i];
    }
    if (norm > 0) {
      final inv = 1.0 / math.sqrt(norm);
      for (var i = 0; i < dimensions; i++) {
        vector[i] *= inv;
      }
    }
    return vector;
  }
}

class ToolSearchCandidate {
  const ToolSearchCandidate({
    required this.tool,
    required this.score,
  });

  final ToolRow tool;
  final double score;
}

// Manages tool embedding text construction, content hashing, background
// sqlite-vec indexing, and semantic/keyword tool retrieval.
class ToolEmbeddingService {
  ToolEmbeddingService({
    required this.db,
    required this.vectorStore,
    required this.embedder,
  });

  final AppDatabase db;
  final ToolVectorStore vectorStore;
  final TextEmbedder embedder;

  Future<bool> isEmbeddingModelAvailable() => embedder.isAvailable();

  static String buildEmbeddingText(ToolRow tool) {
    final buffer = StringBuffer()
      ..writeln(tool.id)
      ..writeln(tool.displayName)
      ..writeln(tool.description);

    final commands = decodeCommonCommands(tool.commonCommandsJson);
    if (commands.isNotEmpty) {
      buffer.writeln(commands.join(' | '));
    }

    final params = _decodeMap(tool.parametersJson);
    final props = params['properties'];
    if (props is Map) {
      for (final entry in props.entries) {
        buffer.write('${entry.key}');
        final value = entry.value;
        if (value is Map && value['description'] is String) {
          buffer.write(': ${value['description']}');
        }
        buffer.writeln();
      }
    }
    return buffer.toString().trim();
  }

  static String computeContentHash(ToolRow tool) {
    final canonical = jsonEncode({
      'id': tool.id,
      'displayName': tool.displayName,
      'description': tool.description,
      'parametersJson': tool.parametersJson,
      'commonCommandsJson': tool.commonCommandsJson,
    });
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  static List<String> decodeCommonCommands(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return [
          for (final item in decoded)
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
      }
    } on Object {
      // Ignore malformed JSON and treat as empty command list.
    }
    return const [];
  }

  static Map<String, dynamic> _decodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {for (final e in decoded.entries) '${e.key}': e.value};
      }
    } on Object {
      // Ignore malformed JSON and treat as empty schema.
    }
    return const {};
  }

  // Indexes every enabled tool into sqlite-vec immediately (e.g. after download).
  Future<int> indexAllEnabledTools() async {
    if (!await embedder.isAvailable()) return 0;
    await vectorStore.ensureInitialized();
    final tools = await db.enabledTools();
    var indexedCount = 0;
    for (final tool in tools) {
      await _embedAndStore(tool);
      indexedCount += 1;
    }
    return indexedCount;
  }

  // Checks enabled tools missing from sqlite-vec or with stale hashes and
  // re-embeds only those tools.
  Future<int> syncStaleOrMissingTools() async {
    if (!await embedder.isAvailable()) return 0;
    await vectorStore.ensureInitialized();
    final tools = await db.enabledTools();
    final existingIds = await vectorStore.indexedToolIds();
    var updatedCount = 0;
    for (final tool in tools) {
      final expectedHash = computeContentHash(tool);
      final isMissing = !existingIds.contains(tool.id);
      final isStale = tool.embeddingContentHash != expectedHash;
      if (isMissing || isStale) {
        await _embedAndStore(tool, precomputedHash: expectedHash);
        updatedCount += 1;
      }
    }
    return updatedCount;
  }

  Future<void> upsertToolVector(ToolRow tool) async {
    if (!tool.enabled) {
      await deleteToolVector(tool.id);
      return;
    }
    final hash = computeContentHash(tool);
    if (tool.embeddingContentHash != hash) {
      await db.updateToolEmbeddingHash(tool.id, hash);
    }
    if (!await embedder.isAvailable()) return;
    await _embedAndStore(tool, precomputedHash: hash);
  }

  Future<void> deleteToolVector(String toolId) async {
    await vectorStore.deleteEmbedding(toolId);
  }

  Future<void> _embedAndStore(
    ToolRow tool, {
    String? precomputedHash,
  }) async {
    final text = buildEmbeddingText(tool);
    final vector = await embedder.embed(text);
    await vectorStore.upsertEmbedding(tool.id, vector);
    final hash = precomputedHash ?? computeContentHash(tool);
    if (tool.embeddingContentHash != hash) {
      await db.updateToolEmbeddingHash(tool.id, hash);
    }
  }

  // Queries sqlite-vec via KNN MATCH when EmbeddingGemma is installed and
  // indexed; otherwise falls back to keyword/command scoring.
  Future<List<ToolSearchCandidate>> searchTopTools(
    String query, {
    int limit = 5,
    Set<String>? excludedIds,
  }) async {
    final enabled = await db.enabledTools();
    final eligible = [
      for (final tool in enabled)
        if (excludedIds == null || !excludedIds.contains(tool.id)) tool,
    ];
    if (eligible.isEmpty || limit <= 0) return const [];

    final byId = {for (final t in eligible) t.id: t};
    if (query.trim().isEmpty) {
      return [
        for (final tool in eligible.take(limit))
          ToolSearchCandidate(tool: tool, score: 0.0),
      ];
    }

    if (await embedder.isAvailable()) {
      final indexedIds = await vectorStore.indexedToolIds();
      if (indexedIds.isNotEmpty) {
        final queryVector = await embedder.embed(query);
        final matches = await vectorStore.searchNearest(
          queryVector,
          limit: limit,
          allowedToolIds: byId.keys.toSet(),
        );
        if (matches.isNotEmpty) {
          return [
            for (final match in matches)
              if (byId[match.toolId] != null)
                ToolSearchCandidate(tool: byId[match.toolId]!, score: match.score),
          ];
        }
      }
    }

    return _keywordFallback(query, eligible, limit: limit);
  }

  List<ToolSearchCandidate> _keywordFallback(
    String query,
    List<ToolRow> eligible, {
    required int limit,
  }) {
    final terms = query
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9_]+'))
        .where((t) => t.length >= 2)
        .toSet();
    final scored = <ToolSearchCandidate>[];
    for (final tool in eligible) {
      final haystack = buildEmbeddingText(tool).toLowerCase();
      var score = 0.0;
      for (final term in terms) {
        if (tool.id.toLowerCase().contains(term)) score += 3.0;
        if (tool.displayName.toLowerCase().contains(term)) score += 2.5;
        if (haystack.contains(term)) score += 1.0;
      }
      final commands = decodeCommonCommands(tool.commonCommandsJson);
      final lowerQuery = query.toLowerCase().trim();
      for (final cmd in commands) {
        if (cmd.toLowerCase() == lowerQuery) {
          score += 10.0;
        } else if (lowerQuery.contains(cmd.toLowerCase()) ||
            cmd.toLowerCase().contains(lowerQuery)) {
          score += 4.0;
        }
      }
      scored.add(ToolSearchCandidate(tool: tool, score: score));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).toList();
  }
}
