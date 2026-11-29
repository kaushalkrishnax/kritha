// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AiResponse _$AiResponseFromJson(Map<String, dynamic> json) => _AiResponse(
  text: json['text'] as String,
  modelId: json['modelId'] as String,
  latency: _latencyFromJson((json['latencyMs'] as num).toInt()),
  thinking: json['thinking'] as String? ?? '',
  toolCalls:
      (json['toolCalls'] as List<dynamic>?)
          ?.map((e) => ToolCall.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ToolCall>[],
  metadata:
      (json['metadata'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const <String, String>{},
  providerMetadata:
      json['providerMetadata'] as Map<String, dynamic>? ??
      const <String, dynamic>{},
);

Map<String, dynamic> _$AiResponseToJson(_AiResponse instance) =>
    <String, dynamic>{
      'text': instance.text,
      'modelId': instance.modelId,
      'latencyMs': _latencyToJson(instance.latency),
      'thinking': instance.thinking,
      'toolCalls': instance.toolCalls,
      'metadata': instance.metadata,
      'providerMetadata': instance.providerMetadata,
    };
