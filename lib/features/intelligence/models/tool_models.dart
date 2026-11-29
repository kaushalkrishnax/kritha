import 'package:freezed_annotation/freezed_annotation.dart';

part 'tool_models.freezed.dart';
part 'tool_models.g.dart';

// Controls how the model may select tools on a turn.
enum ToolChoiceMode { auto, none, required }

// Provider-agnostic declaration of an executable tool.
@freezed
abstract class ToolDefinition with _$ToolDefinition {
  const factory ToolDefinition({
    required String name,
    required String description,
    @Default(<String, dynamic>{}) Map<String, dynamic> parameters,
  }) = _ToolDefinition;

  factory ToolDefinition.fromJson(Map<String, dynamic> json) =>
      _$ToolDefinitionFromJson(json);
}

// Normalized tool invocation emitted by a model or router.
@freezed
abstract class ToolCall with _$ToolCall {
  const factory ToolCall({
    String? id,
    required String name,
    @Default(<String, dynamic>{}) Map<String, dynamic> arguments,
    String? thoughtSignature,
    Map<String, dynamic>? providerMetadata,
  }) = _ToolCall;

  factory ToolCall.fromJson(Map<String, dynamic> json) =>
      _$ToolCallFromJson(json);
}

// Normalized outcome of executing a tool call.
@freezed
abstract class ToolResult with _$ToolResult {
  const factory ToolResult({
    String? toolCallId,
    required String toolName,
    @Default(<String, dynamic>{}) Map<String, dynamic> result,
    @Default(false) bool isError,
  }) = _ToolResult;

  factory ToolResult.fromJson(Map<String, dynamic> json) =>
      _$ToolResultFromJson(json);
}
