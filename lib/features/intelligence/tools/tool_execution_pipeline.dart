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
//   embed -> sqlite-vec top-5 -> deterministic match on top-5 -> LLM with top-5 + @mentions + search_tools
// Path B (EmbeddingGemma missing OR useEmbeddingBeforeRegex == false, default):
//   deterministic match on full catalog -> LLM with only @mentioned tools + search_tools
class ToolExecutionPipeline {
  ToolExecutionPipeline({
    required this.registry,
    this.embeddingService,
    this.resolveUseEmbeddingBeforeRegex,
    this.maxTurns = 8,
    this.topK = 5,
    this.onToolInvoked,
    this.onToolUsed,
  });

  final ToolRegistry registry;
  final ToolEmbeddingService? embeddingService;
  final FutureOr<bool> Function()? resolveUseEmbeddingBeforeRegex;
  final int maxTurns;
  final int topK;
  final FutureOr<void> Function()? onToolInvoked;
  final FutureOr<void> Function(String toolId)? onToolUsed;

  static final RegExp _mentionPattern = RegExp(
    r'(?:^|\s)@([a-z][a-z0-9_]{1,63})(?=\s|$|[.,!?;:])',
  );

  static List<String> extractMentionedToolIds(String text) {
    if (text.isEmpty) return const [];
    final ids = <String>[];
    final seen = <String>{};
    for (final match in _mentionPattern.allMatches(text)) {
      final id = match.group(1);
      if (id != null && seen.add(id)) {
        ids.add(id);
      }
    }
    return ids;
  }

