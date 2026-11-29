import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:litertlm/litertlm.dart' as lite;

import '../../../../models/model_record.dart';
import '../../intelligence_exception.dart';
import '../../models/ai_input.dart';
import '../../models/ai_request.dart';
import '../../models/ai_response.dart';
import '../../models/model_capabilities.dart';
import '../../models/task_registry.dart';
import '../../models/tool_models.dart';
import '../../inference_provider.dart';
import '../../request_validation.dart';

/// Engine-level seam over litertlm to test mappings and errors without native
/// libraries.
abstract interface class LiteRtLmEngine {
  Future<void> initialize();

  Future<lite.Message> complete({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  });

  /// Streams message fragments for one turn; cancelling aborts native generation.
  Stream<lite.Message> stream({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  });

  Future<void> dispose();
}

/// Real LiteRT-LM engine; native initialization is deferred until execution.
class NativeLiteRtLmEngine implements LiteRtLmEngine {
  NativeLiteRtLmEngine({
    required this.modelPath,
    this.backend = const lite.Backend.cpu(),
  });

  final String modelPath;
  final lite.Backend backend;

  lite.Engine? _engine;

  @override
  Future<void> initialize() async {
    if (_engine != null) return;
    final engine = lite.Engine(
      engineConfig: lite.EngineConfig(modelPath: modelPath, backend: backend),
    );
    try {
      await engine.initialize();
    } on Object {
      await engine.dispose();
      rethrow;
    }
    _engine = engine;
  }

  @override
  Future<lite.Message> complete({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  }) async {
    final engine = _engine;
    if (engine == null) {
      throw StateError('The LiteRT-LM engine has not been initialized.');
    }
    final active = await engine.createConversation(conversation);
    try {
      return await active.sendMessage(message);
    } finally {
      await active.dispose();
    }
  }

  @override
  Stream<lite.Message> stream({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  }) {
    final engine = _engine;
    if (engine == null) {
      return Stream.error(
        StateError('The LiteRT-LM engine has not been initialized.'),
      );
    }

    late StreamController<lite.Message> controller;
    StreamSubscription<lite.Message>? subscription;
    lite.Conversation? active;
    var cleanedUp = false;

    Future<void> cleanup() async {
      if (cleanedUp) return;
      cleanedUp = true;
      final current = subscription;
      subscription = null;
      try {
        await current?.cancel();
      } on Object {
        // Native stream may already be closed.
      }
      final conversation = active;
      active = null;
      try {
        await conversation?.dispose();
      } on Object {
        // Disposing a failed conversation is best-effort.
      }
    }

    controller = StreamController<lite.Message>(
      onListen: () async {
        try {
          final created = await engine.createConversation(conversation);
          if (cleanedUp) {
            await created.dispose();
            return;
          }
          active = created;
          subscription = created
              .sendMessageStream(message)
              .listen(
                (chunk) {
                  if (!chunk.isEmpty) controller.add(chunk);
                },
                onError: (Object error, StackTrace stackTrace) {
                  if (!controller.isClosed) {
                    controller.addError(error, stackTrace);
                    unawaited(controller.close());
                  }
                },
                onDone: () {
                  if (!controller.isClosed) unawaited(controller.close());
                },
                cancelOnError: true,
              );
        } on Object catch (error, stackTrace) {
          if (!controller.isClosed) {
            controller.addError(error, stackTrace);
            await controller.close();
          }
          await cleanup();
        }
      },
      onCancel: cleanup,
    );
    unawaited(controller.done.whenComplete(cleanup));

    return controller.stream;
  }

  @override
  Future<void> dispose() async {
    final engine = _engine;
    _engine = null;
    await engine?.dispose();
  }
}

