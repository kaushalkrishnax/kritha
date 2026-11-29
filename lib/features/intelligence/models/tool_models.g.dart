// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ToolDefinition _$ToolDefinitionFromJson(Map<String, dynamic> json) =>
    _ToolDefinition(
      name: json['name'] as String,
      description: json['description'] as String,
      parameters:
          json['parameters'] as Map<String, dynamic>? ??
          const <String, dynamic>{},
    );

Map<String, dynamic> _$ToolDefinitionToJson(_ToolDefinition instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': instance.description,
      'parameters': instance.parameters,
    };

_ToolCall _$ToolCallFromJson(Map<String, dynamic> json) => _ToolCall(
  id: json['id'] as String?,
  name: json['name'] as String,
  arguments:
      json['arguments'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  thoughtSignature: json['thoughtSignature'] as String?,
  providerMetadata: json['providerMetadata'] as Map<String, dynamic>?,
);

Map<String, dynamic> _$ToolCallToJson(_ToolCall instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'arguments': instance.arguments,
  'thoughtSignature': instance.thoughtSignature,
  'providerMetadata': instance.providerMetadata,
};

_ToolResult _$ToolResultFromJson(Map<String, dynamic> json) => _ToolResult(
  toolCallId: json['toolCallId'] as String?,
  toolName: json['toolName'] as String,
  result: json['result'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  isError: json['isError'] as bool? ?? false,
);

Map<String, dynamic> _$ToolResultToJson(_ToolResult instance) =>
    <String, dynamic>{
      'toolCallId': instance.toolCallId,
      'toolName': instance.toolName,
      'result': instance.result,
      'isError': instance.isError,
    };
