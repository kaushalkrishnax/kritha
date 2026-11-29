import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:openrouter/openrouter.dart' as or_sdk;

import '../../inference_provider.dart';
import '../../intelligence_exception.dart';
import '../../models/ai_input.dart';
import '../../models/ai_request.dart';
import '../../models/ai_response.dart';
import '../../models/model_capabilities.dart';
import '../../models/task_registry.dart';
import '../../models/tool_models.dart';
import '../../request_validation.dart';
import 'remote_http.dart';

// Adapter for OpenRouter using the typed openrouter SDK.
class OpenRouterProvider with ToolCallingAdapter implements InferenceProvider {
  static const providerAlias = 'openrouter';
  static const _defaultBaseUrl = 'https://openrouter.ai/api/v1';

  OpenRouterProvider({
    required this.config,
    required this.clientFactory,
    this.requestTimeout = const Duration(seconds: 60),
  });

  @override
  final ProviderConfig config;
  final http.Client Function() clientFactory;
  final Duration requestTimeout;

  @override
  String get alias => config.alias;

  final ValueNotifier<EngineLifecycle> _lifecycle = ValueNotifier(
    const EngineLifecycle.ready(),
  );
  bool _disposed = false;

  @override
  ValueListenable<EngineLifecycle> get lifecycle => _lifecycle;

  @override
  bool get isInitialized => _lifecycle.value.isReady;

  String _baseUrl() {
    final base = stripTrailingSlashes(config.baseUrl ?? _defaultBaseUrl);
    return base.isEmpty ? _defaultBaseUrl : base;
  }

  or_sdk.OpenRouterClient _createClient(String credential) {
    return or_sdk.OpenRouterClient(
      apiKey: credential,
      baseUrl: _baseUrl(),
      httpClient: clientFactory(),
    );
  }

