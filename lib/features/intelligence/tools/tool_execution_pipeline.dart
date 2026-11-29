import 'dart:async';
import 'dart:convert';

import '../models/ai_request.dart';
import '../models/ai_response.dart';
import '../models/task_registry.dart';
import '../models/tool_models.dart';
import 'tool_embedding_service.dart';
import 'tool_registry.dart';

const searchToolsName = 'search_tools';

const ToolDefinition searchToolsDefinition = ToolDefinition(
  name: searchToolsName,
  description:
      'Search all enabled tools by capability or action description to unlock their schemas for immediate execution.',
  parameters: {
    'type': 'object',
    'properties': {
      'query': {
        'type': 'string',
        'description':
            'Natural-language description of the capability or action needed.',
      },
      'limit': {
        'type': 'integer',
        'description': 'Maximum number of matching tools to return (default 5).',
      },
    },
    'required': ['query'],
  },
);

// Executes the two-path tool pipeline:
// Path A (EmbeddingGemma installed + useEmbeddingBeforeRegex == true):
//   embed -> sqlite-vec top-5 -> deterministic match on top-5 -> LLM with top-5 + search_tools
// Path B (EmbeddingGemma missing OR useEmbeddingBeforeRegex == false):
//   deterministic match on full catalog -> keyword top-5 + search_tools -> LLM
class ToolExecutionPipeline {
  ToolExecutionPipeline({
    required this.registry,
    this.embeddingService,
    this.resolveUseEmbeddingBeforeRegex,
    this.maxTurns = 8,
    this.topK = 5,
    this.onToolInvoked,
  });

  final ToolRegistry registry;
  final ToolEmbeddingService? embeddingService;
  final FutureOr<bool> Function()? resolveUseEmbeddingBeforeRegex;
  final int maxTurns;
  final int topK;
  final FutureOr<void> Function()? onToolInvoked;

  Future<({ToolCall? deterministicCall, List<ToolDefinition> initialTools})>
  _prepareRouting(AiRequest request, String lastUserText) async {
    final embeddingAvailable =
        embeddingService != null &&
        await embeddingService!.isEmbeddingModelAvailable();
    final useEmbeddingFirst =
        embeddingAvailable &&
        (await resolveUseEmbeddingBeforeRegex?.call() ?? true);

    List<ToolSearchCandidate> precomputedCandidates = const [];

    if (useEmbeddingFirst && lastUserText.isNotEmpty) {
      // Path A: embed user message -> sqlite-vec top-5 -> regex/commands only on top-5.
      precomputedCandidates = await embeddingService!.searchTopTools(
        lastUserText,
        limit: topK,
      );
      final shortlistIds = {for (final c in precomputedCandidates) c.tool.id};
      final deterministicCall = registry.matchDeterministic(
        lastUserText,
        allowedToolIds: shortlistIds,
      );
      if (deterministicCall != null) {
        return (deterministicCall: deterministicCall, initialTools: const <ToolDefinition>[]);
      }
    } else if (lastUserText.isNotEmpty) {
      // Path B: regex/commands across all enabled deterministic tools.
      final deterministicCall = registry.matchDeterministic(lastUserText);
      if (deterministicCall != null) {
        return (deterministicCall: deterministicCall, initialTools: const <ToolDefinition>[]);
      }
    }

    if (request.tools.isNotEmpty) {
      return (
        deterministicCall: null,
        initialTools: List<ToolDefinition>.from(request.tools),
      );
    }

    final selected = <ToolDefinition>[];
    final seenNames = <String>{};

    final candidates = precomputedCandidates.isNotEmpty
        ? precomputedCandidates
        : (embeddingService != null
              ? await embeddingService!.searchTopTools(lastUserText, limit: topK)
              : const <ToolSearchCandidate>[]);

    for (final candidate in candidates) {
      final registered = registry.find(candidate.tool.id);
      if (registered == null || !registered.enabled || registered.isInternal) {
        continue;
      }
      if (seenNames.add(registered.definition.name)) {
        selected.add(registered.definition);
      }
    }

    if (selected.isEmpty) {
      for (final def in registry.userVisibleDefinitions.take(topK)) {
        if (seenNames.add(def.name)) {
          selected.add(def);
        }
      }
    }

    for (final internalDef in registry.internalDefinitions) {
      if (seenNames.add(internalDef.name)) {
        selected.add(internalDef);
      }
    }
    if (seenNames.add(searchToolsDefinition.name)) {
      selected.add(searchToolsDefinition);
    }

    return (deterministicCall: null, initialTools: selected);
  }

