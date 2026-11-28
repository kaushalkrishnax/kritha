import 'dart:async';
import 'dart:convert';

import '../models/ai_request.dart';
import '../models/tool_models.dart';
import '../providers/provider.dart';
import 'tool_execution_pipeline.dart';
import 'tool_registry.dart';

// Identifier of the fine-tuned FunctionGemma 270M LiteRT-LM bundle.
const functionGemmaRouterModelId = 'kaushalkrishnax/kritha-functiongemma-270m-finetuned';

// Layer 2 router backed by LiteRtLmLocalProvider running FunctionGemma 270M.
class LiteRtLmFunctionGemmaRouter implements LocalToolRouter {
  LiteRtLmFunctionGemmaRouter({
    required this.registry,
    required this.resolveProviderModel,
    this.maxCandidateTools = 10,
    this.timeout = const Duration(seconds: 6),
  });

  final ToolRegistry registry;
  final Future<({InferenceProvider provider, ProviderModel model})?> Function()
  resolveProviderModel;
  final int maxCandidateTools;
  final Duration timeout;

  // Context budget guard: scores and selects at most [maxTools] (8-12) schemas
  // so FunctionGemma 270M stays within its 1024-token prefill / 2048 cache budget.
  static List<ToolDefinition> selectTopKTools(
    String query,
    List<ToolDefinition> candidates, {
    int maxTools = 10,
  }) {
    if (candidates.length <= maxTools) return candidates;
    final queryTokens = _tokenize(query);
    if (queryTokens.isEmpty) {
      return candidates.take(maxTools).toList(growable: false);
    }

    final scored = <({ToolDefinition tool, int score})>[];
    for (final tool in candidates) {
      final nameTokens = _tokenize(tool.name.replaceAll('_', ' '));
      final descTokens = _tokenize(tool.description);
      final props = tool.parameters['properties'];
      final propTokens = props is Map
          ? _tokenize(props.keys.join(' '))
          : const <String>{};

      var score = 0;
      for (final token in queryTokens) {
        if (nameTokens.contains(token)) score += 5;
        if (propTokens.contains(token)) score += 3;
        if (descTokens.contains(token)) score += 1;
      }
      scored.add((tool: tool, score: score));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored
        .take(maxTools.clamp(1, 12))
        .map((entry) => entry.tool)
        .toList(growable: false);
  }

  static Set<String> _tokenize(String text) {
    return RegExp(r'[a-z0-9]+')
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0)!)
        .where((t) => t.length >= 2)
        .toSet();
  }

  @override
  Future<List<ToolCall>> route(
    String userInput,
    List<ToolDefinition> tools,
  ) async {
    if (tools.isEmpty || userInput.trim().isEmpty) return const [];
    try {
      final resolved = await resolveProviderModel();
      if (resolved == null) return const [];

      final topK = selectTopKTools(
        userInput,
        tools,
        maxTools: maxCandidateTools,
      );
      final request = AiRequest(
        modelId: resolved.model.id,
        messages: [
          AiMessage.system(_developerPrompt(topK)),
          AiMessage.user(userInput),
        ],
        options: const AiGenerationOptions(
          temperature: 0.0,
          topK: 1,
          maxOutputTokens: 256,
        ),
        tools: topK,
        toolChoice: ToolChoiceMode.auto,
        metadata: const {'router_role': 'developer'},
      );

      final response = await resolved.provider
          .generate(request, resolved.model)
          .timeout(timeout);

      final valid = <ToolCall>[];
      for (final call in response.toolCalls) {
        if (_isValidToolCall(call)) {
          valid.add(call);
        }
      }
      return valid;
    } on Object {
      // Gracefully fall through to Layer 3 primary text model on any router failure.
      return const [];
    }
  }

  bool _isValidToolCall(ToolCall call) {
    final registered = registry.find(call.name);
    if (registered == null) return false;
    final requiredKeys = registered.definition.parameters['required'];
    if (requiredKeys is List) {
      for (final key in requiredKeys) {
        if (key is String && !call.arguments.containsKey(key)) {
          return false;
        }
      }
    }
    return true;
  }

  String _developerPrompt(List<ToolDefinition> tools) {
    final declarations = [
      for (final tool in tools)
        {
          'name': tool.name,
          'description': tool.description,
          'parameters': tool.parameters,
        },
    ];
    return 'role: developer\nYou are a function-calling router. Given the user request, call the matching tool from:\n${jsonEncode(declarations)}';
  }
}
