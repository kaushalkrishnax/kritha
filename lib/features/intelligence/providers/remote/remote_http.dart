import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../intelligence_exception.dart';
import '../../models/ai_input.dart';
import '../../models/ai_request.dart';
import '../../models/tool_models.dart';
import '../provider.dart';

String stripTrailingSlashes(String value) =>
    value.trim().replaceFirst(RegExp(r'/+$'), '');

Uri remoteUri(String baseUrl, String path, {Map<String, String>? query}) {
  final base = stripTrailingSlashes(baseUrl);
  final uri = Uri.parse('$base$path');
  return query == null || query.isEmpty
      ? uri
      : uri.replace(queryParameters: {...uri.queryParameters, ...query});
}

/// One discovery endpoint optionally labelled with a discovery catalogue.
class DiscoveryEndpoint {
  const DiscoveryEndpoint(this.url, {this.catalogue = 'models'});
  final String url;
  final String catalogue;
}

/// Decodes server-sent events carrying JSON objects per data line.
Stream<Map<String, dynamic>> decodeSseJson(Stream<List<int>> bytes) async* {
  final lines = bytes
      .transform(const Utf8Decoder())
      .transform(const LineSplitter());
  final data = StringBuffer();

  Future<Map<String, dynamic>?> take() async {
    final raw = data.toString().trim();
    data.clear();
    if (raw.isEmpty || raw == '[DONE]') return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const InferenceFailedException(
        'The provider sent an unexpected streaming payload.',
        providerId: 'remote',
      );
    }
    return {for (final entry in decoded.entries) '${entry.key}': entry.value};
  }

  await for (final line in lines) {
    if (line.isEmpty) {
      final event = await take();
      if (event != null) yield event;
      continue;
    }
    if (line.startsWith('data:')) {
      final value = line.substring(5).trimLeft();
      if (data.isNotEmpty) data.write('\n');
      data.write(value);
    }
  }
  final event = await take();
  if (event != null) yield event;
}

ProviderUnavailableException remoteTransportFailure(
  String providerId,
  Object error,
) {
  if (error is IntelligenceException) {
    return ProviderUnavailableException(
      error.message,
      providerId: providerId,
      cause: error,
    );
  }
  if (error is TimeoutException || error is SocketException) {
    return ProviderUnavailableException(
      'The provider could not be reached.',
      providerId: providerId,
      cause: error,
    );
  }
  if (error is http.ClientException) {
    return ProviderUnavailableException(
      'The provider connection failed.',
      providerId: providerId,
      cause: error,
    );
  }
  return ProviderUnavailableException(
    'The provider could not be reached.',
    providerId: providerId,
    cause: error,
  );
}

IntelligenceException remoteStatusFailure(String providerId, int statusCode) {
  return switch (statusCode) {
    401 || 403 => ProviderUnavailableException(
      'The provider rejected the credential.',
      providerId: providerId,
      cause: statusCode,
    ),
    404 => ProviderUnavailableException(
      'The provider does not expose that model or endpoint.',
      providerId: providerId,
      cause: statusCode,
    ),
    408 || 429 => InferenceFailedException(
      'The provider is busy or rate-limited this request.',
      providerId: providerId,
      cause: statusCode,
    ),
    >= 500 => InferenceFailedException(
      'The provider returned a server error.',
      providerId: providerId,
      cause: statusCode,
    ),
    _ => InferenceFailedException(
      'The provider rejected the request (HTTP $statusCode).',
      providerId: providerId,
      cause: statusCode,
    ),
  };
}

IntelligenceException _statusFailureWithBody(
  String providerId,
  int statusCode,
  String body,
) {
  final base = remoteStatusFailure(providerId, statusCode);
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final err = decoded['error'];
      final detail = err is Map ? err['message'] : decoded['message'];
      if (detail is String && detail.trim().isNotEmpty) {
        if (base is ProviderUnavailableException) {
          return ProviderUnavailableException(
            detail.trim(),
            providerId: providerId,
            cause: statusCode,
          );
        }
        return InferenceFailedException(
          detail.trim(),
          providerId: providerId,
          cause: statusCode,
        );
      }
    }
  } on Object {
    // Non-JSON error body; use generic status message.
  }
  return base;
}

/// POST a JSON body and return the decoded response map.
Future<Map<String, dynamic>> postJson(
  http.Client client,
  Uri uri, {
  required Map<String, String> headers,
  required Map<String, dynamic> body,
  Duration timeout = const Duration(seconds: 60),
}) async {
  final response = await client
      .post(uri, headers: headers, body: jsonEncode(body))
      .timeout(timeout);
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw _statusFailureWithBody('remote', response.statusCode, response.body);
  }
  final decoded = jsonDecode(response.body);
  if (decoded is! Map) {
    throw InferenceFailedException(
      'The provider returned an unexpected response.',
      providerId: 'remote',
    );
  }
  return {for (final entry in decoded.entries) '${entry.key}': entry.value};
}

