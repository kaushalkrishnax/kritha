import 'dart:async';
import 'dart:convert';

import '../models/ai_request.dart';
import '../models/ai_response.dart';
import '../models/task_registry.dart';
import '../models/tool_models.dart';
import '../providers/provider.dart';
import 'tool_registry.dart';

// Layer 2 router contract for local intent-to-tool classification.
abstract interface class LocalToolRouter {
  Future<List<ToolCall>> route(String userInput, List<ToolDefinition> tools);
}

// Routes ambiguous/abstract intents through a local FunctionGemma 270M LiteRT-LM model.
class FunctionGemmaToolRouter implements LocalToolRouter {
  FunctionGemmaToolRouter({
    required this.provider,
    required this.model,
  });

  final InferenceProvider provider;
  final ProviderModel model;

  @override
  Future<List<ToolCall>> route(
    String userInput,
    List<ToolDefinition> tools,
  ) async {
    if (tools.isEmpty || userInput.trim().isEmpty) return const [];
    final request = AiRequest(
      modelId: model.id,
      messages: [
        AiMessage.system(
          'Select the best matching tool call for the user request, or answer directly if none applies.',
        ),
        AiMessage.user(userInput),
      ],
      tools: tools,
      toolChoice: ToolChoiceMode.auto,
    );
    final response = await provider.generate(request, model);
    return response.toolCalls;
  }
}

// Executes the three-layer tool pipeline:
// Layer 1: deterministic pattern matching
// Layer 2: local FunctionGemma 270M router when enabled
// Layer 3: primary text model fallback loop with max-turn guard
class ToolExecutionPipeline {
  ToolExecutionPipeline({
    required this.registry,
    this.localRouter,
    this.localRouterEnabled = false,
    this.maxTurns = 8,
  });

  final ToolRegistry registry;
  final LocalToolRouter? localRouter;
  final bool localRouterEnabled;
  final int maxTurns;

  Future<AiResponse> run({
    required AiRequest request,
    required Future<AiResponse> Function(AiRequest request) generate,
  }) async {
    final task = request.requestedTask;
    if (task != null && task != AiTaskId.textGeneration) {
      // Specialized models never receive tool schemas.
      return generate(request.copyWith(tools: const []));
    }

    final availableTools = request.tools.isNotEmpty
        ? request.tools
        : registry.definitionsForTask(task);

    final lastUserText = _lastUserText(request.messages);

    // Layer 1: deterministic pattern match before invoking any LLM.
    if (lastUserText.isNotEmpty) {
      final deterministicCall = registry.matchDeterministic(lastUserText);
      if (deterministicCall != null) {
        final result = await registry.execute(deterministicCall);
        return AiResponse(
          text: jsonEncode(result.result),
          modelId: request.modelId ?? '',
          latency: Duration.zero,
          toolCalls: [deterministicCall],
          metadata: const {'tool_layer': 'deterministic'},
        );
      }
    }

    var workingMessages = List<AiMessage>.from(request.messages);

    // Layer 2: local FunctionGemma 270M router when enabled.
    if (localRouterEnabled && localRouter != null && lastUserText.isNotEmpty) {
      final routerTools = request.tools.isNotEmpty
          ? request.tools
          : registry.routerEligibleDefinitions;
      final routedCalls = await localRouter!.route(lastUserText, routerTools);
      if (routedCalls.isNotEmpty) {
        final results = [
          for (final call in routedCalls) await registry.execute(call),
        ];
        workingMessages = [
          ...workingMessages,
          AiMessage.assistant('', toolCalls: routedCalls),
          AiMessage.tool(results),
        ];
      }
    }

    // Layer 3: primary text model fallback loop with max-turn guard.
    var turn = 0;
    while (true) {
      final turnRequest = request.copyWith(
        messages: workingMessages,
        tools: availableTools,
      );
      final response = await generate(turnRequest);
      if (response.toolCalls.isEmpty || turn >= maxTurns) {
        return response;
      }
      final results = [
        for (final call in response.toolCalls) await registry.execute(call),
      ];
      workingMessages = [
        ...workingMessages,
        AiMessage.assistant(response.text, toolCalls: response.toolCalls),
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

    final availableTools = request.tools.isNotEmpty
        ? request.tools
        : registry.definitionsForTask(task);

    final lastUserText = _lastUserText(request.messages);

    // Layer 1: deterministic pattern match before invoking any LLM.
    if (lastUserText.isNotEmpty) {
      final deterministicCall = registry.matchDeterministic(lastUserText);
      if (deterministicCall != null) {
        final result = await registry.execute(deterministicCall);
        yield AiResponse(
          text: jsonEncode(result.result),
          modelId: request.modelId ?? '',
          latency: Duration.zero,
          toolCalls: [deterministicCall],
          metadata: const {'tool_layer': 'deterministic'},
        );
        return;
      }
    }

    var workingMessages = List<AiMessage>.from(request.messages);

    // Layer 2: local FunctionGemma 270M router when enabled.
    if (localRouterEnabled && localRouter != null && lastUserText.isNotEmpty) {
      final routerTools = request.tools.isNotEmpty
          ? request.tools
          : registry.routerEligibleDefinitions;
      final routedCalls = await localRouter!.route(lastUserText, routerTools);
      if (routedCalls.isNotEmpty) {
        final results = [
          for (final call in routedCalls) await registry.execute(call),
        ];
        workingMessages = [
          ...workingMessages,
          AiMessage.assistant('', toolCalls: routedCalls),
          AiMessage.tool(results),
        ];
      }
    }

    // Layer 3: primary text model fallback loop with max-turn guard.
    var turn = 0;
    while (true) {
      final turnRequest = request.copyWith(
        messages: workingMessages,
        tools: availableTools,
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
        results.add(await registry.execute(call));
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