  Future<({ToolCall? deterministicCall, List<ToolDefinition> initialTools})>
  _prepareRouting(AiRequest request, String lastUserText) async {
    final embeddingAvailable =
        embeddingService != null &&
        await embeddingService!.isEmbeddingModelAvailable();
    final useEmbeddingFirst =
        embeddingAvailable &&
        (await resolveUseEmbeddingBeforeRegex?.call() ?? false);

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

    final mentionedIds = extractMentionedToolIds(lastUserText);
    if (request.tools.isNotEmpty) {
      final initial = List<ToolDefinition>.from(request.tools);
      final existing = {for (final t in initial) t.name};
      for (final id in mentionedIds) {
        final registered = registry.find(id);
        if (registered != null &&
            registered.enabled &&
            !registered.isInternal &&
            existing.add(registered.definition.name)) {
          initial.add(registered.definition);
        }
      }
      return (deterministicCall: null, initialTools: initial);
    }

    final selected = <ToolDefinition>[];
    final seenNames = <String>{};

    // Always inject explicitly @mentioned tools so the LLM can one-shot call them.
    for (final id in mentionedIds) {
      final registered = registry.find(id);
      if (registered == null || !registered.enabled || registered.isInternal) {
        continue;
      }
      if (seenNames.add(registered.definition.name)) {
        selected.add(registered.definition);
      }
    }

    // Only pre-inject semantic shortlist when EmbeddingGemma routing is explicitly enabled.
    if (useEmbeddingFirst) {
      for (final candidate in precomputedCandidates) {
        final registered = registry.find(candidate.tool.id);
        if (registered == null || !registered.enabled || registered.isInternal) {
          continue;
        }
        if (seenNames.add(registered.definition.name)) {
          selected.add(registered.definition);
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
      await onToolUsed?.call(call.name);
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
      try {
        final candidates = await embeddingService!.searchTopTools(
          query,
          limit: limit,
        );
        for (final candidate in candidates) {
          final registered = registry.find(candidate.tool.id);
          if (registered == null ||
              !registered.enabled ||
              registered.isInternal) {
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
      } on Object {
        // Fall through to in-memory registry search below.
      }
    }

    if (matched.isEmpty) {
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
      // Prefer tools that actually match at least one term; fall back to
      // top-scored entries only when nothing matched at all.
      final positiveScored = scored.where((e) => e.$2 > 0).toList();
      final pool = positiveScored.isNotEmpty ? positiveScored : scored;
      for (final entry in pool.take(limit)) {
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
      await onToolUsed?.call(prep.deterministicCall!.name);
      final result = await registry.execute(prep.deterministicCall!);
      final rawToolResponse = result.result['tool_response'];
      final responseText =
          rawToolResponse is String && rawToolResponse.trim().isNotEmpty
          ? rawToolResponse.trim()
          : jsonEncode(result.result);
      return AiResponse(
        text: responseText,
        modelId: request.modelId ?? '',
        latency: Duration.zero,
        toolCalls: [prep.deterministicCall!],
        metadata: {
          'tool_layer': 'deterministic',
          'tool_result': jsonEncode(result.result),
        },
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
      final call = prep.deterministicCall!;
      final callId = call.id ?? '${call.name}_det_0';
      final reg = registry.find(call.name);
      final runningStatus =
          reg?.effectiveRunningStatus ?? 'Calling tool: ${call.name}';
      final completedStatus =
          reg?.effectiveCompletedStatus ?? 'Called tool: ${call.name}';

      yield AiResponse(
        text: '',
        modelId: request.modelId ?? '',
        latency: Duration.zero,
        metadata: {'tool_status': 'running', 'tool_name': call.name},
        providerMetadata: {
          'agentic_events': [
            {
              'type': 'tool_running',
              'callId': callId,
              'toolId': call.name,
              'arguments': call.arguments,
              'runningStatus': runningStatus,
              'completedStatus': completedStatus,
            },
          ],
        },
      );

      await onToolInvoked?.call();
      await onToolUsed?.call(call.name);
      final result = await registry.execute(call);
      final rawToolResponse = result.result['tool_response'];
      final responseText =
          rawToolResponse is String && rawToolResponse.trim().isNotEmpty
          ? rawToolResponse.trim()
          : jsonEncode(result.result);

      yield AiResponse(
        text: responseText,
        modelId: request.modelId ?? '',
        latency: Duration.zero,
        toolCalls: [call],
        metadata: {
          'tool_layer': 'deterministic',
          'tool_status': 'completed',
          'tool_name': call.name,
          'tool_result': jsonEncode(result.result),
        },
        providerMetadata: {
          'agentic_events': [
            {
              'type': 'tool_completed',
              'callId': callId,
              'toolId': call.name,
              'output': result.result,
              'isError': result.isError,
              'completedStatus': completedStatus,
            },
            if (responseText.isNotEmpty)
              {'type': 'text_delta', 'delta': responseText},
          ],
        },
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
      var prevThinking = '';
      var prevText = '';
      var pendingEventsOnFinal = const <Map<String, dynamic>>[];

      await for (final snapshot in streamGenerate(turnRequest)) {
        lastSnapshot = snapshot;
        final events = <Map<String, dynamic>>[];
        if (snapshot.thinking != prevThinking && snapshot.thinking.isNotEmpty) {
          final delta = snapshot.thinking.startsWith(prevThinking)
              ? snapshot.thinking.substring(prevThinking.length)
              : snapshot.thinking;
          prevThinking = snapshot.thinking;
          if (delta.isNotEmpty) {
            events.add({'type': 'thinking_delta', 'delta': delta});
          }
        }
        if (snapshot.text != prevText && snapshot.text.isNotEmpty) {
          final delta = snapshot.text.startsWith(prevText)
              ? snapshot.text.substring(prevText.length)
              : snapshot.text;
          prevText = snapshot.text;
          if (delta.isNotEmpty) {
            events.add({'type': 'text_delta', 'delta': delta});
          }
        }
        if (snapshot.toolCalls.isEmpty) {
          if (events.isNotEmpty || snapshot.text.isNotEmpty) {
            yield snapshot.copyWith(
              providerMetadata: {
                ...snapshot.providerMetadata,
                if (events.isNotEmpty) 'agentic_events': events,
              },
            );
          }
        } else {
          pendingEventsOnFinal = events;
        }
      }
      final finalResponse = lastSnapshot;
      if (pendingEventsOnFinal.isNotEmpty && finalResponse != null) {
        yield AiResponse(
          text: finalResponse.text,
          thinking: finalResponse.thinking,
          modelId: finalResponse.modelId,
          latency: finalResponse.latency,
          providerMetadata: {'agentic_events': pendingEventsOnFinal},
        );
      }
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
        final callId = call.id ?? '${call.name}_${turn}_${results.length}';
        final reg = registry.find(call.name);
        final runningStatus = call.name == searchToolsName
            ? 'Searching tools'
            : (reg?.effectiveRunningStatus ?? 'Calling tool: ${call.name}');
        final completedStatus = call.name == searchToolsName
            ? 'Searched tools'
            : (reg?.effectiveCompletedStatus ?? 'Called tool: ${call.name}');
        yield AiResponse(
          text: finalResponse.text,
          thinking: finalResponse.thinking,
          modelId: finalResponse.modelId,
          latency: finalResponse.latency,
          metadata: {'tool_status': 'running', 'tool_name': call.name},
          providerMetadata: {
            'agentic_events': [
              {
                'type': 'tool_running',
                'callId': callId,
                'toolId': call.name,
                'arguments': call.arguments,
                'runningStatus': runningStatus,
                'completedStatus': completedStatus,
              },
            ],
          },
        );
        final toolResult = await _executeWithSearchSupport(
          call,
          activeTools: activeTools,
          searchToolsUsed: searchToolsUsed,
          markSearchToolsUsed: () => searchToolsUsed = true,
        );
        results.add(toolResult);
        yield AiResponse(
          text: finalResponse.text,
          thinking: finalResponse.thinking,
          modelId: finalResponse.modelId,
          latency: finalResponse.latency,
          metadata: {'tool_status': 'completed', 'tool_name': call.name},
          providerMetadata: {
            'agentic_events': [
              {
                'type': 'tool_completed',
                'callId': callId,
                'toolId': call.name,
                'output': toolResult.result,
                'isError': toolResult.isError,
                'completedStatus': completedStatus,
              },
            ],
          },
        );
      }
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