/// Streams a chat-completions request, yielding decoded SSE JSON events.
Stream<Map<String, dynamic>> streamJson(
  http.Client client,
  Uri uri, {
  required Map<String, String> headers,
  required Map<String, dynamic> body,
  Duration timeout = const Duration(seconds: 60),
}) async* {
  final request = http.Request('POST', uri)
    ..headers.addAll(headers)
    ..body = jsonEncode(body);
  final response = await client.send(request).timeout(timeout);
  if (response.statusCode < 200 || response.statusCode >= 300) {
    final errBody = await response.stream.bytesToString();
    throw _statusFailureWithBody('remote', response.statusCode, errBody);
  }
  await for (final event in decodeSseJson(response.stream)) {
    yield event;
  }
}

/// Authentication headers for a remote provider call.
Map<String, String> remoteAuthHeaders(
  String? apiKey, {
  String accept = 'application/json',
  bool stream = false,
}) {
  final headers = <String, String>{
    'accept': stream ? 'text/event-stream' : 'application/json',
    'content-type': 'application/json',
  };
  final key = apiKey?.trim();
  if (key != null && key.isNotEmpty) {
    headers['authorization'] = 'Bearer $key';
  }
  return headers;
}

/// Anthropic-specific headers.
Map<String, String> anthropicHeaders(String? apiKey, {bool stream = false}) {
  return {
    ...remoteAuthHeaders(apiKey, stream: stream),
    'anthropic-version': '2023-06-01',
  };
}

/// Builds OpenAI-compatible chat messages, encoding image inputs on the last user turn.
List<Map<String, dynamic>> openAiChatMessages(AiRequest request) {
  final system = [
    for (final message in request.messages)
      if (message.role == AiRole.system) message.text.trim(),
  ].where((text) => text.isNotEmpty).join('\n\n');
  final nonSystem = [
    for (final message in request.messages)
      if (message.role != AiRole.system) message,
  ];
  final images = [
    for (final input in request.inputs)
      if (input is AiImageInput) input,
  ];
  final audios = [
    for (final input in request.inputs)
      if (input is AiAudioInput) input,
  ];
  final hasMedia = images.isNotEmpty || audios.isNotEmpty;
  final result = <Map<String, dynamic>>[
    if (system.isNotEmpty) {'role': 'system', 'content': system},
  ];
  for (var i = 0; i < nonSystem.length; i++) {
    final message = nonSystem[i];
    if (message.role == AiRole.tool) {
      result.addAll(openAiFormatToolResultMessages(message.toolResults));
      continue;
    }
    if (message.role == AiRole.assistant && message.toolCalls.isNotEmpty) {
      final reasoningContent = message.providerMetadata['reasoning_content'];
      final reasoning = message.providerMetadata['reasoning'];
      result.add({
        'role': 'assistant',
        if (message.text.isNotEmpty) 'content': message.text,
        if (reasoningContent is String && reasoningContent.isNotEmpty)
          'reasoning_content': reasoningContent,
        if (reasoning is String && reasoning.isNotEmpty) 'reasoning': reasoning,
        'tool_calls': [
          for (var j = 0; j < message.toolCalls.length; j++)
            {
              'id': message.toolCalls[j].id ?? 'call_${i}_$j',
              'type': 'function',
              'function': {
                'name': message.toolCalls[j].name,
                'arguments': jsonEncode(message.toolCalls[j].arguments),
              },
            },
        ],
      });
      continue;
    }
    if (i == nonSystem.length - 1 && hasMedia) {
      result.add({
        'role': message.role == AiRole.assistant ? 'assistant' : 'user',
        'content': [
          {'type': 'text', 'text': message.text},
          for (final image in images)
            {
              'type': 'image_url',
              'image_url': {
                'url':
                    'data:${image.mimeType};base64,${base64Encode(image.bytes)}',
              },
            },
          for (final audio in audios)
            {
              'type': 'input_audio',
              'input_audio': {
                'data': base64Encode(audio.bytes),
                'format': audio.mimeType.contains('wav') ? 'wav' : 'mp3',
              },
            },
        ],
      });
    } else {
      result.add({
        'role': message.role == AiRole.assistant ? 'assistant' : 'user',
        'content': message.text,
      });
    }
  }
  return result;
}