  @override
  Future<void> initialize() async {
    _ensureNotDisposed();
    if (_lifecycle.value.isReady) return;
    final uri = Uri.tryParse(_baseUrl());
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
    final credential = config.apiKey?.trim() ?? '';
    final client = _createClient(credential);
    final stopwatch = Stopwatch()..start();
    try {
      final response = await client
          .chatCompletion(_buildRequest(request, model, stream: false))
          .timeout(requestTimeout);
      stopwatch.stop();
      final msg = response.choices.isNotEmpty
          ? response.choices.first.message
          : null;
      final reasoning = msg?.reasoning;
      return AiResponse(
        text: response.content ?? '',
        modelId: model.id,
        latency: stopwatch.elapsed,
        toolCalls: _callsFromSdk(msg?.toolCalls),
        metadata: _usageMetadata(response.usage),
        providerMetadata: (reasoning != null && reasoning.isNotEmpty)
            ? {'reasoning': reasoning}
            : const {},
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
    final credential = config.apiKey?.trim() ?? '';
    final client = _createClient(credential);
    final stopwatch = Stopwatch()..start();
    final buffer = StringBuffer();
    final reasoningBuffer = StringBuffer();
    final pendingCalls = <int, _PendingOpenRouterToolCall>{};
    try {
      await for (final chunk in client.streamChatCompletion(
        _buildRequest(request, model, stream: true),
      )) {
        if (chunk.choices.isEmpty) continue;
        final delta = chunk.choices.first.delta;
        if (delta == null) continue;
        final rawCalls = delta.toolCalls;
        if (rawCalls != null) {
          for (var i = 0; i < rawCalls.length; i++) {
            final tc = rawCalls[i];
            final entry = pendingCalls.putIfAbsent(
              i,
              _PendingOpenRouterToolCall.new,
            );
            if (tc.id.isNotEmpty) entry.id = tc.id;
            if (tc.function.name.isNotEmpty) entry.name ??= tc.function.name;
            if (tc.function.arguments.isNotEmpty) {
              entry.arguments.write(tc.function.arguments);
            }
          }
        }
        final text = delta.content;
        if (text == null || text.isEmpty) continue;
        buffer.write(text);
        yield AiResponse(
          text: buffer.toString(),
          modelId: model.id,
          latency: stopwatch.elapsed,
        );
      }
      if (pendingCalls.isNotEmpty) {
        final keys = pendingCalls.keys.toList()..sort();
        final calls = [
          for (final key in keys)
            if (pendingCalls[key]!.name != null &&
                pendingCalls[key]!.name!.isNotEmpty)
              ToolCall(
                id: pendingCalls[key]!.id,
                name: pendingCalls[key]!.name!,
                arguments: decodeToolArguments(
                  pendingCalls[key]!.arguments.toString(),
                ),
              ),
        ];
        if (calls.isNotEmpty) {
          yield AiResponse(
            text: buffer.toString(),
            modelId: model.id,
            latency: stopwatch.elapsed,
            toolCalls: calls,
            providerMetadata: reasoningBuffer.isNotEmpty
                ? {'reasoning': reasoningBuffer.toString()}
                : const {},
          );
        }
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
    final credential = config.apiKey?.trim() ?? '';
    final client = _createClient(credential);
    try {
      final models = await client.listModels().timeout(requestTimeout);
      return [
        for (final row in models.data) ..._normalizeSdkModel(row),
      ];
    } finally {
      client.close();
    }
  }

  @override
  Future<ProviderTestResult> test() async {
    try {
      await initialize();
      final credential = config.apiKey?.trim() ?? '';
      final client = _createClient(credential);
      try {
        await client.listModels().timeout(requestTimeout);
        return const ProviderTestResult(
          ok: true,
          message: 'OpenRouter endpoint is reachable.',
        );
      } finally {
        client.close();
      }
    } on Object catch (error) {
      return ProviderTestResult(
        ok: false,
        message: error is or_sdk.OpenRouterException
            ? error.message
            : 'The OpenRouter endpoint could not be reached.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.value = const EngineLifecycle(EngineLifecycleStage.disposed);
  }

  Iterable<DiscoveredModel> _normalizeSdkModel(or_sdk.ModelInfo row) {
    final id = row.id;
    if (id.trim().isEmpty) return const [];
    final tasks = <TaskDeclaration>{};
    final capabilities = <InferenceCapability>{};

    void addTask(String pipelineTag) {
      final declaration = declarationFromPipelineTag(
        pipelineTag,
        source: TaskMetadataSource.provider,
      );
      if (declaration == null) return;
      if (!tasks.any((t) => t.task == declaration.task)) {
        tasks.add(declaration);
      }
      capabilities.addAll(capabilitiesForTask(declaration.task));
    }

    final inputMods = {
      for (final m in row.architecture.inputModalities) m.toLowerCase(),
    };
    final outputMods = {
      for (final m in row.architecture.outputModalities) m.toLowerCase(),
    };

    if (outputMods.contains('image')) {
      addTask('text-to-image');
    }
    if (outputMods.contains('embeddings')) {
      addTask('feature-extraction');
    }
    if (outputMods.contains('text') || tasks.isEmpty) {
      addTask('text-generation');
    }
    if (inputMods.contains('image')) {
      addTask('image-text-to-text');
    }
    if (inputMods.contains('audio')) {
      addTask('audio-classification');
    }
    if (inputMods.contains('video')) {
      addTask('video-text-to-text');
    }

    return [
      DiscoveredModel(
        externalModelId: id,
        displayName: row.name.isNotEmpty ? row.name : id,
        capabilities: capabilities,
        tasks: List.unmodifiable(tasks),
        metadata: {
          'supported_parameters': row.supportedParameters,
        },
      ),
    ];
  }

  @override
  Map<String, dynamic> formatTools(
    List<ToolDefinition> tools, {
    ToolChoiceMode choice = ToolChoiceMode.auto,
  }) {
    if (tools.isEmpty) return const {};
    return {
      'tools': [
        for (final tool in _typedTools(tools)) tool.toJson(),
      ],
      'tool_choice': _typedToolChoice(choice).toJson(),
    };
  }

  List<or_sdk.ToolDefinition> _typedTools(List<ToolDefinition> tools) {
    return [
      for (final tool in tools)
        or_sdk.ToolDefinition(
          function: or_sdk.FunctionDefinition(
            name: tool.name,
            description: tool.description,
            parameters: tool.parameters,
          ),
        ),
    ];
  }

  or_sdk.ToolChoice _typedToolChoice(ToolChoiceMode choice) {
    return switch (choice) {
      ToolChoiceMode.auto => or_sdk.ToolChoice.auto(),
      ToolChoiceMode.none => or_sdk.ToolChoice.none(),
      ToolChoiceMode.required => or_sdk.ToolChoice.required(),
    };
  }

  @override
  List<ToolCall> parseToolCalls(dynamic rawResponseOrStreamChunk) =>
      openAiParseToolCalls(rawResponseOrStreamChunk);

  List<ToolCall> _callsFromSdk(List<or_sdk.ToolCall>? sdkCalls) {
    if (sdkCalls == null || sdkCalls.isEmpty) return const [];
    return [
      for (final call in sdkCalls)
        ToolCall(
          id: call.id.isNotEmpty ? call.id : null,
          name: call.function.name,
          arguments: decodeToolArguments(call.function.arguments),
        ),
    ];
  }

  @override
  Object formatToolResultMessage(List<ToolResult> results) =>
      openAiFormatToolResultMessages(results);

  or_sdk.ChatRequest _buildRequest(
    AiRequest request,
    ProviderModel model, {
    required bool stream,
  }) {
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
    final messages = <or_sdk.Message>[
      if (system.isNotEmpty) or_sdk.Message.system(system),
    ];

    for (var i = 0; i < nonSystem.length; i++) {
      final message = nonSystem[i];
      if (message.role == AiRole.tool) {
        for (final result in message.toolResults) {
          messages.add(
            or_sdk.Message(
              role: or_sdk.MessageRole.tool,
              toolCallId: result.toolCallId ?? result.toolName,
              name: result.toolName,
              content: jsonEncode(result.result),
            ),
          );
        }
        continue;
      }
      if (message.role == AiRole.assistant && message.toolCalls.isNotEmpty) {
        final reasoning = message.providerMetadata['reasoning'] as String?;
        messages.add(
          or_sdk.Message(
            role: or_sdk.MessageRole.assistant,
            content: message.text.isEmpty ? null : message.text,
            reasoning: reasoning,
            toolCalls: [
              for (var j = 0; j < message.toolCalls.length; j++)
                or_sdk.ToolCall(
                  id: message.toolCalls[j].id ?? 'call_${i}_$j',
                  type: 'function',
                  function: or_sdk.FunctionCall(
                    name: message.toolCalls[j].name,
                    arguments: jsonEncode(message.toolCalls[j].arguments),
                  ),
                ),
            ],
          ),
        );
        continue;
      }
      if (i == nonSystem.length - 1 && images.isNotEmpty) {
        messages.add(
          or_sdk.Message(
            role: or_sdk.MessageRole.user,
            content: [
              {'type': 'text', 'text': message.text},
              for (final image in images)
                {
                  'type': 'image_url',
                  'image_url': {
                    'url':
                        'data:${image.mimeType};base64,${base64Encode(image.bytes)}',
                  },
                },
            ],
          ),
        );
      } else {
        messages.add(
          message.role == AiRole.assistant
              ? or_sdk.Message.assistant(message.text)
              : or_sdk.Message.user(message.text),
        );
      }
    }

    final includeTools =
        request.tools.isNotEmpty &&
        (request.requestedTask == null ||
            request.requestedTask == AiTaskId.textGeneration);

    return or_sdk.ChatRequest(
      model: model.externalModelId,
      messages: messages,
      temperature: request.options.temperature,
      topP: request.options.topP,
      seed: request.options.seed > 0 ? request.options.seed : null,
      maxTokens: request.options.maxOutputTokens,
      tools: includeTools ? _typedTools(request.tools) : null,
      toolChoice: includeTools ? _typedToolChoice(request.toolChoice) : null,
      stream: stream,
    );
  }

  Map<String, String> _usageMetadata(or_sdk.TokenUsage? usage) {
    if (usage == null) return const {};
    return {
      'promptTokens': '${usage.promptTokens}',
      'completionTokens': '${usage.completionTokens}',
      'totalTokens': '${usage.totalTokens}',
    };
  }

  void _ensureSupported(AiRequest request, ProviderModel model) {
    const AiRequestValidator().validate(request);
    final missing = request.requiredCapabilities
        .where((cap) => !model.capabilities.contains(cap))
        .toSet();
    if (missing.isNotEmpty) {
      throw UnsupportedCapabilityException(providerId: alias, missing: missing);
    }
  }

  Object _mapError(Object error) {
    if (error is IntelligenceException) return error;
    if (error is or_sdk.AuthenticationException) {
      return ProviderUnavailableException(
        'OpenRouter rejected the configured API key.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is or_sdk.RateLimitException) {
      return InferenceFailedException(
        'OpenRouter rate limit exceeded. Please retry shortly.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is TimeoutException) {
      return InferenceFailedException(
        'OpenRouter request timed out.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is or_sdk.OpenRouterException) {
      return InferenceFailedException(
        error.message,
        providerId: alias,
        cause: error,
      );
    }
    return InferenceFailedException(
      'OpenRouter inference failed.',
      providerId: alias,
      cause: error,
    );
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

class _PendingOpenRouterToolCall {
  String? id;
  String? name;
  final StringBuffer arguments = StringBuffer();
}
