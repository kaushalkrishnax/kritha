import 'dart:async';
import 'dart:convert';

import '../../../data/app_database.dart';
import '../models/task_registry.dart';
import '../models/tool_models.dart';
import 'canonical_tool_seed_data.dart';
import 'device_tool_executor.dart';

// Categorizes which routing tier handles a tool.
enum ToolTier { deterministic, abstractTool, custom }

// Pattern matcher for Stage 1 deterministic tool execution.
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
    this.displayName,
    this.commonCommands = const [],
    this.isBuiltIn = true,
    this.isInternal = false,
    this.enabled = true,
    this.regexPattern,
    this.priority = 0,
    this.runningStatus,
    this.completedStatus,
  });

  final ToolDefinition definition;
  final FutureOr<Map<String, dynamic>> Function(ToolCall call) execute;
  final ToolTier tier;
  final List<DeterministicToolPattern> patterns;
  final String? displayName;
  final List<String> commonCommands;
  final bool isBuiltIn;
  final bool isInternal;
  final bool enabled;
  final String? regexPattern;
  final int priority;
  final String? runningStatus;
  final String? completedStatus;

  bool get isAbstract => tier == ToolTier.abstractTool;

  String get effectiveRunningStatus {
    final custom = runningStatus?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return 'Calling tool: ${definition.name}';
  }

  String get effectiveCompletedStatus {
    final custom = completedStatus?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return 'Called tool: ${definition.name}';
  }

  RegisteredTool copyWith({
    ToolDefinition? definition,
    FutureOr<Map<String, dynamic>> Function(ToolCall call)? execute,
    ToolTier? tier,
    List<DeterministicToolPattern>? patterns,
    String? displayName,
    List<String>? commonCommands,
    bool? isBuiltIn,
    bool? isInternal,
    bool? enabled,
    String? regexPattern,
    int? priority,
    String? runningStatus,
    String? completedStatus,
  }) {
    return RegisteredTool(
      definition: definition ?? this.definition,
      execute: execute ?? this.execute,
      tier: tier ?? this.tier,
      patterns: patterns ?? this.patterns,
      displayName: displayName ?? this.displayName,
      commonCommands: commonCommands ?? this.commonCommands,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      isInternal: isInternal ?? this.isInternal,
      enabled: enabled ?? this.enabled,
      regexPattern: regexPattern ?? this.regexPattern,
      priority: priority ?? this.priority,
      runningStatus: runningStatus ?? this.runningStatus,
      completedStatus: completedStatus ?? this.completedStatus,
    );
  }
}