// Formats tool declarations into OpenAI-compatible request fields.
Map<String, dynamic> openAiFormatTools(
  List<ToolDefinition> tools, {
  ToolChoiceMode choice = ToolChoiceMode.auto,
  String requiredChoice = 'required',
}) {
  if (tools.isEmpty) return const {};
  return {
    'tools': [
      for (final tool in tools)
        {
          'type': 'function',
          'function': {
            'name': tool.name,
            'description': tool.description,
            'parameters': tool.parameters,
          },
        },
    ],
    'tool_choice': switch (choice) {
      ToolChoiceMode.auto => 'auto',
      ToolChoiceMode.none => 'none',
      ToolChoiceMode.required => requiredChoice,
    },
  };
}

// Formats tool execution results into OpenAI-compatible tool role messages.
List<Map<String, dynamic>> openAiFormatToolResultMessages(
  List<ToolResult> results,
) {
  return [
    for (final result in results)
      {
        'role': 'tool',
        'tool_call_id': result.toolCallId ?? result.toolName,
        'content': jsonEncode(result.result),
      },
  ];
}

// Decodes a JSON arguments string or map into a normalized map.
Map<String, dynamic> decodeToolArguments(Object? raw) {
  if (raw is Map) {
    return {for (final entry in raw.entries) '${entry.key}': entry.value};
  }
  if (raw is String && raw.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final entry in decoded.entries) '${entry.key}': entry.value,
        };
      }
    } on Object {
      // Malformed JSON arguments fall back to empty map.
    }
  }
  return const <String, dynamic>{};
}

// Parses tool calls from an OpenAI-compatible completion or delta payload.
List<ToolCall> openAiParseToolCalls(dynamic rawResponseOrChunk) {
  if (rawResponseOrChunk is! Map) return const [];
  final choices = rawResponseOrChunk['choices'];
  if (choices is! List || choices.isEmpty) return const [];
  final first = choices.first;
  if (first is! Map) return const [];
  final message = first['message'] ?? first['delta'];
  if (message is! Map) return const [];
  final rawCalls = message['tool_calls'];
  if (rawCalls is! List) return const [];
  final calls = <ToolCall>[];
  for (final item in rawCalls) {
    if (item is! Map) continue;
    final fn = item['function'];
    if (fn is! Map) continue;
    final name = fn['name'];
    if (name is! String || name.isEmpty) continue;
    calls.add(
      ToolCall(
        id: item['id'] is String ? item['id'] as String : null,
        name: name,
        arguments: decodeToolArguments(fn['arguments']),
      ),
    );
  }
  return calls;
}

// Accumulates OpenAI-compatible SSE delta.tool_calls chunks by index.
class OpenAiToolCallAccumulator {
  final Map<int, _PendingOpenAiToolCall> _pending = {};
  final StringBuffer _reasoningContent = StringBuffer();
  final StringBuffer _reasoning = StringBuffer();

  bool get hasToolCalls => _pending.isNotEmpty;

  String get reasoningText => _reasoningContent.isNotEmpty
      ? _reasoningContent.toString()
      : _reasoning.toString();

  Map<String, dynamic> get reasoningMetadata => {
    if (_reasoningContent.isNotEmpty)
      'reasoning_content': _reasoningContent.toString(),
    if (_reasoning.isNotEmpty) 'reasoning': _reasoning.toString(),
  };

  bool addDelta(Map<dynamic, dynamic> delta) {
    var addedReasoning = false;
    final rc = delta['reasoning_content'];
    if (rc is String && rc.isNotEmpty) {
      _reasoningContent.write(rc);
      addedReasoning = true;
    }
    final r = delta['reasoning'];
    if (r is String && r.isNotEmpty) {
      _reasoning.write(r);
      addedReasoning = true;
    }
    final details = delta['reasoning_details'];
    if (details is List) {
      for (final item in details) {
        if (item is Map) {
          final text = item['text'] ?? item['summary'];
          if (text is String && text.isNotEmpty) {
            _reasoning.write(text);
            addedReasoning = true;
          }
        }
      }
    }
    final rawCalls = delta['tool_calls'];
    if (rawCalls is! List) return addedReasoning;
    for (final item in rawCalls) {
      if (item is! Map) continue;
      final index = item['index'] is num ? (item['index'] as num).toInt() : 0;
      final entry = _pending.putIfAbsent(index, _PendingOpenAiToolCall.new);
      final id = item['id'];
      if (id is String && id.isNotEmpty) entry.id = id;
      final fn = item['function'];
      if (fn is Map) {
        final name = fn['name'];
        if (name is String && name.isNotEmpty) entry.name ??= name;
        final args = fn['arguments'];
        if (args is String && args.isNotEmpty) entry.arguments.write(args);
      }
    }
    return addedReasoning;
  }