  Future<ToolResult> _executeWithSearchSupport(
    ToolCall call, {
    required List<ToolDefinition> activeTools,
    required bool searchToolsUsed,
    required void Function() markSearchToolsUsed,
  }) async {
    if (call.name != searchToolsName) {
      await onToolInvoked?.call();
      return registry.execute(call);
    }

    if (searchToolsUsed) {
      return ToolResult(
        toolCallId: call.id,
        toolName: call.name,
        result: {
          'tools': const <Map<String, dynamic>>[],
          'note': 'search_tools may only be called once per user message.',
        },
      );
    }
    markSearchToolsUsed();

    final query = '${call.arguments['query'] ?? ''}'.trim();
    final rawLimit = call.arguments['limit'];
    final limit = rawLimit is int
        ? rawLimit.clamp(1, 10)
        : (rawLimit is num ? rawLimit.toInt().clamp(1, 10) : topK);

    final matched = <Map<String, dynamic>>[];
    final existingNames = {for (final t in activeTools) t.name};

    if (embeddingService != null) {
      final candidates = await embeddingService!.searchTopTools(
        query,
        limit: limit,
      );
      for (final candidate in candidates) {
        final registered = registry.find(candidate.tool.id);
        if (registered == null || !registered.enabled || registered.isInternal) {
          continue;
        }
        if (existingNames.add(registered.definition.name)) {
          activeTools.add(registered.definition);
        }
        matched.add({
          'name': registered.definition.name,
          'displayName': candidate.tool.displayName,
          'description': registered.definition.description,
        });
      }
    } else {
      final lowerTerms = query
          .toLowerCase()
          .split(RegExp(r'[^a-z0-9_]+'))
          .where((t) => t.length >= 2)
          .toSet();
      final scored = <(RegisteredTool, int)>[];
      for (final tool in registry.allTools) {
        if (!tool.enabled || tool.isInternal) continue;
        final haystack =
            '${tool.definition.name} ${tool.displayName ?? ''} ${tool.definition.description} ${tool.commonCommands.join(' ')}'
                .toLowerCase();
        var score = 0;
        for (final term in lowerTerms) {
          if (haystack.contains(term)) score += 1;
        }
        scored.add((tool, score));
      }
      scored.sort((a, b) => b.$2.compareTo(a.$2));
      for (final entry in scored.take(limit)) {
        final tool = entry.$1;
        if (existingNames.add(tool.definition.name)) {
          activeTools.add(tool.definition);
        }
        matched.add({
          'name': tool.definition.name,
          'displayName': tool.displayName ?? tool.definition.name,
          'description': tool.definition.description,
        });
      }
    }

    return ToolResult(
      toolCallId: call.id,
      toolName: call.name,
      result: {'tools': matched},
    );
  }