// Central registry for deterministic, abstract, internal, and custom user tools.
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

  // Syncs built-in tool metadata and custom tools from the unified Drift Tools table.
  void syncFromToolRows(List<ToolRow> rows) {
    final rowById = {for (final r in rows) r.id: r};
    final builtInKeys = [
      for (final entry in _tools.entries)
        if (entry.value.isBuiltIn && !entry.value.isInternal) entry.key,
    ];
    for (final id in builtInKeys) {
      final row = rowById[id];
      if (row == null) continue;
      final existing = _tools[id]!;
      final meta = canonicalToolSeedMeta[id];
      _tools[id] = existing.copyWith(
        displayName: row.displayName,
        commonCommands: _decodeCommands(row.commonCommandsJson),
        enabled: row.enabled,
        isInternal: row.isInternal,
        regexPattern: row.regexPattern,
        priority: row.priority,
        tier: row.isAbstract ? ToolTier.abstractTool : ToolTier.deterministic,
        runningStatus: row.runningStatus ?? meta?.runningStatus,
        completedStatus: row.completedStatus ?? meta?.completedStatus,
      );
    }

    _tools.removeWhere((_, tool) => tool.tier == ToolTier.custom);
    for (final row in rows) {
      if (row.isBuiltIn) continue;
      final commands = _decodeCommands(row.commonCommandsJson);
      final params = _decodeParams(row.parametersJson);
      final actionConfig = _decodeParams(row.actionConfigJson ?? '{}');
      _tools[row.id] = RegisteredTool(
        definition: ToolDefinition(
          name: row.id,
          description: row.description,
          parameters: params,
        ),
        displayName: row.displayName,
        commonCommands: commands,
        isBuiltIn: false,
        isInternal: row.isInternal,
        enabled: row.enabled,
        regexPattern: row.regexPattern,
        priority: row.priority,
        runningStatus: row.runningStatus,
        completedStatus: row.completedStatus,
        tier: row.isAbstract ? ToolTier.abstractTool : ToolTier.custom,
        execute: (call) => DeviceToolExecutor.executeCustomAction(
          toolId: row.id,
          actionType: row.actionType,
          actionConfig: actionConfig,
          arguments: call.arguments,
        ),
      );
    }
  }

  RegisteredTool? find(String name) => _tools[name];

  List<RegisteredTool> get allTools => List.unmodifiable(_tools.values);

  List<RegisteredTool> get deterministicTools => [
    for (final tool in _tools.values)
      if (!tool.isInternal &&
          (tool.tier == ToolTier.deterministic ||
              (tool.tier == ToolTier.custom && tool.commonCommands.isNotEmpty)))
        tool,
  ];

  List<ToolDefinition> get definitions => [
    for (final tool in _tools.values)
      if (tool.enabled) tool.definition,
  ];

  List<ToolDefinition> get userVisibleDefinitions => [
    for (final tool in _tools.values)
      if (tool.enabled && !tool.isInternal) tool.definition,
  ];

  List<ToolDefinition> get internalDefinitions => [
    for (final tool in _tools.values)
      if (tool.enabled && tool.isInternal) tool.definition,
  ];

  // Returns tool definitions only for primary text/chat generation requests.
  List<ToolDefinition> definitionsForTask(AiTaskId? task) {
    if (task != null && task != AiTaskId.textGeneration) {
      return const <ToolDefinition>[];
    }
    return definitions;
  }

  // Matches deterministic tools (and custom deterministic tools) against regex
  // patterns and commonCommands. When [allowedToolIds] is provided, restricts
  // matching strictly to tools in that shortlist. Never matches abstract tools.
  ToolCall? matchDeterministic(
    String input, {
    Set<String>? allowedToolIds,
  }) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final normalizedInput = _normalizeCommand(trimmed);

    final candidates = [
      for (final tool in _tools.values)
        if (tool.enabled &&
            !tool.isInternal &&
            tool.tier != ToolTier.abstractTool &&
            (allowedToolIds == null ||
                allowedToolIds.contains(tool.definition.name)) &&
            (tool.tier == ToolTier.deterministic ||
                (tool.tier == ToolTier.custom &&
                    tool.commonCommands.isNotEmpty)))
          tool,
    ]..sort((a, b) => b.priority.compareTo(a.priority));

    for (final tool in candidates) {
      for (final pattern in tool.patterns) {
        final args = pattern.match(trimmed);
        if (args != null) {
          return ToolCall(name: tool.definition.name, arguments: args);
        }
      }

      final rawRegex = tool.regexPattern;
      if (rawRegex != null && rawRegex.trim().isNotEmpty) {
        try {
          final compiled = RegExp(rawRegex, caseSensitive: false);
          if (compiled.hasMatch(trimmed)) {
            return ToolCall(
              name: tool.definition.name,
              arguments: {'input': trimmed},
            );
          }
        } on FormatException {
          // Ignore invalid regex patterns from user-edited rows.
        }
      }

      for (final cmd in tool.commonCommands) {
        if (_normalizeCommand(cmd) == normalizedInput) {
          return ToolCall(
            name: tool.definition.name,
            arguments: {'command': cmd},
          );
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
    if (!tool.enabled) {
      return ToolResult(
        toolCallId: call.id,
        toolName: call.name,
        result: {'error': 'Tool "${call.name}" is disabled.'},
        isError: true,
      );
    }
    try {
      final output = await tool.execute(call);
      final status = output['status'];
      final isError =
          status == 'error' ||
          status == 'permission_denied' ||
          status == 'permission_required' ||
          status == 'unavailable' ||
          (output['error'] is String &&
              (output['error'] as String).trim().isNotEmpty);
      return ToolResult(
        toolCallId: call.id,
        toolName: call.name,
        result: output,
        isError: isError,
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

  static String _normalizeCommand(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static List<String> _decodeCommands(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return [
          for (final item in decoded.take(10))
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
      }
    } on Object {
      // Fall back to empty command list.
    }
    return const [];
  }

  static Map<String, dynamic> _decodeParams(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {for (final e in decoded.entries) '${e.key}': e.value};
      }
    } on Object {
      // Fall back to empty schema.
    }
    return const {'type': 'object', 'properties': <String, dynamic>{}};
  }
}
