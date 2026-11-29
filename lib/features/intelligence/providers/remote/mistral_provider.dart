import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mistralai_dart/mistralai_dart.dart' as mis;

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

// Adapter for Mistral AI using the typed mistralai_dart SDK.
class MistralProvider with ToolCallingAdapter implements InferenceProvider {
  static const providerAlias = 'mistral';
  static const _defaultBaseUrl = 'https://api.mistral.ai';

  MistralProvider({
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
    var base = stripTrailingSlashes(config.baseUrl ?? _defaultBaseUrl);
    if (base.isEmpty) return _defaultBaseUrl;
    if (base.endsWith('/v1')) {
      base = base.substring(0, base.length - 3);
    }
    return base;
  }

  mis.MistralClient _createClient(String credential) {
    return mis.MistralClient(
      config: mis.MistralConfig(
        baseUrl: _baseUrl(),
        authProvider: mis.ApiKeyProvider(credential),
        timeout: requestTimeout,
      ),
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
      final response = await client.chat.create(
        request: _buildRequest(request, model),
      );
      stopwatch.stop();
      final firstChoice = response.choices.isNotEmpty
          ? response.choices.first
          : null;
      return AiResponse(
        text: response.text ?? '',
        thinking: _extractThinking(firstChoice?.message?.content),
        modelId: model.id,
        latency: stopwatch.elapsed,
        toolCalls: _callsFromSdk(response.toolCalls),
        metadata: _usageMetadata(response.usage),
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
    final thinkingBuffer = StringBuffer();
    final pendingCalls = <int, _PendingMistralToolCall>{};
    try {
      await for (final chunk in client.chat.createStream(
        request: _buildRequest(request, model),
      )) {
        final choices = chunk.choices;
        if (choices.isEmpty) continue;
        final delta = choices.first.delta;
        final rawCalls = delta.toolCalls;
        if (rawCalls != null) {
          for (var i = 0; i < rawCalls.length; i++) {
            final tc = rawCalls[i];
            final idx = tc.index ?? i;
            final entry = pendingCalls.putIfAbsent(
              idx,
              _PendingMistralToolCall.new,
            );
            if (tc.id.isNotEmpty) entry.id = tc.id;
            if (tc.function.name.isNotEmpty) entry.name ??= tc.function.name;
            if (tc.function.arguments.isNotEmpty) {
              entry.arguments.write(tc.function.arguments);
            }
          }
        }
        final content = delta.content;
        final thoughtChunk = _extractThinking(content);
        final text = switch (content) {
          mis.MessageTextContent(:final text) => text,
          mis.MessagePartsContent() => content.text,
          _ => null,
        };
        final hasText = text != null && text.isNotEmpty;
        final hasThought = thoughtChunk.isNotEmpty;
        if (hasThought) thinkingBuffer.write(thoughtChunk);
        if (hasText) buffer.write(text);
        if (!hasText && !hasThought) continue;
        yield AiResponse(
          text: buffer.toString(),
          thinking: thinkingBuffer.toString(),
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
            thinking: thinkingBuffer.toString(),
            modelId: model.id,
            latency: stopwatch.elapsed,
            toolCalls: calls,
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
      final list = await client.models.list();
      return [
        for (final row in list.data) ..._normalizeSdkModel(row),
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
        await client.models.list();
        return const ProviderTestResult(
          ok: true,
          message: 'Mistral endpoint is reachable.',
        );
      } finally {
        client.close();
      }
    } on Object catch (error) {
      return ProviderTestResult(
        ok: false,
        message: error is mis.ApiException
            ? 'The endpoint returned HTTP ${error.statusCode}.'
            : 'The Mistral endpoint could not be reached.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.value = const EngineLifecycle(EngineLifecycleStage.disposed);
  }

  Iterable<DiscoveredModel> _normalizeSdkModel(mis.Model row) {
    final id = row.id;
    if (id.trim().isEmpty) return const [];
    final lower = id.toLowerCase();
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

    if (lower.contains('embed')) {
      addTask('feature-extraction');
    } else {
      addTask('text-generation');
      final caps = row.capabilities;
      if (caps.vision == true ||
          lower.contains('pixtral') ||
          lower.contains('vision')) {
        addTask('image-text-to-text');
      }
      if (caps.audio == true || lower.contains('voxtral')) {
        addTask('audio-classification');
      }
    }

    return [
      DiscoveredModel(
        externalModelId: id,
        displayName: (row.name != null && row.name!.isNotEmpty) ? row.name! : id,
        capabilities: capabilities,
        tasks: List.unmodifiable(tasks),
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

  List<mis.Tool> _typedTools(List<ToolDefinition> tools) {
    return [
      for (final tool in tools)
        mis.Tool.function(
          name: tool.name,
          description: tool.description,
          parameters: tool.parameters,
        ),
    ];
  }

  mis.ToolChoice _typedToolChoice(ToolChoiceMode choice) {
    return switch (choice) {
      ToolChoiceMode.auto => const mis.ToolChoiceAuto(),
      ToolChoiceMode.none => const mis.ToolChoiceNone(),
      ToolChoiceMode.required => const mis.ToolChoiceAny(),
    };
  }

  @override
  List<ToolCall> parseToolCalls(dynamic rawResponseOrStreamChunk) =>
      openAiParseToolCalls(rawResponseOrStreamChunk);

  List<ToolCall> _callsFromSdk(List<mis.ToolCall> sdkCalls) {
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

  mis.ChatCompletionRequest _buildRequest(
    AiRequest request,
    ProviderModel model,
  ) {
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
    final messages = <mis.ChatMessage>[
      if (system.isNotEmpty) mis.ChatMessage.system(system),
    ];
    for (var i = 0; i < nonSystem.length; i++) {
      final message = nonSystem[i];
      if (message.role == AiRole.tool) {
        for (final result in message.toolResults) {
          messages.add(
            mis.ChatMessage.tool(
              toolCallId: result.toolCallId ?? result.toolName,
              name: result.toolName,
              content: jsonEncode(result.result),
            ),
          );
        }
        continue;
      }
      if (message.role == AiRole.assistant && message.toolCalls.isNotEmpty) {
        messages.add(
          mis.ChatMessage.assistant(
            message.text.isEmpty ? null : message.text,
            toolCalls: [
              for (var j = 0; j < message.toolCalls.length; j++)
                mis.ToolCall(
                  id: message.toolCalls[j].id ?? 'call_${i}_$j',
                  function: mis.FunctionCall(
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
          mis.ChatMessage.userMultimodal([
            mis.ContentPart.text(message.text),
            for (final image in images)
              mis.ContentPart.imageUrl(
                'data:${image.mimeType};base64,${base64Encode(image.bytes)}',
              ),
          ]),
        );
      } else {
        messages.add(
          message.role == AiRole.assistant
              ? mis.ChatMessage.assistant(message.text)
              : mis.ChatMessage.user(message.text),
        );
      }
    }

    final includeTools =
        request.tools.isNotEmpty &&
        (request.requestedTask == null ||
            request.requestedTask == AiTaskId.textGeneration);

    return mis.ChatCompletionRequest(
      model: model.externalModelId,
      messages: messages,
      temperature: request.options.temperature,
      topP: request.options.topP,
      randomSeed: request.options.seed > 0 ? request.options.seed : null,
      maxTokens: request.options.maxOutputTokens,
      tools: includeTools ? _typedTools(request.tools) : null,
      toolChoice: includeTools ? _typedToolChoice(request.toolChoice) : null,
    );
  }

  String _extractThinking(mis.MessageContent? content) {
    if (content is! mis.MessagePartsContent) return '';
    final buffer = StringBuffer();
    for (final part in content.parts) {
      if (part is mis.ThinkContentPart) {
        for (final inner in part.thinking) {
          if (inner is mis.TextContentPart && inner.text.isNotEmpty) {
            buffer.write(inner.text);
          }
        }
      }
    }
    return buffer.toString();
  }

  Map<String, String> _usageMetadata(mis.UsageInfo? usage) {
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
    if (error is mis.AuthenticationException) {
      return ProviderUnavailableException(
        'Mistral rejected the configured API key.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is mis.RateLimitException) {
      return InferenceFailedException(
        'Mistral rate limit exceeded. Please retry shortly.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is mis.TimeoutException || error is TimeoutException) {
      return InferenceFailedException(
        'Mistral request timed out.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is mis.ApiException) {
      return InferenceFailedException(
        error.message,
        providerId: alias,
        cause: error,
      );
    }
    return InferenceFailedException(
      'Mistral inference failed.',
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

class _PendingMistralToolCall {
  String? id;
  String? name;
  final StringBuffer arguments = StringBuffer();
}