  Future<AiResponse> run({
    required AiRequest request,
    required Future<AiResponse> Function(AiRequest request) generate,
  }) async {
    final task = request.requestedTask;
    if (task != null && task != AiTaskId.textGeneration) {
      return generate(request.copyWith(tools: const []));
    }

    final lastUserText = _lastUserText(request.messages);
    final prep = await _prepareRouting(request, lastUserText);

    if (prep.deterministicCall != null) {
      await onToolInvoked?.call();
      final result = await registry.execute(prep.deterministicCall!);
      return AiResponse(
        text: jsonEncode(result.result),
        modelId: request.modelId ?? '',
        latency: Duration.zero,
        toolCalls: [prep.deterministicCall!],
        metadata: const {'tool_layer': 'deterministic'},
      );
    }

    final activeTools = List<ToolDefinition>.from(prep.initialTools);
    var workingMessages = List<AiMessage>.from(request.messages);
    var searchToolsUsed = false;

    var turn = 0;
    while (true) {
      final turnRequest = request.copyWith(
        messages: workingMessages,
        tools: List<ToolDefinition>.unmodifiable(activeTools),
      );
      final response = await generate(turnRequest);
      if (response.toolCalls.isEmpty || turn >= maxTurns) {
        return response;
      }
      final results = <ToolResult>[];
      for (final call in response.toolCalls) {
        results.add(
          await _executeWithSearchSupport(
            call,
            activeTools: activeTools,
            searchToolsUsed: searchToolsUsed,
            markSearchToolsUsed: () => searchToolsUsed = true,
          ),
        );
      }
      workingMessages = [
        ...workingMessages,
        AiMessage.assistant(
          response.text,
          toolCalls: response.toolCalls,
          providerMetadata: response.providerMetadata,
        ),
        AiMessage.tool(results),
      ];
      turn += 1;
    }
  }

  Stream<AiResponse> stream({
    required AiRequest request,
    required Stream<AiResponse> Function(AiRequest request) streamGenerate,
  }) async* {
    final task = request.requestedTask;
    if (task != null && task != AiTaskId.textGeneration) {
      yield* streamGenerate(request.copyWith(tools: const []));
      return;
    }

    final lastUserText = _lastUserText(request.messages);
    final prep = await _prepareRouting(request, lastUserText);

    if (prep.deterministicCall != null) {
      await onToolInvoked?.call();
      final result = await registry.execute(prep.deterministicCall!);
      yield AiResponse(
        text: jsonEncode(result.result),
        modelId: request.modelId ?? '',
        latency: Duration.zero,
        toolCalls: [prep.deterministicCall!],
        metadata: const {'tool_layer': 'deterministic'},
      );
      return;
    }

    final activeTools = List<ToolDefinition>.from(prep.initialTools);
    var workingMessages = List<AiMessage>.from(request.messages);
    var searchToolsUsed = false;

    var turn = 0;
    while (true) {
      final turnRequest = request.copyWith(
        messages: workingMessages,
        tools: List<ToolDefinition>.unmodifiable(activeTools),
      );
      AiResponse? lastSnapshot;
      await for (final snapshot in streamGenerate(turnRequest)) {
        lastSnapshot = snapshot;
        if (snapshot.toolCalls.isEmpty) {
          yield snapshot;
        }
      }
      final finalResponse = lastSnapshot;
      if (finalResponse == null ||
          finalResponse.toolCalls.isEmpty ||
          turn >= maxTurns) {
        if (finalResponse != null && finalResponse.toolCalls.isNotEmpty) {
          yield finalResponse;
        }
        return;
      }
      final results = <ToolResult>[];
      for (final call in finalResponse.toolCalls) {
        yield AiResponse(
          text: finalResponse.text,
          modelId: finalResponse.modelId,
          latency: finalResponse.latency,
          metadata: {'tool_status': 'running', 'tool_name': call.name},
        );
        results.add(
          await _executeWithSearchSupport(
            call,
            activeTools: activeTools,
            searchToolsUsed: searchToolsUsed,
            markSearchToolsUsed: () => searchToolsUsed = true,
          ),
        );
      }
      yield AiResponse(
        text: finalResponse.text,
        modelId: finalResponse.modelId,
        latency: finalResponse.latency,
        metadata: {'tool_status': 'completed'},
      );
      workingMessages = [
        ...workingMessages,
        AiMessage.assistant(
          finalResponse.text,
          toolCalls: finalResponse.toolCalls,
          providerMetadata: finalResponse.providerMetadata,
        ),
        AiMessage.tool(results),
      ];
      turn += 1;
    }
  }

  String _lastUserText(List<AiMessage> messages) {
    for (var i = messages.length - 1; i >= 0; i--) {
      if (messages[i].role == AiRole.user) return messages[i].text;
    }
    return '';
  }
}
