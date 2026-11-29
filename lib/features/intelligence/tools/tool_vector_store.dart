import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../../../data/app_database.dart';

class ToolVectorMatch {
  const ToolVectorMatch({required this.toolId, required this.score});

  final String toolId;
  final double score;
}

// Persistent vector storage backed by sqlite-vec (vec0) with a BLOB fallback
// when the native vec0 extension is unavailable (such as in unit tests).
class ToolVectorStore {
  ToolVectorStore(this.db, {this.dimensions = 768});

  final AppDatabase db;
  final int dimensions;

  bool _initialized = false;
  bool _usesVec0 = false;

  bool get usesVec0 => _usesVec0;

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    try {
      await db.customStatement(
        'CREATE VIRTUAL TABLE IF NOT EXISTS tool_embeddings USING vec0('
        'tool_id TEXT PRIMARY KEY, '
        'embedding FLOAT[$dimensions]'
        ')',
      );
      _usesVec0 = true;
    } on Object {
      _usesVec0 = false;
      await db.customStatement(
        'CREATE TABLE IF NOT EXISTS tool_embeddings_fallback ('
        'tool_id TEXT PRIMARY KEY, '
        'dimensions INTEGER NOT NULL, '
        'embedding BLOB NOT NULL'
        ')',
      );
    }
    _initialized = true;
  }

  Future<void> upsertEmbedding(String toolId, Float32List vector) async {
    await ensureInitialized();
    final bytes = _toBytes(vector);
    if (_usesVec0) {
      await db.customStatement(
        'DELETE FROM tool_embeddings WHERE tool_id = ?',
        [toolId],
      );
      await db.customStatement(
        'INSERT INTO tool_embeddings(tool_id, embedding) VALUES (?, ?)',
        [toolId, bytes],
      );
      return;
    }
    await db.customStatement(
      'INSERT OR REPLACE INTO tool_embeddings_fallback '
      '(tool_id, dimensions, embedding) VALUES (?, ?, ?)',
      [toolId, vector.length, bytes],
    );
  }

  Future<void> deleteEmbedding(String toolId) async {
    await ensureInitialized();
    final table = _usesVec0 ? 'tool_embeddings' : 'tool_embeddings_fallback';
    await db.customStatement(
      'DELETE FROM $table WHERE tool_id = ?',
      [toolId],
    );
  }

  Future<Set<String>> indexedToolIds() async {
    await ensureInitialized();
    final table = _usesVec0 ? 'tool_embeddings' : 'tool_embeddings_fallback';
    final rows = await db.customSelect('SELECT tool_id FROM $table').get();
    return {for (final row in rows) row.read<String>('tool_id')};
  }

  Future<List<ToolVectorMatch>> searchNearest(
    Float32List queryVector, {
    int limit = 5,
    Set<String>? allowedToolIds,
  }) async {
    await ensureInitialized();
    if (limit <= 0) return const [];

    if (_usesVec0) {
      final k = allowedToolIds == null ? limit : math.max(limit * 4, 30);
      final rows = await db
          .customSelect(
            'SELECT tool_id, distance FROM tool_embeddings '
            'WHERE embedding MATCH ? AND k = ? ORDER BY distance',
            variables: [
              Variable.withBlob(_toBytes(queryVector)),
              Variable.withInt(k),
            ],
          )
          .get();
      final matches = <ToolVectorMatch>[];
      for (final row in rows) {
        final id = row.read<String>('tool_id');
        if (allowedToolIds != null && !allowedToolIds.contains(id)) continue;
        final distance = row.read<double>('distance');
        matches.add(ToolVectorMatch(toolId: id, score: 1.0 / (1.0 + distance)));
        if (matches.length >= limit) break;
      }
      return matches;
    }

    final rows = await db
        .customSelect(
          'SELECT tool_id, embedding FROM tool_embeddings_fallback',
        )
        .get();
    final scored = <ToolVectorMatch>[];
    for (final row in rows) {
      final id = row.read<String>('tool_id');
      if (allowedToolIds != null && !allowedToolIds.contains(id)) continue;
      final blob = row.read<Uint8List>('embedding');
      final vector = _fromBytes(blob);
      final score = _cosineSimilarity(queryVector, vector);
      scored.add(ToolVectorMatch(toolId: id, score: score));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    if (scored.length <= limit) return scored;
    return scored.sublist(0, limit);
  }

  Uint8List _toBytes(Float32List vector) {
    return Uint8List.fromList(
      Uint8List.view(vector.buffer, vector.offsetInBytes, vector.lengthInBytes),
    );
  }

  Float32List _fromBytes(Uint8List bytes) {
    final aligned = Uint8List.fromList(bytes);
    return aligned.buffer.asFloat32List();
  }

  double _cosineSimilarity(Float32List a, Float32List b) {
    final len = math.min(a.length, b.length);
    if (len == 0) return 0;
    var dot = 0.0;
    var normA = 0.0;
    var normB = 0.0;
    for (var i = 0; i < len; i++) {
      final av = a[i];
      final bv = b[i];
      dot += av * bv;
      normA += av * av;
      normB += bv * bv;
    }
    if (normA == 0 || normB == 0) return 0;
    return dot / (math.sqrt(normA) * math.sqrt(normB));
  }
}