/// Local LiteRT-LM provider. Executes models through the on-device LiteRT-LM
/// runtime; never makes network requests.
class LiteRtLmLocalProvider
    with ToolCallingAdapter
    implements InferenceProvider {
  static const providerAlias = 'local-litertlm';

  LiteRtLmLocalProvider({
    required this.config,
    required this.createEngine,
    required this.localModels,
  }) : _lifecycle = ValueNotifier(const EngineLifecycle.ready());

  @override
  final ProviderConfig config;
  final LiteRtLmEngine Function(String modelPath) createEngine;
  final Future<List<ModelRecord>> Function() localModels;

  final ValueNotifier<EngineLifecycle> _lifecycle;
  LiteRtLmEngine? _engine;
  String? _engineModelPath;
  bool _disposed = false;

  @override
  String get alias => config.alias;

  @override
  ValueListenable<EngineLifecycle> get lifecycle => _lifecycle;

  @override
  bool get isInitialized => _engine != null;

  @override
  Future<void> initialize() async {
    if (_disposed) return;
    _lifecycle.value = const EngineLifecycle.ready();
  }

  static String? _primaryWeightsPath(ProviderModel model) {
    if (model.modelPath != null && model.modelPath!.trim().isNotEmpty) {
      return model.modelPath;
    }
    for (final artifact in model.artifacts) {
      final path = artifact.record.targetPath;
      if (path != null && path.trim().isNotEmpty && artifact.record.kind == 'weights') {
        return path;
      }
    }
    for (final artifact in model.artifacts) {
      final path = artifact.record.targetPath;
      if (path != null && path.trim().isNotEmpty) return path;
    }
    return null;
  }

  Future<void> _ensureEngine(String modelPath) async {
    if (_disposed) return;
    if (_engine != null && _engineModelPath == modelPath) return;
    await _disposeEngine();
    _engineModelPath = modelPath;
    _engine = createEngine(modelPath);
    await _engine!.initialize();
    if (_disposed) {
      await _disposeEngine();
      throw ProviderUnavailableException(
        'The LiteRT-LM provider was disposed while loading.',
        providerId: alias,
      );
    }
    _lifecycle.value = const EngineLifecycle(EngineLifecycleStage.initialized);
  }

  @override
  Future<AiResponse> generate(AiRequest request, ProviderModel model) async {
    _ensureSupported(request, model);
    _ensureNotDisposed();
    final path = _primaryWeightsPath(model);
    if (path == null || path.trim().isEmpty) {
      throw ProviderUnavailableException(
        'No model file is available for ${model.displayName}.',
        providerId: alias,
      );
    }
    await _ensureEngine(path);
    _ensureNotDisposed();
    final engine = _engine;
    if (engine == null) {
      throw ProviderUnavailableException(
        'The LiteRT-LM engine is not loaded.',
        providerId: alias,
      );
    }
    final stopwatch = Stopwatch()..start();
    final forcePromptFallback = _shouldUsePromptToolFallback(request, model);
    try {
      lite.Message response;
      try {
        response = await engine.complete(
          conversation: _conversationFor(
            request,
            usePromptToolFallback: forcePromptFallback,
          ),
          message: _lastTurnMessage(request),
        );
      } on lite.LiteRtLmException {
        if (forcePromptFallback || !_shouldAttachTools(request)) rethrow;
        // Fallback for local checkpoints whose ModelDataProcessor lacks native tool formatting.
        response = await engine.complete(
          conversation: _conversationFor(request, usePromptToolFallback: true),
          message: _lastTurnMessage(request),
        );
      }
      stopwatch.stop();
      final toolCalls = parseToolCalls(response);
      final cleanText = _stripToolSyntax(response.text);
      final channelThinking = _extractChannelThinking(response);
      return AiResponse(
        text: cleanText,
        thinking: channelThinking,
        modelId: model.id,
        latency: stopwatch.elapsed,
        toolCalls: toolCalls,
      );
    } on Object catch (error, stackTrace) {
      stopwatch.stop();
      await _discardAfterGenerationFailure();
      Error.throwWithStackTrace(_mapError(error), stackTrace);
    }
  }

  @override
  Stream<AiResponse> stream(AiRequest request, ProviderModel model) {
    _ensureSupported(request, model);
    _ensureNotDisposed();

    late StreamController<AiResponse> controller;
    StreamSubscription<lite.Message>? subscription;
    var cancelled = false;

    Future<void> stop() async {
      final active = subscription;
      subscription = null;
      try {
        await active?.cancel();
      } on Object {
        // Engine stream may already be closed.
      }
    }

    controller = StreamController<AiResponse>(
      onListen: () async {
        try {
          final path = _primaryWeightsPath(model);
          if (path == null || path.trim().isEmpty) {
            throw ProviderUnavailableException(
              'No model file is available for ${model.displayName}.',
              providerId: alias,
            );
          }
          await _ensureEngine(path);
          if (cancelled) return;
          final engine = _engine;
          if (engine == null) {
            throw ProviderUnavailableException(
              'The LiteRT-LM engine is not loaded.',
              providerId: alias,
            );
          }
          final stopwatch = Stopwatch()..start();
          final buffer = StringBuffer();
          final thinkingBuffer = StringBuffer();
          final collectedCalls = <ToolCall>[];
          final forcePromptFallback = _shouldUsePromptToolFallback(
            request,
            model,
          );
          var retriedFallback = false;

          void listenStream({required bool usePromptFallback}) {
            subscription = engine
                .stream(
                  conversation: _conversationFor(
                    request,
                    usePromptToolFallback: usePromptFallback,
                  ),
                  message: _lastTurnMessage(request),
                )
                .listen(
                  (chunk) {
                    if (cancelled) return;
                    final chunkCalls = parseToolCalls(chunk);
                    if (chunkCalls.isNotEmpty) {
                      collectedCalls.addAll(chunkCalls);
                    }
                    final thoughtDelta = _extractChannelThinking(chunk);
                    if (thoughtDelta.isNotEmpty) {
                      thinkingBuffer.write(thoughtDelta);
                    }
                    final delta = chunk.text;
                    if (delta.isNotEmpty) {
                      buffer.write(delta);
                    }
                    final visible = _stripToolSyntax(buffer.toString());
                    final hasVisible =
                        visible.isNotEmpty &&
                        !_containsPartialToolSyntax(buffer.toString());
                    if (thoughtDelta.isNotEmpty || hasVisible) {
                      controller.add(
                        AiResponse(
                          text: hasVisible ? visible : '',
                          thinking: thinkingBuffer.toString(),
                          modelId: model.id,
                          latency: stopwatch.elapsed,
                        ),
                      );
                    }
                  },
                  onError: (Object error, StackTrace stackTrace) async {
                    if (cancelled) return;
                    if (error is lite.LiteRtLmException &&
                        !usePromptFallback &&
                        !retriedFallback &&
                        _shouldAttachTools(request)) {
                      retriedFallback = true;
                      buffer.clear();
                      thinkingBuffer.clear();
                      collectedCalls.clear();
                      listenStream(usePromptFallback: true);
                      return;
                    }
                    stopwatch.stop();
                    await _discardAfterGenerationFailure();
                    if (controller.isClosed) return;
                    controller.addError(_mapError(error), stackTrace);
                    await controller.close();
                  },
                  onDone: () async {
                    stopwatch.stop();
                    if (controller.isClosed) return;
                    final raw = buffer.toString();
                    final textCalls = _parseFallbackToolCalls(raw);
                    if (textCalls.isNotEmpty && collectedCalls.isEmpty) {
                      collectedCalls.addAll(textCalls);
                    }
                    final cleanText = _stripToolSyntax(raw);
                    if (collectedCalls.isNotEmpty) {
                      controller.add(
                        AiResponse(
                          text: cleanText,
                          thinking: thinkingBuffer.toString(),
                          modelId: model.id,
                          latency: stopwatch.elapsed,
                          toolCalls: List.unmodifiable(collectedCalls),
                        ),
                      );
                    }
                    await controller.close();
                  },
                  cancelOnError: true,
                );
          }

          listenStream(usePromptFallback: forcePromptFallback);
        } on Object catch (error, stackTrace) {
          if (cancelled) return;
          await _discardAfterGenerationFailure();
          if (controller.isClosed) return;
          controller.addError(_mapError(error), stackTrace);
          await controller.close();
        }
      },
      onCancel: () async {
        cancelled = true;
        await stop();
      },
    );
    unawaited(controller.done.whenComplete(stop));

    return controller.stream;
  }

  @override
  Future<List<DiscoveredModel>> discoverModels() async {
    final models = await localModels();
    return [
      for (final model in models)
        DiscoveredModel(
          externalModelId: model.externalModelId,
          displayName: model.displayName,
          capabilities: _capabilitiesFor(model.tasks),
          tasks: model.tasks,
          metadata: model.metadata,
        ),
    ];
  }

  @override
  Future<ProviderTestResult> test() async {
    // The local provider never contacts a remote URL. Verify the LiteRT-LM
    // runtime is available and a configured model can initialize.
    try {
      final models = await localModels();
      if (models.isEmpty) {
        return const ProviderTestResult(
          ok: true,
          message: 'Local LiteRT-LM runtime is available.',
        );
      }
      final path = _primaryWeightsPath(
        ProviderModel(
          id: models.first.id,
          providerId: models.first.providerId,
          externalModelId: models.first.externalModelId,
          displayName: models.first.displayName,
          capabilities: _capabilitiesFor(models.first.tasks),
          tasks: models.first.tasks,
          modelPath: null,
          artifacts: const [],
          metadata: models.first.metadata,
        ),
      );
      if (path == null || path.trim().isEmpty) {
        return const ProviderTestResult(
          ok: false,
          message: 'No LiteRT-LM model artifact is configured.',
        );
      }
      final engine = createEngine(path);
      await engine.initialize();
      await engine.dispose();
      return const ProviderTestResult(
        ok: true,
        message: 'Local LiteRT-LM runtime is available and initialized.',
      );
    } on Object {
      return const ProviderTestResult(
        ok: false,
        message: 'The LiteRT-LM runtime could not be initialized.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _disposeEngine();
    if (_lifecycle.value.stage != EngineLifecycleStage.disposed) {
      _lifecycle.value = const EngineLifecycle(EngineLifecycleStage.disposed);
    }
  }

  Future<void> _disposeEngine() async {
    final engine = _engine;
    _engine = null;
    _engineModelPath = null;
    if (engine != null) {
      try {
        await engine.dispose();
      } on Object {
        // Native teardown failure must not mask original failure.
      }
    }
  }

  Future<void> _discardAfterGenerationFailure() async {
    if (_engine == null) return;
    await _disposeEngine();
    if (!_disposed) {
      _lifecycle.value = const EngineLifecycle(
        EngineLifecycleStage.unavailable,
        message: 'The local engine stopped after a generation failure.',
      );
    }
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

    final missing = request.requiredCapabilities
        .where((capability) => !model.capabilities.contains(capability))
        .toSet();
    if (missing.isNotEmpty) {
      throw UnsupportedCapabilityException(providerId: alias, missing: missing);
    }

    if (request.responseSchema != null) {
      throw UnsupportedCapabilityException(
        providerId: alias,
        missing: const {InferenceCapability.structuredOutput},
      );
    }
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw ProviderUnavailableException(
        'The LiteRT-LM provider has been disposed.',
        providerId: alias,
      );
    }
  }

  @override
  Map<String, dynamic> formatTools(
    List<ToolDefinition> tools, {
    ToolChoiceMode choice = ToolChoiceMode.auto,
  }) {
    if (tools.isEmpty || choice == ToolChoiceMode.none) return const {};
    return {
      'tools': [
        for (final tool in tools) _LiteRtLmToolAdapter(tool).getToolDescription(),
      ],
    };
  }

  @override
  List<ToolCall> parseToolCalls(dynamic rawResponseOrStreamChunk) {
    if (rawResponseOrStreamChunk is lite.Message) {
      if (rawResponseOrStreamChunk.toolCalls.isNotEmpty) {
        return [
          for (final call in rawResponseOrStreamChunk.toolCalls)
            ToolCall(
              name: call.name,
              arguments: {
                for (final entry in call.arguments.entries)
                  entry.key: entry.value,
              },
            ),
        ];
      }
      return _parseFallbackToolCalls(rawResponseOrStreamChunk.text);
    }
    if (rawResponseOrStreamChunk is String) {
      return _parseFallbackToolCalls(rawResponseOrStreamChunk);
    }
    return const [];
  }

  @override
  Object formatToolResultMessage(List<ToolResult> results) {
    return lite.Message.tool(
      lite.Contents([
        for (final result in results)
          lite.Content.toolResponse(
            name: result.toolName,
            response: result.isError ? {'error': result.result} : result.result,
          ),
      ]),
    );
  }

  bool _shouldAttachTools(AiRequest request) {
    if (request.tools.isEmpty) return false;
    if (request.toolChoice == ToolChoiceMode.none) return false;
    final task = request.requestedTask;
    return task == null || task == AiTaskId.textGeneration;
  }

  bool _shouldUsePromptToolFallback(AiRequest request, ProviderModel model) {
    if (!_shouldAttachTools(request)) return false;
    return model.metadata['prompt_tool_fallback'] == true ||
        request.metadata['prompt_tool_fallback'] == 'true';
  }

  lite.ConversationConfig _conversationFor(
    AiRequest request, {
    bool usePromptToolFallback = false,
  }) {
    final systemParts = [
      for (final message in request.messages)
        if (message.role == AiRole.system) message.text.trim(),
    ].where((text) => text.isNotEmpty).toList();

    final attachTools = _shouldAttachTools(request);
    if (attachTools && usePromptToolFallback) {
      systemParts.add(_formatToolsPromptInstruction(request.tools));
    }
    final systemText = systemParts.join('\n\n');

    final turns = request.messages
        .where((message) => message.role != AiRole.system)
        .toList(growable: false);

    return lite.ConversationConfig(
      systemMessage: systemText.isEmpty
          ? null
          : lite.Message.system(systemText),
      initialMessages: [
        for (final message in turns.take(turns.length - 1))
          _messageFor(message),
      ],
      tools: attachTools && !usePromptToolFallback
          ? [for (final tool in request.tools) _LiteRtLmToolAdapter(tool)]
          : const [],
      automaticToolCalling: false,
      sessionConfig: lite.SessionConfig(
        maxOutputTokens: request.options.maxOutputTokens,
        samplerConfig: lite.SamplerConfig(
          topK: request.options.topK,
          topP: request.options.topP,
          temperature: request.options.temperature,
          seed: request.options.seed,
        ),
      ),
    );
  }

  lite.Message _lastTurnMessage(AiRequest request) {
    final last = request.messages.last;
    if (last.role == AiRole.tool) {
      final matched = _matchToolResultsToCalls(request.messages, last.toolResults);
      return formatToolResultMessage(matched) as lite.Message;
    }
    if (request.inputs.isEmpty) return _messageFor(last);
    final parts = <lite.Content>[
      lite.Content.text(last.text),
      for (final input in request.inputs)
        if (input is AiImageInput)
          lite.Content.imageBytes(input.bytes)
        else if (input is AiAudioInput)
          lite.Content.audioBytes(input.bytes),
    ];
    return lite.Message.userContents(lite.Contents(parts));
  }

  // Matches tool results by toolName in call order when toolCallId is omitted.
  List<ToolResult> _matchToolResultsToCalls(
    List<AiMessage> messages,
    List<ToolResult> results,
  ) {
    List<ToolCall> priorCalls = const [];
    for (var i = messages.length - 2; i >= 0; i--) {
      if (messages[i].role == AiRole.assistant &&
          messages[i].toolCalls.isNotEmpty) {
        priorCalls = messages[i].toolCalls;
        break;
      }
    }
    if (priorCalls.isEmpty) return results;
    final used = List<bool>.filled(results.length, false);
    final ordered = <ToolResult>[];
    for (final call in priorCalls) {
      for (var i = 0; i < results.length; i++) {
        if (used[i]) continue;
        final result = results[i];
        final idMatch =
            result.toolCallId != null &&
            call.id != null &&
            result.toolCallId == call.id;
        final nameMatch =
            result.toolCallId == null && result.toolName == call.name;
        if (idMatch || nameMatch) {
          used[i] = true;
          ordered.add(result);
          break;
        }
      }
    }
    for (var i = 0; i < results.length; i++) {
      if (!used[i]) ordered.add(results[i]);
    }
    return ordered;
  }

  lite.Message _messageFor(AiMessage message) => switch (message.role) {
        AiRole.system => lite.Message.system(message.text),
        AiRole.user => lite.Message.user(message.text),
        AiRole.assistant => lite.Message.model(
          contents: message.text.isEmpty
              ? lite.Contents.empty
              : lite.Contents.text(message.text),
          toolCalls: [
            for (final call in message.toolCalls)
              lite.ToolCall(name: call.name, arguments: call.arguments),
          ],
        ),
        AiRole.tool =>
          formatToolResultMessage(message.toolResults) as lite.Message,
      };

  IntelligenceException _mapError(Object error) {
    if (error is IntelligenceException) return error;
    if (error is lite.LiteRtLmException) {
      return InferenceFailedException(
        'LiteRT-LM could not complete the request.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is UnsupportedError) {
      return ProviderUnavailableException(
        'This platform cannot run LiteRT-LM.',
        providerId: alias,
        cause: error,
      );
    }
    return InferenceFailedException(
      'LiteRT-LM failed unexpectedly.',
      providerId: alias,
      cause: error,
    );
  }
}

Set<InferenceCapability> _capabilitiesFor(List<TaskDeclaration> tasks) {
  final result = <InferenceCapability>{};
  for (final declaration in tasks) {
    result.addAll(capabilitiesForTask(declaration.task));
  }
  return result;
}

class _LiteRtLmToolAdapter implements lite.Tool {
  const _LiteRtLmToolAdapter(this.definition);

  final ToolDefinition definition;

  @override
  Map<String, Object?> getToolDescription() {
    return {
      'type': 'function',
      'function': {
        'name': definition.name,
        'description': definition.description,
        'parameters': definition.parameters,
      },
    };
  }

  @override
  FutureOr<Object?> execute(Map<String, Object?> arguments) {
    // automaticToolCalling is disabled; tool execution is handled by the pipeline.
    return null;
  }
}

final _toolCallBlockPattern = RegExp(
  r'<\|tool_call\|>(.*?)<\|/tool_call\|>',
  dotAll: true,
);

final _callSyntaxPattern = RegExp(
  r'call:([a-zA-Z0-9_.\-]+)\s*(\{.*?\})',
  dotAll: true,
);

String _formatToolsPromptInstruction(List<ToolDefinition> tools) {
  final schemas = [
    for (final tool in tools)
      {
        'name': tool.name,
        'description': tool.description,
        'parameters': tool.parameters,
      },
  ];
  return 'Available tools (invoke using <|tool_call|>{"name": "...", "arguments": {...}}<|/tool_call|> or call:name{...}):\n${jsonEncode(schemas)}';
}

bool _containsPartialToolSyntax(String text) {
  final openTag = text.lastIndexOf('<|tool_call|>');
  if (openTag != -1 && text.indexOf('<|/tool_call|>', openTag) == -1) {
    return true;
  }
  return false;
}

String _extractChannelThinking(lite.Message message) {
  final channels = message.channels;
  if (channels.isEmpty) return '';
  return channels['thought'] ??
      channels['thinking'] ??
      channels['reasoning'] ??
      '';
}

String _stripToolSyntax(String text) {
  return text
      .replaceAll(_toolCallBlockPattern, '')
      .replaceAll(_callSyntaxPattern, '')
      .trim();
}

List<ToolCall> _parseFallbackToolCalls(String text) {
  if (text.trim().isEmpty) return const [];
  final calls = <ToolCall>[];
  for (final match in _toolCallBlockPattern.allMatches(text)) {
    final inner = match.group(1)?.trim() ?? '';
    if (inner.isEmpty) continue;
    final callMatch = _callSyntaxPattern.firstMatch(inner);
    if (callMatch != null) {
      final parsed = _parseCallMatch(callMatch);
      if (parsed != null) calls.add(parsed);
      continue;
    }
    try {
      final decoded = jsonDecode(inner);
      if (decoded is Map) {
        final name = decoded['name'];
        if (name is String && name.isNotEmpty) {
          final args = decoded['arguments'];
          calls.add(
            ToolCall(
              name: name,
              arguments: args is Map
                  ? {for (final e in args.entries) '${e.key}': e.value}
                  : const <String, dynamic>{},
            ),
          );
        }
      }
    } on Object {
      // Ignore malformed fallback block.
    }
  }
  if (calls.isNotEmpty) return calls;
  for (final match in _callSyntaxPattern.allMatches(text)) {
    final parsed = _parseCallMatch(match);
    if (parsed != null) calls.add(parsed);
  }
  return calls;
}

ToolCall? _parseCallMatch(RegExpMatch match) {
  final name = match.group(1);
  final rawArgs = match.group(2);
  if (name == null || name.isEmpty) return null;
  var args = const <String, dynamic>{};
  if (rawArgs != null && rawArgs.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(rawArgs);
      if (decoded is Map) {
        args = {for (final entry in decoded.entries) '${entry.key}': entry.value};
      }
    } on Object {
      // Fallback to empty arguments on malformed JSON.
    }
  }
  return ToolCall(name: name, arguments: args);
}
