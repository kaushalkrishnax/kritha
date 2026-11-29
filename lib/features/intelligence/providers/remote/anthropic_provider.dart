import 'dart:async';
import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart' as ant;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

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

// Adapter for Anthropic Messages API using the typed anthropic_sdk_dart SDK.
class AnthropicProvider with ToolCallingAdapter implements InferenceProvider {
  static const providerAlias = 'anthropic';
  static const _defaultBaseUrl = 'https://api.anthropic.com';
  static const _defaultMaxTokens = 4096;

  AnthropicProvider({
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

  ant.AnthropicClient _createClient(String credential) {
    return ant.AnthropicClient(
      config: ant.AnthropicConfig(
        baseUrl: _baseUrl(),
        authProvider: ant.ApiKeyProvider(credential),
        apiVersion: ant.AnthropicConfig.legacyApiVersion,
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
    final credential = config.apiKey?.trim();
    if (credential == null || credential.isEmpty) {
      throw ProviderUnavailableException(
        'No API key is saved for ${config.alias}.',
        providerId: alias,
      );
    }
    final client = _createClient(credential);
    final stopwatch = Stopwatch()..start();
    try {
      final message = await client.messages.create(
        _buildRequest(request, model),
      );
      stopwatch.stop();
      final thinkingBlocks = _extractThinkingBlocks(message);
      final thinkingText = _thinkingTextFromBlocks(thinkingBlocks);
      return AiResponse(
        text: message.text,
        thinking: thinkingText,
        modelId: model.id,
        latency: stopwatch.elapsed,
        toolCalls: _callsFromMessage(message),
        metadata: _usageMetadata(message),
        providerMetadata: thinkingBlocks.isEmpty
            ? const {}
            : {'anthropic_thinking_blocks': thinkingBlocks},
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
    final client = _createClient(credential);
    final stopwatch = Stopwatch()..start();
    final buffer = StringBuffer();
    final thinkingBuffer = StringBuffer();
    final pendingBlocks = <int, _PendingAnthropicToolUse>{};
    final pendingThinking = <int, _PendingAnthropicThinkingBlock>{};
    final completedCalls = <ToolCall>[];
    final completedThinking = <Map<String, dynamic>>[];
    try {
      await for (final event in client.messages.createStream(
        _buildRequest(request, model),
      )) {
        switch (event) {
          case ant.ErrorEvent(:final message):
            throw InferenceFailedException(
              message,
              providerId: alias,
            );
          case ant.ContentBlockStartEvent(:final index, :final contentBlock):
            if (contentBlock is ant.ToolUseBlock) {
              pendingBlocks[index] = _PendingAnthropicToolUse(
                id: contentBlock.id,
                name: contentBlock.name,
                initialInput: contentBlock.input,
              );
            } else if (contentBlock is ant.ThinkingBlock) {
              pendingThinking[index] = _PendingAnthropicThinkingBlock(
                type: 'thinking',
                initialThinking: contentBlock.thinking,
                initialSignature: contentBlock.signature,
              );
              if (contentBlock.thinking.isNotEmpty) {
                thinkingBuffer.write(contentBlock.thinking);
                yield AiResponse(
                  text: buffer.toString(),
                  thinking: thinkingBuffer.toString(),
                  modelId: model.id,
                  latency: stopwatch.elapsed,
                );
              }
            } else if (contentBlock is ant.RedactedThinkingBlock) {
              completedThinking.add({
                'type': 'redacted_thinking',
                'data': contentBlock.data,
              });
            }
          case ant.ContentBlockStopEvent(:final index):
            final pending = pendingBlocks.remove(index);
            if (pending != null) {
              completedCalls.add(pending.build());
            }
            final thinking = pendingThinking.remove(index);
            if (thinking != null) {
              completedThinking.add(thinking.build());
            }
          case ant.ContentBlockDeltaEvent(:final index, :final delta):
            if (delta is ant.InputJsonDelta) {
              if (delta.partialJson.isNotEmpty) {
                pendingBlocks[index]?.inputJson.write(delta.partialJson);
              }
            } else if (delta is ant.ThinkingDelta) {
              if (delta.thinking.isNotEmpty) {
                pendingThinking[index]?.thinking.write(delta.thinking);
                thinkingBuffer.write(delta.thinking);
                yield AiResponse(
                  text: buffer.toString(),
                  thinking: thinkingBuffer.toString(),
                  modelId: model.id,
                  latency: stopwatch.elapsed,
                );
              }
            } else if (delta is ant.SignatureDelta) {
              if (delta.signature.isNotEmpty) {
                pendingThinking[index]?.signature.write(delta.signature);
              }
            } else if (delta is ant.TextDelta && delta.text.isNotEmpty) {
              buffer.write(delta.text);
              yield AiResponse(
                text: buffer.toString(),
                thinking: thinkingBuffer.toString(),
                modelId: model.id,
                latency: stopwatch.elapsed,
              );
            }
          default:
            break;
        }
      }
      for (final pending in pendingBlocks.values) {
        completedCalls.add(pending.build());
      }
      for (final thinking in pendingThinking.values) {
        completedThinking.add(thinking.build());
      }
      if (completedCalls.isNotEmpty || completedThinking.isNotEmpty) {
        yield AiResponse(
          text: buffer.toString(),
          thinking: thinkingBuffer.toString(),
          modelId: model.id,
          latency: stopwatch.elapsed,
          toolCalls: completedCalls,
          providerMetadata: completedThinking.isEmpty
              ? const {}
              : {'anthropic_thinking_blocks': completedThinking},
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
    final credential = config.apiKey?.trim() ?? '';
    final client = _createClient(credential);
    try {
      final response = await client.models.list();
      return [
        for (final row in response.data) ..._normalizeSdkModel(row),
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
        await client.models.list(limit: 1);
        return const ProviderTestResult(
          ok: true,
          message: 'Anthropic endpoint is reachable.',
        );
      } finally {
        client.close();
      }
    } on Object catch (error) {
      return ProviderTestResult(
        ok: false,
        message: error is ant.ApiException
            ? 'The endpoint returned HTTP ${error.statusCode}.'
            : 'The Anthropic endpoint could not be reached.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.value = const EngineLifecycle(EngineLifecycleStage.disposed);
  }

  Iterable<DiscoveredModel> _normalizeSdkModel(ant.ModelInfo row) {
    final id = row.id;
    if (id.trim().isEmpty) return const [];
    final tasks = <TaskDeclaration>{
      declarationFromPipelineTag(
        'text-generation',
        source: TaskMetadataSource.provider,
      )!,
    };
    final capabilities = <InferenceCapability>{
      InferenceCapability.textGeneration,
    };
    final hasVisionCap = row.capabilities?.imageInput.supported == true;
    final lower = id.toLowerCase();
    final inferredVision = row.capabilities == null &&
        lower.startsWith('claude-') &&
        !lower.startsWith('claude-2') &&
        !lower.startsWith('claude-instant');
    if (hasVisionCap || inferredVision) {
      tasks.add(
        declarationFromPipelineTag(
          'image-text-to-text',
          source: TaskMetadataSource.provider,
        )!,
      );
      capabilities.add(InferenceCapability.imageInput);
    }
    return [
      DiscoveredModel(
        externalModelId: id,
        displayName: row.displayName.isNotEmpty ? row.displayName : id,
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

  List<ant.ToolDefinition> _typedTools(List<ToolDefinition> tools) {
    return [
      for (final tool in tools)
        ant.ToolDefinition.custom(
          ant.Tool(
            name: tool.name,
            description: tool.description,
            inputSchema: ant.InputSchema.fromJson(tool.parameters),
          ),
        ),
    ];
  }

  ant.ToolChoice _typedToolChoice(ToolChoiceMode choice) {
    return switch (choice) {
      ToolChoiceMode.auto => ant.ToolChoice.auto(),
      ToolChoiceMode.none => ant.ToolChoice.none(),
      ToolChoiceMode.required => ant.ToolChoice.any(),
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

  List<ToolCall> _callsFromMessage(ant.Message message) {
    return [
      for (final block in message.toolUseBlocks)
        ToolCall(
          id: block.id,
          name: block.name,
          arguments: block.input,
        ),
    ];
  }

  @override
  Object formatToolResultMessage(List<ToolResult> results) {
    return _typedToolResultMessage(results).toJson();
  }

  ant.InputMessage _typedToolResultMessage(List<ToolResult> results) {
    return ant.InputMessage(
      role: ant.MessageRole.user,
      content: ant.MessageContent.blocks([
        for (final result in results)
          ant.ToolResultInputBlock(
            toolUseId: result.toolCallId ?? result.toolName,
            content: [ant.ToolResultTextContent(jsonEncode(result.result))],
            isError: result.isError,
          ),
      ]),
    );
  }

  ant.MessageCreateRequest _buildRequest(AiRequest request, ProviderModel model) {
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
    final messages = <ant.InputMessage>[];
    for (var i = 0; i < nonSystem.length; i++) {
      final message = nonSystem[i];
      if (message.role == AiRole.tool) {
        messages.add(_typedToolResultMessage(message.toolResults));
        continue;
      }
      if (message.role == AiRole.assistant && message.toolCalls.isNotEmpty) {
        final thinkingBlocks =
            message.providerMetadata['anthropic_thinking_blocks'];
        final blocks = <ant.InputContentBlock>[
          if (thinkingBlocks is List)
            for (final block in thinkingBlocks)
              if (block is Map)
                ant.InputContentBlock.fromJson({
                  for (final e in block.entries) '${e.key}': e.value,
                }),
          if (message.text.isNotEmpty) ant.TextInputBlock(message.text),
          for (var j = 0; j < message.toolCalls.length; j++)
            ant.ToolUseInputBlock(
              id: message.toolCalls[j].id ?? 'toolu_${i}_$j',
              name: message.toolCalls[j].name,
              input: message.toolCalls[j].arguments,
            ),
        ];
        messages.add(
          ant.InputMessage(
            role: ant.MessageRole.assistant,
            content: ant.MessageContent.blocks(blocks),
          ),
        );
        continue;
      }
      if (i == nonSystem.length - 1 && mediaInputs.isNotEmpty) {
        final blocks = <ant.InputContentBlock>[
          for (final input in mediaInputs)
            if (input is AiImageInput)
              ant.ImageInputBlock(
                ant.ImageSource.base64(
                  data: base64Encode(input.bytes),
                  mediaType: ant.ImageMediaType.fromJson(input.mimeType),
                ),
              )
            else if (input is AiFileInput)
              ant.DocumentInputBlock(
                ant.DocumentSource.base64Pdf(
                  base64Encode(input.bytes),
                ),
              ),
          ant.TextInputBlock(message.text),
        ];
        messages.add(
          ant.InputMessage(
            role: message.role == AiRole.assistant
                ? ant.MessageRole.assistant
                : ant.MessageRole.user,
            content: ant.MessageContent.blocks(blocks),
          ),
        );
      } else {
        messages.add(
          ant.InputMessage(
            role: message.role == AiRole.assistant
                ? ant.MessageRole.assistant
                : ant.MessageRole.user,
            content: ant.MessageContent.text(message.text),
          ),
        );
      }
    }

    final includeTools =
        request.tools.isNotEmpty &&
        (request.requestedTask == null ||
            request.requestedTask == AiTaskId.textGeneration);

    return ant.MessageCreateRequest(
      model: model.externalModelId,
      maxTokens: request.options.maxOutputTokens ?? _defaultMaxTokens,
      system: system.isEmpty ? null : ant.SystemPrompt.text(system),
      messages: messages,
      temperature: request.options.temperature,
      topP: request.options.topP,
      topK: request.options.topK,
      tools: includeTools ? _typedTools(request.tools) : null,
      toolChoice: includeTools ? _typedToolChoice(request.toolChoice) : null,
    );
  }

  List<Map<String, dynamic>> _extractThinkingBlocks(ant.Message message) {
    final blocks = <Map<String, dynamic>>[];
    for (final block in message.content) {
      if (block is ant.ThinkingBlock) {
        blocks.add(block.toJson());
      } else if (block is ant.RedactedThinkingBlock) {
        blocks.add(block.toJson());
      }
    }
    return blocks;
  }

  String _thinkingTextFromBlocks(List<Map<String, dynamic>> blocks) {
    final buffer = StringBuffer();
    for (final block in blocks) {
      if (block['type'] == 'thinking') {
        final t = block['thinking'];
        if (t is String && t.isNotEmpty) {
          if (buffer.isNotEmpty) buffer.writeln('\n');
          buffer.write(t);
        }
      }
    }
    return buffer.toString();
  }

  Map<String, String> _usageMetadata(ant.Message message) {
    final usage = message.usage;
    return {
      'promptTokens': '${usage.inputTokens}',
      'completionTokens': '${usage.outputTokens}',
      'totalTokens': '${usage.inputTokens + usage.outputTokens}',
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
    if (error is ant.AuthenticationException) {
      return ProviderUnavailableException(
        'Anthropic rejected the configured API key.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is ant.RateLimitException) {
      return InferenceFailedException(
        'Anthropic rate limit exceeded. Please retry shortly.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is ant.TimeoutException || error is TimeoutException) {
      return InferenceFailedException(
        'Anthropic request timed out.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is ant.ApiException) {
      return InferenceFailedException(
        error.message,
        providerId: alias,
        cause: error,
      );
    }
    return InferenceFailedException(
      'Anthropic inference failed.',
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

class _PendingAnthropicThinkingBlock {
  _PendingAnthropicThinkingBlock({
    required this.type,
    String initialThinking = '',
    String initialSignature = '',
  }) {
    if (initialThinking.isNotEmpty) thinking.write(initialThinking);
    if (initialSignature.isNotEmpty) signature.write(initialSignature);
  }

  final String type;
  final StringBuffer thinking = StringBuffer();
  final StringBuffer signature = StringBuffer();

  Map<String, dynamic> build() => {
    'type': type,
    'thinking': thinking.toString(),
    if (signature.isNotEmpty) 'signature': signature.toString(),
  };
}
