import 'dart:async';

import '../models/task_registry.dart';
import '../models/tool_models.dart';

// Categorizes which routing tier handles a tool.
enum ToolTier { deterministic, abstractTool, custom }

// Pattern matcher for Layer 1 deterministic tool execution.
class DeterministicToolPattern {
  const DeterministicToolPattern({
    required this.pattern,
    this.extractArguments,
  });

  final RegExp pattern;
  final Map<String, dynamic> Function(RegExpMatch match)? extractArguments;

  Map<String, dynamic>? match(String input) {
    final result = pattern.firstMatch(input);
    if (result == null) return null;
    if (extractArguments != null) return extractArguments!(result);
    return const <String, dynamic>{};
  }
}

// Executable tool entry stored in ToolRegistry.
class RegisteredTool {
  const RegisteredTool({
    required this.definition,
    required this.execute,
    this.tier = ToolTier.abstractTool,
    this.patterns = const [],
  });

  final ToolDefinition definition;
  final FutureOr<Map<String, dynamic>> Function(ToolCall call) execute;
  final ToolTier tier;
  final List<DeterministicToolPattern> patterns;
}

// Central registry for deterministic, abstract, and custom user tools.
class ToolRegistry {
  ToolRegistry([Iterable<RegisteredTool> tools = const []]) {
    for (final tool in tools) {
      register(tool);
    }
  }

  final Map<String, RegisteredTool> _tools = {};

  void register(RegisteredTool tool) {
    _tools[tool.definition.name] = tool;
  }

  void unregister(String name) {
    _tools.remove(name);
  }

  // Merges user-defined custom tools into the registry dynamically.
  void mergeCustomTools(Iterable<RegisteredTool> customTools) {
    _tools.removeWhere((_, tool) => tool.tier == ToolTier.custom);
    for (final tool in customTools) {
      _tools[tool.definition.name] = tool;
    }
  }

  RegisteredTool? find(String name) => _tools[name];

  List<ToolDefinition> get definitions => [
    for (final tool in _tools.values) tool.definition,
  ];

  // Returns tool definitions only for primary text/chat generation requests.
  // Specialized tasks (ASR, TTS, image gen, video gen, embeddings) never receive tools.
  List<ToolDefinition> definitionsForTask(AiTaskId? task) {
    if (task != null && task != AiTaskId.textGeneration) {
      return const <ToolDefinition>[];
    }
    return definitions;
  }

  // Returns abstract and custom tools eligible for Layer 2 local routing.
  List<ToolDefinition> get routerEligibleDefinitions => [
    for (final tool in _tools.values)
      if (tool.tier != ToolTier.deterministic) tool.definition,
  ];

  // Layer 1: matches deterministic regex/pattern tools before invoking any LLM.
  ToolCall? matchDeterministic(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    for (final tool in _tools.values) {
      if (tool.tier != ToolTier.deterministic) continue;
      for (final pattern in tool.patterns) {
        final args = pattern.match(trimmed);
        if (args != null) {
          return ToolCall(name: tool.definition.name, arguments: args);
        }
      }
    }
    return null;
  }

  Future<ToolResult> execute(ToolCall call) async {
    final tool = _tools[call.name];
    if (tool == null) {
      return ToolResult(
        toolCallId: call.id,
        toolName: call.name,
        result: {'error': 'Unknown tool "${call.name}".'},
        isError: true,
      );
    }
    try {
      final output = await tool.execute(call);
      return ToolResult(
        toolCallId: call.id,
        toolName: call.name,
        result: output,
      );
    } on Object catch (error) {
      return ToolResult(
        toolCallId: call.id,
        toolName: call.name,
        result: {'error': '$error'},
        isError: true,
      );
    }
  }
}
