import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../intelligence_exception.dart';
import '../../models/ai_input.dart';
import '../../models/ai_request.dart';
import '../../models/ai_response.dart';
import '../../models/model_capabilities.dart';
import '../../models/task_registry.dart';
import '../../models/tool_models.dart';
import '../../request_validation.dart';
import '../../inference_provider.dart';
import 'remote_http.dart';

/// Adapter for the Anthropic Messages API.
class AnthropicProvider
    with ToolCallingAdapter
    implements InferenceProvider {
  static const providerAlias = 'anthropic';

  AnthropicProvider({
    required this.config,
    required this.clientFactory,
    this.requestTimeout = const Duration(seconds: 60),
    this.defaultMaxTokens = 4096,
  });

  @override
  final ProviderConfig config;
  final http.Client Function() clientFactory;
  final Duration requestTimeout;
  final int defaultMaxTokens;

  @override
  String get alias => config.alias;

  

  final ValueNotifier<EngineLifecycle> _lifecycle =
      ValueNotifier(const EngineLifecycle.ready());
  bool _disposed = false;

  @override
  ValueListenable<EngineLifecycle> get lifecycle => _lifecycle;

  @override
  bool get isInitialized => _lifecycle.value.isReady;

  Uri _messagesUri() {
    final base = stripTrailingSlashes(config.baseUrl ?? '');
    final normalized = base.endsWith('/v1') ? base : '$base/v1';
    return remoteUri(normalized, '/messages');
  }

  @override
  Future<void> initialize() async {
    _ensureNotDisposed();
    if (_lifecycle.value.isReady) return;
    if (config.apiKey == null || config.apiKey!.trim().isEmpty) {
      _publishFailure('No API key is saved for ${config.alias}.');
      throw ProviderUnavailableException(
        'No API key is saved for ${config.alias}.',
        providerId: alias,
      );
    }
    final uri = Uri.tryParse(config.baseUrl ?? '');
    if (uri == null || uri.host.isEmpty) {
      _publishFailure('The provider endpoint is not a valid HTTP URL.');
      throw ProviderUnavailableException(
        'The provider endpoint is not a valid HTTP URL.',
        providerId: alias,
      );
    }
    _lifecycle.value = const EngineLifecycle.ready();
  }

  @override
  Future<AiResponse> generate(AiRequest request, ProviderModel model) async {
    _ensureSupported(request, model);
    _ensureNotDisposed();
    await initialize();
    final credential = config.apiKey?.trim();
    if (credential == null || credential.isEmpty) {
      throw ProviderUnavailableException(
        'No API key is saved for ${config.alias}.',
        providerId: alias,
      );
    }
    final client = clientFactory();
    final stopwatch = Stopwatch()..start();
    try {
      final decoded = await postJson(
        client,
        _messagesUri(),
        headers: anthropicHeaders(credential),
        body: _body(request, model),
      );
      stopwatch.stop();
      return AiResponse(
        text: _textFromResponse(decoded),
        modelId: model.id,
        latency: stopwatch.elapsed,
        toolCalls: parseToolCalls(decoded),
        metadata: _usageMetadata(decoded),
      );
    } on Object catch (error, stackTrace) {
      stopwatch.stop();
      Error.throwWithStackTrace(_mapError(error), stackTrace);
    } finally {
      client.close();
    }
  }

  @override
  Stream<AiResponse> stream(AiRequest request, ProviderModel model) async* {
    _ensureSupported(request, model);
    _ensureNotDisposed();
    await initialize();
    final credential = config.apiKey?.trim();
    if (credential == null || credential.isEmpty) {
      throw ProviderUnavailableException(
        'No API key is saved for ${config.alias}.',
        providerId: alias,
      );
    }
    final client = clientFactory();
    final stopwatch = Stopwatch()..start();
    final buffer = StringBuffer();
    final pendingBlocks = <int, _PendingAnthropicToolUse>{};
    final completedCalls = <ToolCall>[];
    try {
      await for (final event in streamJson(
        client,
        _messagesUri(),
        headers: anthropicHeaders(credential, stream: true),
        body: _body(request, model, stream: true),
      )) {
        final type = event['type'];
        if (type == 'error') {
          throw InferenceFailedException(
            _errorMessage(event) ?? 'The provider stream failed.',
            providerId: alias,
          );
        }
        if (type == 'content_block_start') {
          final index = event['index'] is num
              ? (event['index'] as num).toInt()
              : 0;
          final block = event['content_block'];
          if (block is Map && block['type'] == 'tool_use') {
            final name = block['name'];
            if (name is String && name.isNotEmpty) {
              pendingBlocks[index] = _PendingAnthropicToolUse(
                id: block['id'] is String ? block['id'] as String : null,
                name: name,
                initialInput: block['input'] is Map
                    ? decodeToolArguments(block['input'])
                    : null,
              );
            }
          }
          continue;
        }
        if (type == 'content_block_stop') {
          final index = event['index'] is num
              ? (event['index'] as num).toInt()
              : 0;
          final pending = pendingBlocks.remove(index);
          if (pending != null) {
            completedCalls.add(pending.build());
          }
          continue;
        }
        if (type != 'content_block_delta') continue;
        final delta = event['delta'];
        if (delta is! Map) continue;
        if (delta['type'] == 'input_json_delta') {
          final index = event['index'] is num
              ? (event['index'] as num).toInt()
              : 0;
          final partial = delta['partial_json'];
          if (partial is String && partial.isNotEmpty) {
            pendingBlocks[index]?.inputJson.write(partial);
          }
          continue;
        }
        if (delta['text'] is! String) continue;
        final text = delta['text'] as String;
        if (text.isEmpty) continue;
        buffer.write(text);
        yield AiResponse(
          text: buffer.toString(),
          modelId: model.id,
          latency: stopwatch.elapsed,
        );
      }
      for (final pending in pendingBlocks.values) {
        completedCalls.add(pending.build());
      }
      if (completedCalls.isNotEmpty) {
        yield AiResponse(
          text: buffer.toString(),
          modelId: model.id,
          latency: stopwatch.elapsed,
          toolCalls: completedCalls,
        );
      }
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(_mapError(error), stackTrace);
    } finally {
      stopwatch.stop();
      client.close();
    }
  }

  @override
  Future<List<DiscoveredModel>> discoverModels() async {
    await initialize();
    final client = clientFactory();
    final credential = config.apiKey?.trim();
    try {
      final base = stripTrailingSlashes(config.baseUrl ?? '');
      final response = await client
          .get(remoteUri(base, '/models'), headers: anthropicHeaders(credential))
          .timeout(requestTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(
          'Anthropic model discovery returned HTTP ${response.statusCode}.',
        );
      }
      final decoded = jsonDecode(response.body);
      final rows = _listRows(decoded);
      return [
        for (final row in rows) ..._normalize(row),
      ];
    } finally {
      client.close();
    }
  }

  @override
  Future<ProviderTestResult> test() async {
    try {
      await initialize();
      final client = clientFactory();
      final credential = config.apiKey?.trim();
      try {
        final base = stripTrailingSlashes(config.baseUrl ?? '');
        final response = await client
            .get(
              remoteUri(base, '/models'),
              headers: anthropicHeaders(credential),
            )
            .timeout(requestTimeout);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return const ProviderTestResult(
            ok: true,
            message: 'Anthropic endpoint is reachable.',
          );
        }
        return ProviderTestResult(
          ok: false,
          message: 'The endpoint returned HTTP ${response.statusCode}.',
        );
      } finally {
        client.close();
      }
    } on Object {
      return const ProviderTestResult(
        ok: false,
        message: 'The Anthropic endpoint could not be reached.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.value = const EngineLifecycle(EngineLifecycleStage.disposed);
  }

  List<Map> _listRows(Object? decoded) {
    if (decoded is! Map) return const [];
    final data = decoded['data'];
    if (data is List) return data.whereType<Map>().toList();
    return const [];
  }

  Iterable<DiscoveredModel> _normalize(Map row) {
    final id = _string(row['id']) ?? _string(row['name']);
    if (id == null || id.trim().isEmpty) return const [];
    final tasks = <TaskDeclaration>{
      declarationFromPipelineTag('text-generation',
          source: TaskMetadataSource.provider)!,
    };
    final capabilities = <InferenceCapability>{
      InferenceCapability.textGeneration,
    };
    final caps = row['capabilities'];
    final hasVisionCap = caps is Map &&
        (caps['image_input'] == true || caps['supports_vision'] == true);
    final lower = id.toLowerCase();
    final inferredVision = caps == null &&
        lower.startsWith('claude-') &&
        !lower.startsWith('claude-2') &&
        !lower.startsWith('claude-instant');
    if (hasVisionCap || inferredVision) {
      tasks.add(declarationFromPipelineTag('image-text-to-text',
          source: TaskMetadataSource.provider)!);
      capabilities.add(InferenceCapability.imageInput);
    }
    return [
      DiscoveredModel(
        externalModelId: id,
        displayName: _string(row['display_name']) ??
            _string(row['displayName']) ??
            id,
        capabilities: capabilities,
        tasks: List.unmodifiable(tasks),
      ),
    ];
  }

  String? _string(Object? value) => value is String ? value : null;

  @override
  Map<String, dynamic> formatTools(
    List<ToolDefinition> tools, {
    ToolChoiceMode choice = ToolChoiceMode.auto,
  }) {
    if (tools.isEmpty) return const {};
    return {
      'tools': [
        for (final tool in tools)
          {
            'name': tool.name,
            'description': tool.description,
            'input_schema': tool.parameters,
          },
      ],
      'tool_choice': {
        'type': switch (choice) {
          ToolChoiceMode.auto => 'auto',
          ToolChoiceMode.none => 'none',
          ToolChoiceMode.required => 'any',
        },
      },
    };
  }

  @override
  List<ToolCall> parseToolCalls(dynamic rawResponseOrStreamChunk) {
    if (rawResponseOrStreamChunk is! Map) return const [];
    final content = rawResponseOrStreamChunk['content'];
    if (content is! List) return const [];
    final calls = <ToolCall>[];
    for (final item in content) {
      if (item is! Map || item['type'] != 'tool_use') continue;
      final name = item['name'];
      if (name is! String || name.isEmpty) continue;
      calls.add(
        ToolCall(
          id: item['id'] is String ? item['id'] as String : null,
          name: name,
          arguments: decodeToolArguments(item['input']),
        ),
      );
    }
    return calls;
  }

  @override
  Object formatToolResultMessage(List<ToolResult> results) {
    return {
      'role': 'user',
      'content': [
        for (final result in results)
          {
            'type': 'tool_result',
            'tool_use_id': result.toolCallId ?? result.toolName,
            'content': jsonEncode(result.result),
            'is_error': result.isError,
          },
      ],
    };
  }

  Map<String, dynamic> _body(AiRequest request, ProviderModel model,
      {bool stream = false}) {
    final system = [
      for (final message in request.messages)
        if (message.role == AiRole.system) message.text.trim(),
    ].where((text) => text.isNotEmpty).join('\n\n');
    final nonSystem = [
      for (final message in request.messages)
        if (message.role != AiRole.system) message,
    ];
    final mediaInputs = [
      for (final input in request.inputs)
        if (input is AiImageInput ||
            (input is AiFileInput && input.mimeType == 'application/pdf'))
          input,
    ];
    final messages = <Map<String, dynamic>>[];
    for (var i = 0; i < nonSystem.length; i++) {
      final message = nonSystem[i];
      if (message.role == AiRole.tool) {
        messages.add(
          formatToolResultMessage(message.toolResults) as Map<String, dynamic>,
        );
        continue;
      }
      if (message.role == AiRole.assistant && message.toolCalls.isNotEmpty) {
        messages.add({
          'role': 'assistant',
          'content': [
            if (message.text.isNotEmpty) {'type': 'text', 'text': message.text},
            for (var j = 0; j < message.toolCalls.length; j++)
              {
                'type': 'tool_use',
                'id': message.toolCalls[j].id ?? 'toolu_${i}_$j',
                'name': message.toolCalls[j].name,
                'input': message.toolCalls[j].arguments,
              },
          ],
        });
        continue;
      }
      if (i == nonSystem.length - 1 && mediaInputs.isNotEmpty) {
        messages.add({
          'role': message.role == AiRole.assistant ? 'assistant' : 'user',
          'content': [
            for (final input in mediaInputs)
              if (input is AiImageInput)
                {
                  'type': 'image',
                  'source': {
                    'type': 'base64',
                    'media_type': input.mimeType,
                    'data': base64Encode(input.bytes),
                  },
                }
              else if (input is AiFileInput)
                {
                  'type': 'document',
                  'source': {
                    'type': 'base64',
                    'media_type': input.mimeType,
                    'data': base64Encode(input.bytes),
                  },
                },
            {'type': 'text', 'text': message.text},
          ],
        });
      } else {
        messages.add({
          'role': message.role == AiRole.assistant ? 'assistant' : 'user',
          'content': message.text,
        });
      }
    }
    final includeTools =
        request.tools.isNotEmpty &&
        (request.requestedTask == null ||
            request.requestedTask == AiTaskId.textGeneration);
    return {
      'model': model.externalModelId,
      'max_tokens': request.options.maxOutputTokens ?? defaultMaxTokens,
      'messages': messages,
      if (system.isNotEmpty) 'system': system,
      'temperature': request.options.temperature,
      'top_p': request.options.topP,
      'top_k': request.options.topK,
      if (includeTools)
        ...formatTools(request.tools, choice: request.toolChoice),
      if (stream) 'stream': true,
    };
  }

  String _textFromResponse(Map<String, dynamic> response) {
    final content = response['content'];
    if (content is! List) return '';
    return [
      for (final item in content)
        if (item is Map && item['text'] is String) item['text'] as String,
    ].join();
  }

  Map<String, String> _usageMetadata(Map<String, dynamic> response) {
    final usage = response['usage'];
    if (usage is! Map) return const {};
    return {
      if (usage['input_tokens'] != null)
        'promptTokens': '${usage['input_tokens']}',
      if (usage['output_tokens'] != null)
        'completionTokens': '${usage['output_tokens']}',
    };
  }

  void _ensureSupported(AiRequest request, ProviderModel model) {
    const AiRequestValidator().validate(request);
    final requestedModel = request.modelId;
    if (requestedModel != null && requestedModel != model.id) {
      throw ProviderUnavailableException(
        'This provider serves ${model.id}, not "$requestedModel".',
        providerId: alias,
      );
    }
    if (request.responseSchema != null) {
      throw UnsupportedCapabilityException(
        providerId: alias,
        missing: const {InferenceCapability.structuredOutput},
      );
    }
    final missing = request.requiredCapabilities
        .where((capability) => !model.capabilities.contains(capability))
        .toSet();
    if (missing.isNotEmpty) {
      throw UnsupportedCapabilityException(providerId: alias, missing: missing);
    }
  }

  IntelligenceException _mapError(Object error) {
    if (error is IntelligenceException) return error;
    if (error is SocketException ||
        error is TimeoutException ||
        error is http.ClientException) {
      return remoteTransportFailure(alias, error);
    }
    return InferenceFailedException(
      'The provider failed to complete the request.',
      providerId: alias,
      cause: error,
    );
  }

  String? _errorMessage(Map<String, dynamic> event) {
    final error = event['error'];
    if (error is Map && error['message'] is String) {
      return error['message'] as String;
    }
    return null;
  }

  void _publishFailure(String message) {
    if (_disposed) return;
    _lifecycle.value = EngineLifecycle(
      EngineLifecycleStage.initializationFailed,
      message: message,
    );
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw ProviderUnavailableException(
        'The provider has been disposed.',
        providerId: alias,
      );
    }
  }
}

class _PendingAnthropicToolUse {
  _PendingAnthropicToolUse({
    required this.id,
    required this.name,
    this.initialInput,
  });

  final String? id;
  final String name;
  final Map<String, dynamic>? initialInput;
  final StringBuffer inputJson = StringBuffer();

  ToolCall build() {
    final jsonText = inputJson.toString().trim();
    final arguments = jsonText.isNotEmpty
        ? decodeToolArguments(jsonText)
        : (initialInput ?? const <String, dynamic>{});
    return ToolCall(id: id, name: name, arguments: arguments);
  }
}
