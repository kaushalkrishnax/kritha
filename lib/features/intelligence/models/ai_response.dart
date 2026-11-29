import 'package:freezed_annotation/freezed_annotation.dart';

import 'tool_models.dart';

part 'ai_response.freezed.dart';
part 'ai_response.g.dart';

Duration _latencyFromJson(int milliseconds) =>
    Duration(milliseconds: milliseconds);

int _latencyToJson(Duration latency) => latency.inMilliseconds;

// Generated text and tool-call snapshot decoupled from runtime-specific types.
@freezed
abstract class AiResponse with _$AiResponse {
  const factory AiResponse({
    required String text,
    required String modelId,
    @JsonKey(
      name: 'latencyMs',
      fromJson: _latencyFromJson,
      toJson: _latencyToJson,
    )
    required Duration latency,
    @Default('') String thinking,
    @Default(<ToolCall>[]) List<ToolCall> toolCalls,
    @Default(<String, String>{}) Map<String, String> metadata,
    @Default(<String, dynamic>{}) Map<String, dynamic> providerMetadata,
  }) = _AiResponse;

  factory AiResponse.fromJson(Map<String, dynamic> json) =>
      _$AiResponseFromJson(json);
}
