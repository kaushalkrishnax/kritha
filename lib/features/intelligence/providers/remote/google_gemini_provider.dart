import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:googleai_dart/googleai_dart.dart' as gai;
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

// Adapter for Google Gemini using the typed googleai_dart SDK.
class GoogleGeminiProvider
    with ToolCallingAdapter
    implements InferenceProvider, MediaCapableProvider {
  static const providerAlias = 'google-gemini';
  static const _defaultBaseUrl = 'https://generativelanguage.googleapis.com';

  GoogleGeminiProvider({
    required this.config,
    required this.clientFactory,
    this.requestTimeout = const Duration(seconds: 60),
    this.imageRequestTimeout = const Duration(minutes: 3),
  });

  @override
  final ProviderConfig config;
  final http.Client Function() clientFactory;
  final Duration requestTimeout;
  final Duration imageRequestTimeout;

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

  String _origin() {
    var base = stripTrailingSlashes(config.baseUrl ?? _defaultBaseUrl);
    if (base.endsWith('/v1beta')) {
      base = base.substring(0, base.length - '/v1beta'.length);
    } else if (base.endsWith('/v1')) {
      base = base.substring(0, base.length - '/v1'.length);
    }
    return base.isEmpty ? _defaultBaseUrl : base;
  }

  gai.GoogleAIClient _createClient(String key, {Duration? timeout}) {
    final origin = _origin();
    final isDefault = origin == _defaultBaseUrl;
    final gaiConfig = isDefault
        ? gai.GoogleAIConfig.googleAI(
            authProvider: gai.ApiKeyProvider(key),
            timeout: timeout ?? requestTimeout,
          )
        : gai.GoogleAIConfig(
            baseUrl: origin,
            apiVersion: gai.ApiVersion.v1beta,
            authProvider: gai.ApiKeyProvider(key),
            timeout: timeout ?? requestTimeout,
          );
    return gai.GoogleAIClient(
      config: gaiConfig,
      httpClient: clientFactory(),
    );
  }

  @override
  Future<void> initialize() async {
    _ensureNotDisposed();
    if (_lifecycle.value.isReady) return;
    final uri = Uri.tryParse(_origin());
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
    final key = _requireApiKey();
    final client = _createClient(key);
    final stopwatch = Stopwatch()..start();
    try {
      final response = await client.models.generateContent(
        model: model.externalModelId,
        request: _buildGenerateRequest(request),
      );
      stopwatch.stop();
      final calls = _callsFromResponse(response);
      final trailingSigs = _trailingSignaturesFromResponse(response);
      final thoughtText = _thoughtTextFromResponse(response);
      return AiResponse(
        text: _nonThoughtTextFromResponse(response),
        thinking: thoughtText,
        modelId: model.id,
        latency: stopwatch.elapsed,
        toolCalls: calls,
        metadata: _usageMetadataFromResponse(response),
        providerMetadata: trailingSigs.isEmpty
            ? const {}
            : {'gemini_trailing_signatures': trailingSigs},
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
    final key = _requireApiKey();
    final client = _createClient(key);
    final stopwatch = Stopwatch()..start();
    final buffer = StringBuffer();
    final thoughtBuffer = StringBuffer();
    final collectedCalls = <ToolCall>[];
    final trailingSignatures = <Map<String, String>>[];
    var usageMeta = const <String, String>{};
    try {
      await for (final event in client.models.streamGenerateContent(
        model: model.externalModelId,
        request: _buildGenerateRequest(request),
      )) {
        final chunkUsage = _usageMetadataFromResponse(event);
        if (chunkUsage.isNotEmpty) {
          usageMeta = chunkUsage;
        }
        final chunkCalls = _callsFromResponse(event);
        if (chunkCalls.isNotEmpty) {
          collectedCalls.addAll(chunkCalls);
        }
        trailingSignatures.addAll(_trailingSignaturesFromResponse(event));
        final chunkThought = _thoughtTextFromResponse(event);
        final chunkText = _nonThoughtTextFromResponse(event);
        if (chunkThought.isEmpty && chunkText.isEmpty && chunkUsage.isEmpty) {
          continue;
        }
        if (chunkThought.isNotEmpty) thoughtBuffer.write(chunkThought);
        if (chunkText.isNotEmpty) buffer.write(chunkText);
        yield AiResponse(
          text: buffer.toString(),
          thinking: thoughtBuffer.toString(),
          modelId: model.id,
          latency: stopwatch.elapsed,
          metadata: usageMeta,
        );
      }
      if (collectedCalls.isNotEmpty ||
          trailingSignatures.isNotEmpty ||
          usageMeta.isNotEmpty) {
        yield AiResponse(
          text: buffer.toString(),
          thinking: thoughtBuffer.toString(),
          modelId: model.id,
          latency: stopwatch.elapsed,
          toolCalls: collectedCalls,
          metadata: usageMeta,
          providerMetadata: trailingSignatures.isEmpty
              ? const {}
              : {'gemini_trailing_signatures': trailingSignatures},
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
    final key = config.apiKey?.trim() ?? '';
    final client = _createClient(key);
    final discovered = <DiscoveredModel>[];
    String? pageToken;
    try {
      for (var page = 0; page < 10; page++) {
        final listed = await client.models.list(pageToken: pageToken);
        for (final row in listed.models) {
          discovered.addAll(_normalizeSdkModel(row));
        }
        final next = listed.nextPageToken;
        if (next == null || next.isEmpty) break;
        pageToken = next;
      }
      return discovered;
    } finally {
      client.close();
    }
  }

  @override
  Future<ProviderTestResult> test() async {
    try {
      await initialize();
      final key = config.apiKey?.trim() ?? '';
      final client = _createClient(key);
      try {
        await client.models.list(pageSize: 1);
        return const ProviderTestResult(
          ok: true,
          message: 'Google Gemini endpoint is reachable.',
        );
      } finally {
        client.close();
      }
    } on Object catch (error) {
      return ProviderTestResult(
        ok: false,
        message: error is gai.ApiException
            ? 'The endpoint returned HTTP ${error.statusCode}.'
            : 'The Google Gemini endpoint could not be reached.',
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.value = const EngineLifecycle(EngineLifecycleStage.disposed);
  }

  Iterable<DiscoveredModel> _normalizeSdkModel(gai.Model row) {
    var id = row.name;
    if (id.trim().isEmpty) return const [];
    if (id.startsWith('models/')) id = id.substring('models/'.length);
    final lower = id.toLowerCase();
    final capabilities = <InferenceCapability>{};
    final tasks = <TaskDeclaration>{};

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

    final methodSet = (row.supportedGenerationMethods ?? const []).toSet();

    if (methodSet.contains('generateContent')) {
      if (lower.contains('-tts')) {
        addTask('text-to-speech');
      } else {
        addTask('text-generation');
        final isMultimodalGemini =
            (lower.startsWith('gemini-') &&
                !lower.startsWith('gemini-pro') &&
                !lower.startsWith('gemini-1.0-pro') &&
                !lower.contains('embedding')) ||
            lower.startsWith('gemma-3');
        if (isMultimodalGemini) {
          addTask('image-text-to-text');
          if (lower.startsWith('gemini-')) {
            addTask('audio-classification');
            addTask('video-text-to-text');
          }
        } else if (lower.contains('vision')) {
          addTask('image-text-to-text');
        }
        if (lower.contains('image-generation') ||
            lower.contains('nano-banana') ||
            (lower.contains('-image') && !lower.contains('image-to'))) {
          addTask('text-to-image');
        }
      }
    }
    if (methodSet.contains('embedContent') ||
        methodSet.contains('embedText') ||
        lower.contains('embedding')) {
      addTask('feature-extraction');
    }
    if (methodSet.contains('predict') || lower.contains('imagen')) {
      addTask('text-to-image');
    }
    if (lower.contains('veo')) {
      addTask('text-to-video');
    }
    if (tasks.isEmpty && methodSet.isEmpty) {
      addTask('text-generation');
    }
    return [
      DiscoveredModel(
        externalModelId: id,
        displayName: row.displayName ?? id,
        capabilities: capabilities,
        tasks: List.unmodifiable(tasks),
        metadata: const {'_discovery_catalogue': 'models'},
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
      'toolConfig': _typedToolConfig(choice).toJson(),
    };
  }

  List<gai.Tool> _typedTools(List<ToolDefinition> tools) {
    if (tools.isEmpty) return const [];
    return [
      gai.Tool(
        functionDeclarations: [
          for (final tool in tools) _typedFunctionDeclaration(tool),
        ],
      ),
    ];
  }

  gai.FunctionDeclaration _typedFunctionDeclaration(ToolDefinition tool) {
    final params = _sanitizeGeminiSchema(tool.parameters, isRoot: true);
    final props = params['properties'];
    final hasParams =
        params.isNotEmpty &&
        !(params['type'] == 'object' && (props is! Map || props.isEmpty));
    return gai.FunctionDeclaration(
      name: tool.name,
      description: tool.description,
      parameters: hasParams ? gai.Schema.fromJson(params) : null,
    );
  }

  gai.ToolConfig _typedToolConfig(ToolChoiceMode choice) {
    final mode = switch (choice) {
      ToolChoiceMode.auto => gai.FunctionCallingMode.auto,
      ToolChoiceMode.none => gai.FunctionCallingMode.none,
      ToolChoiceMode.required => gai.FunctionCallingMode.any,
    };
    return gai.ToolConfig(
      functionCallingConfig: gai.FunctionCallingConfig(mode: mode),
    );
  }

  // Gemini Schema.enum only accepts TYPE_STRING values, requires non-empty
  // items on arrays and non-empty properties on objects, and rejects
  // keywords such as $schema, additionalProperties, default, anyOf, oneOf.
  Map<String, dynamic> _sanitizeGeminiSchema(
    Map<String, dynamic> schema, {
    bool isRoot = false,
  }) {
    const unsupportedKeys = {
      '\$schema',
      'additionalProperties',
      'default',
      'anyOf',
      'oneOf',
      'allOf',
    };
    final sanitized = <String, dynamic>{};

    for (final entry in schema.entries) {
      if (unsupportedKeys.contains(entry.key)) continue;
      if (entry.key == 'properties' && entry.value is Map) {
        final rawProps = entry.value as Map;
        sanitized['properties'] = {
          for (final prop in rawProps.entries)
            '${prop.key}': prop.value is Map
                ? _sanitizeGeminiSchema({
                    for (final item in (prop.value as Map).entries)
                      '${item.key}': item.value,
                  })
                : prop.value,
        };
      } else if (entry.key == 'items' && entry.value is Map) {
        final rawItems = entry.value as Map;
        sanitized['items'] = _sanitizeGeminiSchema({
          for (final item in rawItems.entries) '${item.key}': item.value,
        });
      } else {
        sanitized[entry.key] = entry.value;
      }
    }

    if (sanitized['type'] == 'array') {
      final items = sanitized['items'];
      if (items is! Map || items.isEmpty) {
        sanitized['items'] = <String, dynamic>{'type': 'string'};
      }
    }

    if (!isRoot && sanitized['type'] == 'object') {
      final props = sanitized['properties'];
      if (props is! Map || props.isEmpty) {
        sanitized['type'] = 'string';
        sanitized.remove('properties');
        sanitized.remove('required');
        final desc = sanitized['description'];
        if (desc is String && desc.isNotEmpty) {
          if (!desc.contains('JSON')) {
            sanitized['description'] = '$desc (JSON string)';
          }
        } else {
          sanitized['description'] = 'JSON string';
        }
      }
    }

    final rawEnum = sanitized['enum'];
    if (rawEnum is List) {
      final hasNonString = rawEnum.any((value) => value is! String);
      if (hasNonString) {
        sanitized['type'] = 'string';
        sanitized['enum'] = [for (final value in rawEnum) '$value'];
      }
    }

    return sanitized;
  }

  @override
  List<ToolCall> parseToolCalls(dynamic rawResponseOrStreamChunk) {
    if (rawResponseOrStreamChunk is! Map) return const [];
    final response = gai.GenerateContentResponse.fromJson({
      for (final entry in rawResponseOrStreamChunk.entries)
        '${entry.key}': entry.value,
    });
    return _callsFromResponse(response);
  }

  List<ToolCall> _callsFromResponse(gai.GenerateContentResponse response) {
    final candidates = response.candidates;
    if (candidates == null || candidates.isEmpty) return const [];
    final parts = candidates.first.content?.parts;
    if (parts == null || parts.isEmpty) return const [];
    final calls = <ToolCall>[];
    for (final part in parts) {
      if (part is! gai.FunctionCallPart) continue;
      final name = part.functionCall.name;
      if (name.isEmpty) continue;
      final sigBytes = part.thoughtSignature;
      final sigB64 = sigBytes != null && sigBytes.isNotEmpty
          ? base64Encode(sigBytes)
          : null;
      calls.add(
        ToolCall(
          name: name,
          arguments: part.functionCall.args ?? const <String, dynamic>{},
          thoughtSignature: sigB64,
        ),
      );
    }
    return calls;
  }

  List<Map<String, String>> _trailingSignaturesFromResponse(
    gai.GenerateContentResponse response,
  ) {
    final candidates = response.candidates;
    if (candidates == null || candidates.isEmpty) return const [];
    final parts = candidates.first.content?.parts;
    if (parts == null || parts.isEmpty) return const [];
    final sigs = <Map<String, String>>[];
    for (final part in parts) {
      if (part is gai.FunctionCallPart) continue;
      final sigBytes = part.thoughtSignature;
      if (sigBytes != null && sigBytes.isNotEmpty) {
        sigs.add({'key': 'thoughtSignature', 'value': base64Encode(sigBytes)});
      }
    }
    return sigs;
  }

  @override
  Object formatToolResultMessage(List<ToolResult> results) {
    return _typedToolResultContent(results).toJson();
  }

  gai.Content _typedToolResultContent(List<ToolResult> results) {
    return gai.Content(
      role: 'user',
      parts: [
        for (final result in results)
          gai.FunctionResponsePart(
            gai.FunctionResponse(
              name: result.toolName,
              response: {'result': result.result},
            ),
          ),
      ],
    );
  }

  gai.GenerateContentRequest _buildGenerateRequest(AiRequest request) {
    final systemParts = [
      for (final message in request.messages)
        if (message.role == AiRole.system) message.text.trim(),
    ].where((text) => text.isNotEmpty);

    final nonSystem = [
      for (final message in request.messages)
        if (message.role != AiRole.system) message,
    ];
    final contents = <gai.Content>[];
    for (var i = 0; i < nonSystem.length; i++) {
      final message = nonSystem[i];
      if (message.role == AiRole.tool) {
        contents.add(_typedToolResultContent(message.toolResults));
        continue;
      }
      if (message.role == AiRole.assistant && message.toolCalls.isNotEmpty) {
        contents.add(
          gai.Content(
            role: 'model',
            parts: [
              if (message.text.isNotEmpty) gai.TextPart(message.text),
              for (final call in message.toolCalls)
                gai.FunctionCallPart(
                  gai.FunctionCall(name: call.name, args: call.arguments),
                  thoughtSignature: _decodeSignature(call.thoughtSignature),
                ),
            ],
          ),
        );
        continue;
      }
      final parts = <gai.Part>[gai.TextPart(message.text)];
      if (i == nonSystem.length - 1 && request.inputs.isNotEmpty) {
        for (final input in request.inputs) {
          switch (input) {
            case AiImageInput(:final bytes, :final mimeType):
              parts.add(
                gai.InlineDataPart(
                  gai.Blob(mimeType: mimeType, data: base64Encode(bytes)),
                ),
              );
            case AiAudioInput(:final bytes, :final mimeType):
              parts.add(
                gai.InlineDataPart(
                  gai.Blob(mimeType: mimeType, data: base64Encode(bytes)),
                ),
              );
            case AiVideoInput(:final bytes, :final mimeType)
                when bytes != null && mimeType != null:
              parts.add(
                gai.InlineDataPart(
                  gai.Blob(mimeType: mimeType, data: base64Encode(bytes)),
                ),
              );
            case AiFileInput(:final bytes, :final mimeType):
              parts.add(
                gai.InlineDataPart(
                  gai.Blob(mimeType: mimeType, data: base64Encode(bytes)),
                ),
              );
            default:
              break;
          }
        }
      }
      contents.add(
        gai.Content(
          role: message.role == AiRole.assistant ? 'model' : 'user',
          parts: parts,
        ),
      );
    }

    final includeTools =
        request.tools.isNotEmpty &&
        (request.requestedTask == null ||
            request.requestedTask == AiTaskId.textGeneration);

    return gai.GenerateContentRequest(
      contents: contents,
      systemInstruction: systemParts.isEmpty
          ? null
          : gai.Content(parts: [gai.TextPart(systemParts.join('\n\n'))]),
      generationConfig: gai.GenerationConfig(
        temperature: request.options.temperature,
        topP: request.options.topP,
        seed: request.options.seed > 0 ? request.options.seed : null,
        maxOutputTokens: request.options.maxOutputTokens,
      ),
      tools: includeTools ? _typedTools(request.tools) : null,
      toolConfig: includeTools ? _typedToolConfig(request.toolChoice) : null,
    );
  }

  List<int>? _decodeSignature(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return utf8.encode(raw);
    }
  }

  String _nonThoughtTextFromResponse(gai.GenerateContentResponse response) {
    final candidates = response.candidates;
    if (candidates == null || candidates.isEmpty) return '';
    final parts = candidates.first.content?.parts;
    if (parts == null || parts.isEmpty) return '';
    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is gai.TextPart && part.thought != true && part.text.isNotEmpty) {
        buffer.write(part.text);
      }
    }
    return buffer.toString();
  }

  String _thoughtTextFromResponse(gai.GenerateContentResponse response) {
    final candidates = response.candidates;
    if (candidates == null || candidates.isEmpty) return '';
    final parts = candidates.first.content?.parts;
    if (parts == null || parts.isEmpty) return '';
    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is gai.TextPart && part.thought == true && part.text.isNotEmpty) {
        buffer.write(part.text);
      }
    }
    return buffer.toString();
  }

  Map<String, String> _usageMetadataFromResponse(
    gai.GenerateContentResponse response,
  ) {
    final usage = response.usageMetadata;
    if (usage == null) return const {};
    return {
      if (usage.promptTokenCount != null)
        'promptTokens': '${usage.promptTokenCount}',
      if (usage.candidatesTokenCount != null)
        'completionTokens': '${usage.candidatesTokenCount}',
      if (usage.totalTokenCount != null)
        'totalTokens': '${usage.totalTokenCount}',
    };
  }

  @override
  Future<GeneratedImage> generateImage(
    String prompt,
    ProviderModel model,
  ) async {
    _ensureNotDisposed();
    await initialize();
    final key = _requireApiKey();
    final client = _createClient(key, timeout: imageRequestTimeout);
    try {
      final isImagen = model.externalModelId.toLowerCase().contains('imagen');
      if (isImagen) {
        final rawClient = clientFactory();
        try {
          final decoded = await postJson(
            rawClient,
            _actionUri(model.externalModelId, 'predict', key: key),
            headers: {'content-type': 'application/json'},
            body: {
              'instances': [
                {'prompt': prompt},
              ],
              'parameters': {'sampleCount': 1},
            },
            timeout: imageRequestTimeout,
          );
          final predictions = decoded['predictions'];
          if (predictions is List && predictions.isNotEmpty) {
            final first = predictions.first;
            if (first is Map) {
              final b64 = first['bytesBase64Encoded'];
              final mime = _string(first['mimeType']) ?? 'image/png';
              if (b64 is String && b64.isNotEmpty) {
                return GeneratedImage(bytes: base64Decode(b64), mimeType: mime);
              }
            }
          }
        } finally {
          rawClient.close();
        }
      } else {
        final response = await client.models.generateContent(
          model: model.externalModelId,
          request: gai.GenerateContentRequest(
            contents: [gai.Content.text(prompt)],
            generationConfig: const gai.GenerationConfig(
              responseModalities: [
                gai.ResponseModality.text,
                gai.ResponseModality.image,
              ],
            ),
          ),
        );
        final inline = _firstInlineDataFromResponse(response);
        if (inline != null) {
          return GeneratedImage(
            bytes: base64Decode(inline.$1),
            mimeType: inline.$2,
          );
        }
      }
      throw InferenceFailedException(
        'The provider did not return an image.',
        providerId: alias,
      );
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(_mapError(error), stackTrace);
    } finally {
      client.close();
    }
  }

  @override
  Future<String> transcribeAudio(
    Uint8List bytes,
    String mimeType,
    ProviderModel model,
  ) async {
    _ensureNotDisposed();
    await initialize();
    final key = _requireApiKey();
    final client = _createClient(key);
    try {
      final response = await client.models.generateContent(
        model: model.externalModelId,
        request: gai.GenerateContentRequest(
          contents: [
            gai.Content(
              role: 'user',
              parts: [
                const gai.TextPart(
                  'Transcribe the spoken audio verbatim. Return only the transcription text.',
                ),
                gai.InlineDataPart(
                  gai.Blob(mimeType: mimeType, data: base64Encode(bytes)),
                ),
              ],
            ),
          ],
        ),
      );
      return _nonThoughtTextFromResponse(response).trim();
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(_mapError(error), stackTrace);
    } finally {
      client.close();
    }
  }

  @override
  Future<SynthesizedSpeech> synthesizeSpeech(
    String text,
    ProviderModel model,
  ) async {
    _ensureNotDisposed();
    await initialize();
    final key = _requireApiKey();
    final client = _createClient(key);
    try {
      final response = await client.models.generateContent(
        model: model.externalModelId,
        request: gai.GenerateContentRequest(
          contents: [gai.Content.text(text)],
          generationConfig: const gai.GenerationConfig(
            responseModalities: [gai.ResponseModality.audio],
            speechConfig: gai.SpeechConfig(
              voiceConfig: gai.VoiceConfig(
                prebuiltVoiceConfig: gai.PrebuiltVoiceConfig(voiceName: 'Kore'),
              ),
            ),
          ),
        ),
      );
      final inline = _firstInlineDataFromResponse(response);
      if (inline == null) {
        throw InferenceFailedException(
          'The provider did not return synthesized audio.',
          providerId: alias,
        );
      }
      final rawBytes = base64Decode(inline.$1);
      final mime = inline.$2.toLowerCase();
      if (mime.contains('l16') || mime.contains('pcm')) {
        return SynthesizedSpeech(
          bytes: _wrapPcmAsWav(rawBytes, sampleRate: 24000),
          mimeType: 'audio/wav',
        );
      }
      return SynthesizedSpeech(bytes: rawBytes, mimeType: inline.$2);
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(_mapError(error), stackTrace);
    } finally {
      client.close();
    }
  }

  String _requireApiKey() {
    final key = config.apiKey?.trim();
    if (key == null || key.isEmpty) {
      throw ProviderUnavailableException(
        'No API key configured for Google Gemini.',
        providerId: alias,
      );
    }
    return key;
  }

  Uri _actionUri(String model, String action, {required String key}) {
    final baseUri = Uri.parse(_origin());
    final basePath = baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    final hasVersion = basePath.endsWith('/v1beta') || basePath.endsWith('/v1');
    final suffix = '/models/$model:$action';
    final path = hasVersion ? '$basePath$suffix' : '$basePath/v1beta$suffix';
    return baseUri.replace(
      path: path,
      queryParameters: {...baseUri.queryParameters, 'key': key},
    );
  }

  (String, String)? _firstInlineDataFromResponse(
    gai.GenerateContentResponse response,
  ) {
    final candidates = response.candidates;
    if (candidates == null) return null;
    for (final candidate in candidates) {
      final parts = candidate.content?.parts;
      if (parts == null) continue;
      for (final part in parts) {
        if (part.thought == true) continue;
        if (part is gai.InlineDataPart && part.inlineData.data.isNotEmpty) {
          return (part.inlineData.data, part.inlineData.mimeType);
        }
      }
    }
    return null;
  }

  Uint8List _wrapPcmAsWav(Uint8List pcm, {required int sampleRate}) {
    final dataLength = pcm.length;
    final byteRate = sampleRate * 2;
    final header = ByteData(44)
      ..setUint8(0, 0x52)
      ..setUint8(1, 0x49)
      ..setUint8(2, 0x46)
      ..setUint8(3, 0x46)
      ..setUint32(4, 36 + dataLength, Endian.little)
      ..setUint8(8, 0x57)
      ..setUint8(9, 0x41)
      ..setUint8(10, 0x56)
      ..setUint8(11, 0x45)
      ..setUint8(12, 0x66)
      ..setUint8(13, 0x6D)
      ..setUint8(14, 0x74)
      ..setUint8(15, 0x20)
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, byteRate, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint8(36, 0x64)
      ..setUint8(37, 0x61)
      ..setUint8(38, 0x74)
      ..setUint8(39, 0x61)
      ..setUint32(40, dataLength, Endian.little);
    final result = Uint8List(44 + dataLength)
      ..setRange(0, 44, header.buffer.asUint8List())
      ..setRange(44, 44 + dataLength, pcm);
    return result;
  }

  String? _string(Object? value) => value is String ? value : null;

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
    if (error is gai.AuthenticationException) {
      return ProviderUnavailableException(
        'Google Gemini rejected the configured API key.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is gai.RateLimitException) {
      return InferenceFailedException(
        'Google Gemini rate limit exceeded. Please retry shortly.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is gai.TimeoutException || error is TimeoutException) {
      return InferenceFailedException(
        'Google Gemini request timed out.',
        providerId: alias,
        cause: error,
      );
    }
    if (error is gai.ApiException) {
      return InferenceFailedException(
        error.message,
        providerId: alias,
        cause: error,
      );
    }
    return InferenceFailedException(
      'Google Gemini inference failed.',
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