  List<ToolCall> build() {
    final keys = _pending.keys.toList()..sort();
    return [
      for (final key in keys)
        if (_pending[key]!.name != null && _pending[key]!.name!.isNotEmpty)
          ToolCall(
            id: _pending[key]!.id,
            name: _pending[key]!.name!,
            arguments: decodeToolArguments(_pending[key]!.arguments.toString()),
          ),
    ];
  }
}

Map<String, dynamic> openAiProviderMetadata(dynamic rawResponse) {
  if (rawResponse is! Map) return const {};
  final choices = rawResponse['choices'];
  if (choices is! List || choices.isEmpty) return const {};
  final first = choices.first;
  if (first is! Map) return const {};
  final message = first['message'];
  if (message is! Map) return const {};
  final rc = message['reasoning_content'];
  final r = message['reasoning'];
  return {
    if (rc is String && rc.isNotEmpty) 'reasoning_content': rc,
    if (r is String && r.isNotEmpty) 'reasoning': r,
  };
}

class _PendingOpenAiToolCall {
  String? id;
  String? name;
  final StringBuffer arguments = StringBuffer();
}

// Returns true when an endpoint rejects tool parameters with HTTP 400 or 422.
bool shouldRetryWithoutTools(Object error, Map<String, dynamic> body) {
  if (!body.containsKey('tools')) return false;
  return error is IntelligenceException &&
      (error.cause == 400 || error.cause == 422);
}

// Strips tools and tool_choice for graceful fallback on legacy endpoints.
Map<String, dynamic> stripToolsFromBody(Map<String, dynamic> body) {
  return {
    for (final entry in body.entries)
      if (entry.key != 'tools' && entry.key != 'tool_choice')
        entry.key: entry.value,
  };
}

// Executes postJson and retries once without tools if HTTP 400/422 rejects tools.
Future<Map<String, dynamic>> postJsonWithToolFallback(
  http.Client client,
  Uri uri, {
  required Map<String, String> headers,
  required Map<String, dynamic> body,
  Duration timeout = const Duration(seconds: 60),
}) async {
  try {
    return await postJson(
      client,
      uri,
      headers: headers,
      body: body,
      timeout: timeout,
    );
  } on Object catch (error) {
    if (!shouldRetryWithoutTools(error, body)) rethrow;
    return postJson(
      client,
      uri,
      headers: headers,
      body: stripToolsFromBody(body),
      timeout: timeout,
    );
  }
}

// Executes streamJson and retries once without tools if HTTP 400/422 rejects tools.
Stream<Map<String, dynamic>> streamJsonWithToolFallback(
  http.Client client,
  Uri uri, {
  required Map<String, String> headers,
  required Map<String, dynamic> body,
  Duration timeout = const Duration(seconds: 60),
}) async* {
  try {
    await for (final event in streamJson(
      client,
      uri,
      headers: headers,
      body: body,
      timeout: timeout,
    )) {
      yield event;
    }
  } on Object catch (error) {
    if (!shouldRetryWithoutTools(error, body)) rethrow;
    await for (final event in streamJson(
      client,
      uri,
      headers: headers,
      body: stripToolsFromBody(body),
      timeout: timeout,
    )) {
      yield event;
    }
  }
}

/// Calls an OpenAI-compatible `/images/generations` endpoint.
Future<GeneratedImage> openAiGenerateImage(
  http.Client client, {
  required String baseUrl,
  required String? apiKey,
  required String modelId,
  required String prompt,
  required String providerAlias,
  Duration timeout = const Duration(minutes: 3),
}) async {
  // response_format is omitted on purpose: gpt-image models reject it and
  // always return b64_json; other models default to a downloadable url.
  final decoded = await postJson(
    client,
    remoteUri(stripTrailingSlashes(baseUrl), '/images/generations'),
    headers: remoteAuthHeaders(apiKey),
    body: {'model': modelId, 'prompt': prompt, 'n': 1},
    timeout: timeout,
  );
  final data = decoded['data'];
  if (data is List && data.isNotEmpty) {
    final first = data.first;
    if (first is Map) {
      final b64 = first['b64_json'];
      if (b64 is String && b64.isNotEmpty) {
        return GeneratedImage(bytes: base64Decode(b64), mimeType: 'image/png');
      }
      final url = first['url'];
      if (url is String && url.isNotEmpty) {
        final imageResponse = await client.get(Uri.parse(url));
        if (imageResponse.statusCode >= 200 && imageResponse.statusCode < 300) {
          final contentType = imageResponse.headers['content-type'];
          return GeneratedImage(
            bytes: Uint8List.fromList(imageResponse.bodyBytes),
            mimeType: contentType ?? 'image/png',
          );
        }
      }
    }
  }
  throw InferenceFailedException(
    'The provider did not return an image.',
    providerId: providerAlias,
  );
}
