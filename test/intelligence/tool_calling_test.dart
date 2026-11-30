import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kritha/data/app_database.dart';
import 'package:kritha/features/intelligence/inference_provider.dart';
import 'package:kritha/features/intelligence/models/ai_request.dart';
import 'package:kritha/features/intelligence/models/ai_response.dart';
import 'package:kritha/features/intelligence/models/model_capabilities.dart';
import 'package:kritha/features/intelligence/models/task_registry.dart';
import 'package:kritha/features/intelligence/models/tool_models.dart';
import 'package:kritha/features/intelligence/providers/local/litertlm_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/anthropic_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/google_gemini_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/mistral_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/oai_spec_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/openrouter_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/xai_provider.dart';
import 'package:kritha/features/intelligence/request_validation.dart';
import 'package:kritha/features/intelligence/tools/catalog/builtin_tools.dart';
import 'package:kritha/features/intelligence/tools/tool_embedding_service.dart';
import 'package:kritha/features/intelligence/tools/tool_execution_pipeline.dart';
import 'package:kritha/features/intelligence/tools/tool_registry.dart';
import 'package:kritha/features/intelligence/tools/tool_seed_catalog.dart';
import 'package:kritha/features/intelligence/tools/tool_vector_store.dart';
import 'package:litertlm/litertlm.dart' as lite;

const _weatherTool = ToolDefinition(
  name: 'get_weather',
  description: 'Fetches current weather for a city.',
  parameters: {
    'type': 'object',
    'properties': {
      'city': {'type': 'string'},
    },
    'required': ['city'],
  },
);

ProviderModel _textModel(String providerId, String externalId) => ProviderModel(
  id: 'm-$externalId',
  providerId: providerId,
  externalModelId: externalId,
  displayName: externalId,
  capabilities: const {InferenceCapability.textGeneration},
  tasks: const [],
  modelPath: providerId == '11111111-1111-1111-1111-111111111101'
      ? '/tmp/model.litertlm'
      : null,
  artifacts: const [],
  metadata: const {},
);

class _FakeToolLiteRtLmEngine implements LiteRtLmEngine {
  _FakeToolLiteRtLmEngine({required this.onComplete});

  final Future<lite.Message> Function(
    lite.ConversationConfig conversation,
    lite.Message message,
  )
  onComplete;

  final List<lite.ConversationConfig> conversations = [];
  final List<lite.Message> messages = [];

  @override
  Future<void> initialize() async {}

  @override
  Future<lite.Message> complete({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  }) async {
    conversations.add(conversation);
    messages.add(message);
    return onComplete(conversation, message);
  }

  @override
  Stream<lite.Message> stream({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  }) {
    conversations.add(conversation);
    messages.add(message);
    return const Stream.empty();
  }

  @override
  Future<void> dispose() async {}
}

class _FakeTextEmbedder implements TextEmbedder {
  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Float32List> embed(String text) async {
    final lower = text.toLowerCase();
    final vector = Float32List(8);
    if (lower.contains('gmail') || lower.contains('email')) vector[0] = 1.0;
    if (lower.contains('video') || lower.contains('sunset')) vector[1] = 1.0;
    if (lower.contains('flashlight') || lower.contains('torch')) vector[2] = 1.0;
    if (lower.contains('weather')) vector[3] = 1.0;
    if (vector.every((v) => v == 0.0)) vector[7] = 1.0;
    return vector;
  }
}

void main() {
  group('Domain contracts and architectural rules', () {
    test('InferenceCapability has no toolCalling flag', () {
      expect(
        InferenceCapability.values.map((c) => c.name),
        isNot(contains('toolCalling')),
      );
    });

    test('AiRequestValidator accepts assistant tool calls and tool results', () {
      const validator = AiRequestValidator();
      final request = AiRequest(
        messages: [
          AiMessage.user('Weather in Tokyo?'),
          AiMessage.assistant(
            '',
            toolCalls: const [
              ToolCall(id: 'call_1', name: 'get_weather', arguments: {'city': 'Tokyo'}),
            ],
          ),
          AiMessage.tool(const [
            ToolResult(
              toolCallId: 'call_1',
              toolName: 'get_weather',
              result: {'tempC': 22},
            ),
          ]),
        ],
        tools: const [_weatherTool],
      );
      expect(() => validator.validate(request), returnsNormally);
    });
  });

  group('Three-layer tool execution pipeline', () {
    test('Layer 1 executes deterministic regex tools before any LLM call', () async {
      final registry = ToolRegistry([
        RegisteredTool(
          definition: const ToolDefinition(
            name: 'get_time',
            description: 'Returns current time.',
          ),
          tier: ToolTier.deterministic,
          patterns: [
            DeterministicToolPattern(pattern: RegExp(r'\bwhat time is it\b', caseSensitive: false)),
          ],
          execute: (_) => {'time': '12:00'},
        ),
      ]);
      var llmCalled = false;
      final pipeline = ToolExecutionPipeline(registry: registry);
      final response = await pipeline.run(
        request: AiRequest(messages: [AiMessage.user('What time is it?')]),
        generate: (_) async {
          llmCalled = true;
          return AiResponse(text: 'unused', modelId: 'm', latency: Duration.zero);
        },
      );
      expect(llmCalled, isFalse);
      expect(response.toolCalls.single.name, 'get_time');
      expect(jsonDecode(response.text), {'time': '12:00'});
      expect(response.metadata['tool_layer'], 'deterministic');
    });

    test('Stage 2 pre-injects top-5 tools + search_tools and hydrates discovered tools once per message', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final registry = ToolRegistry();
      registerBuiltInTools(registry);
      await seedBuiltInToolsIfNeeded(db, registry);

      final embeddingService = ToolEmbeddingService(
        db: db,
        vectorStore: ToolVectorStore(db, dimensions: 8),
        embedder: _FakeTextEmbedder(),
      );
      await embeddingService.indexAllEnabledTools();

      final pipeline = ToolExecutionPipeline(
        registry: registry,
        embeddingService: embeddingService,
        resolveUseEmbeddingBeforeRegex: () => true,
      );

      var turn = 0;
      final response = await pipeline.run(
        request: AiRequest(messages: [AiMessage.user('generate a sunset video')]),
        generate: (req) async {
          turn += 1;
          if (turn == 1) {
            expect(req.tools.any((t) => t.name == searchToolsName), isTrue);
            expect(req.tools.length, lessThanOrEqualTo(6));
            return const AiResponse(
              text: '',
              modelId: 'm',
              latency: Duration.zero,
              toolCalls: [
                ToolCall(
                  id: 's1',
                  name: searchToolsName,
                  arguments: {'query': 'email gmail', 'limit': 3},
                ),
              ],
            );
          }
          if (turn == 2) {
            expect(
              req.tools.any((t) => t.name.contains('gmail')),
              isTrue,
            );
            return const AiResponse(
              text: '',
              modelId: 'm',
              latency: Duration.zero,
              toolCalls: [
                ToolCall(
                  id: 's2',
                  name: searchToolsName,
                  arguments: {'query': 'weather'},
                ),
              ],
            );
          }
          expect(req.messages.last.toolResults.single.result['note'], isNull);
          expect(
            req.messages.last.toolResults.single.result['tools'],
            isA<List>(),
          );
          return const AiResponse(
            text: 'Done',
            modelId: 'm',
            latency: Duration.zero,
          );
        },
      );
      expect(response.text, 'Done');
    });

    test('Layer 3 loops tool execution until primary model returns final text', () async {
      final registry = ToolRegistry([
        RegisteredTool(
          definition: _weatherTool,
          execute: (call) => {'city': call.arguments['city'], 'tempC': 19},
        ),
      ]);
      final pipeline = ToolExecutionPipeline(registry: registry, maxTurns: 4);
      var turn = 0;
      final response = await pipeline.run(
        request: AiRequest(messages: [AiMessage.user('Weather in Paris?')]),
        generate: (req) async {
          turn += 1;
          expect(req.tools, isNotEmpty);
          if (turn == 1) {
            return const AiResponse(
              text: '',
              modelId: 'm',
              latency: Duration.zero,
              toolCalls: [
                ToolCall(id: 'c1', name: 'get_weather', arguments: {'city': 'Paris'}),
              ],
            );
          }
          expect(req.messages.last.role, AiRole.tool);
          return const AiResponse(
            text: 'It is 19C in Paris.',
            modelId: 'm',
            latency: Duration.zero,
          );
        },
      );
      expect(turn, 2);
      expect(response.text, 'It is 19C in Paris.');
    });

    test('Specialized tasks never receive tool schemas', () async {
      final registry = ToolRegistry([
        RegisteredTool(definition: _weatherTool, execute: (_) => const {}),
      ]);
      final pipeline = ToolExecutionPipeline(registry: registry);
      late AiRequest forwarded;
      await pipeline.run(
        request: AiRequest(
          messages: [AiMessage.user('Generate image')],
          tools: const [_weatherTool],
          metadata: {'task_id': AiTaskId.textToImage.id},
        ),
        generate: (req) async {
          forwarded = req;
          return const AiResponse(text: 'ok', modelId: 'm', latency: Duration.zero);
        },
      );
      expect(forwarded.tools, isEmpty);
    });
  });

  group('LiteRtLmLocalProvider tool calling', () {
    test('passes tools into ConversationConfig and parses native toolCalls', () async {
      final engine = _FakeToolLiteRtLmEngine(
        onComplete: (conversation, message) async {
          if (message.role == lite.Role.user) {
            return lite.Message.model(
              contents: lite.Contents.empty,
              toolCalls: const [
                lite.ToolCall(name: 'get_weather', arguments: {'city': 'Berlin'}),
              ],
            );
          }
          return lite.Message.modelText('Berlin is 15C.');
        },
      );
      final provider = LiteRtLmLocalProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111101',
          alias: 'local-litertlm',
        ),
        createEngine: (_) => engine,
        localModels: () async => const [],
      );
      final model = _textModel('11111111-1111-1111-1111-111111111101', 'gemma-4');
      final first = await provider.generate(
        AiRequest(
          messages: [AiMessage.user('Weather in Berlin?')],
          tools: const [_weatherTool],
        ),
        model,
      );
      expect(engine.conversations.first.tools, hasLength(1));
      expect(first.toolCalls.single.name, 'get_weather');
      expect(first.toolCalls.single.arguments, {'city': 'Berlin'});

      final second = await provider.generate(
        AiRequest(
          messages: [
            AiMessage.user('Weather in Berlin?'),
            AiMessage.assistant('', toolCalls: first.toolCalls),
            AiMessage.tool(const [
              ToolResult(toolName: 'get_weather', result: {'tempC': 15}),
            ]),
          ],
          tools: const [_weatherTool],
        ),
        model,
      );
      expect(engine.messages.last.role, lite.Role.tool);
      expect(second.text, 'Berlin is 15C.');
    });

    test('falls back to prompt injection when native tools throw LiteRtLmException', () async {
      var calls = 0;
      final engine = _FakeToolLiteRtLmEngine(
        onComplete: (conversation, message) async {
          calls += 1;
          if (calls == 1) {
            throw const lite.LiteRtLmException('Tools not supported by processor');
          }
          return lite.Message.modelText(
            'Sure! <|tool_call|>{"name":"get_weather","arguments":{"city":"Rome"}}<|/tool_call|>',
          );
        },
      );
      final provider = LiteRtLmLocalProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111101',
          alias: 'local-litertlm',
        ),
        createEngine: (_) => engine,
        localModels: () async => const [],
      );
      final response = await provider.generate(
        AiRequest(
          messages: [AiMessage.user('Weather in Rome?')],
          tools: const [_weatherTool],
        ),
        _textModel('11111111-1111-1111-1111-111111111101', 'legacy-bundle'),
      );
      expect(calls, 2);
      expect(engine.conversations[1].tools, isEmpty);
      expect(engine.conversations[1].systemMessage?.text, contains('get_weather'));
      expect(response.toolCalls.single.name, 'get_weather');
      expect(response.toolCalls.single.arguments, {'city': 'Rome'});
      expect(response.text, 'Sure!');
    });
  });

  group('OpenAI-compatible, xAI, and Mistral providers', () {
    test('OaiSpecProvider formats tools, parses SSE delta tool_calls, and retries on 400', () async {
      final bodies = <Map<String, dynamic>>[];
      var attempt = 0;
      final client = MockClient.streaming((request, bodyStream) async {
        final raw = await bodyStream.bytesToString();
        bodies.add(jsonDecode(raw) as Map<String, dynamic>);
        attempt += 1;
        if (attempt == 1) {
          return http.StreamedResponse(
            Stream.value(utf8.encode('{"error":{"message":"tools unsupported"}}')),
            400,
          );
        }
        final sse = [
          'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"id":"call_1","function":{"name":"get_weather","arguments":"{\\"city\\":"}}]}}]}\n\n',
          'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"function":{"arguments":"\\"NYC\\"}"}}]}}]}\n\n',
          'data: [DONE]\n\n',
        ].join();
        return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
      });

      final provider = OaiSpecProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111106',
          alias: 'openai',
          baseUrl: 'https://api.openai.com/v1',
          apiKey: 'sk-test',
        ),
        clientFactory: () => client,
      );
      final events = await provider
          .stream(
            AiRequest(
              messages: [AiMessage.user('Weather in NYC?')],
              tools: const [_weatherTool],
              toolChoice: ToolChoiceMode.required,
            ),
            _textModel('11111111-1111-1111-1111-111111111106', 'gpt-4o'),
          )
          .toList();

      expect(bodies[0]['tools'], isNotNull);
      expect(bodies[0]['tool_choice'], 'required');
      expect(bodies[1].containsKey('tools'), isFalse);
      expect(events.last.toolCalls.single.id, 'call_1');
      expect(events.last.toolCalls.single.name, 'get_weather');
      expect(events.last.toolCalls.single.arguments, {'city': 'NYC'});
    });

    test('MistralProvider maps required toolChoice to any and XaiProvider maps to required', () {
      final mistral = MistralProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111105',
          alias: 'mistral',
          baseUrl: 'https://api.mistral.ai/v1',
          apiKey: 'm-key',
        ),
        clientFactory: http.Client.new,
      );
      final xai = XaiProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111104',
          alias: 'xai',
          baseUrl: 'https://api.x.ai/v1',
          apiKey: 'x-key',
        ),
        clientFactory: http.Client.new,
      );
      expect(
        mistral.formatTools(const [_weatherTool], choice: ToolChoiceMode.required)['tool_choice'],
        'any',
      );
      expect(
        xai.formatTools(const [_weatherTool], choice: ToolChoiceMode.required)['tool_choice'],
        'required',
      );
    });
  });

  group('GoogleGeminiProvider tool calling', () {
    test('formats functionDeclarations, parses functionCall, and encodes functionResponse', () async {
      late Map<String, dynamic> capturedBody;
      final client = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'role': 'model',
                  'parts': [
                    {
                      'functionCall': {
                        'name': 'get_weather',
                        'args': {'city': 'Seoul'},
                      },
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });
      final provider = GoogleGeminiProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111102',
          alias: 'google-gemini',
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
          apiKey: 'g-key',
        ),
        clientFactory: () => client,
      );
      final response = await provider.generate(
        AiRequest(
          messages: [
            AiMessage.user('Weather in Seoul?'),
            AiMessage.assistant('', toolCalls: const [ToolCall(name: 'get_weather', arguments: {'city': 'Seoul'})]),
            AiMessage.tool(const [ToolResult(toolName: 'get_weather', result: {'tempC': 20})]),
          ],
          tools: const [_weatherTool],
        ),
        _textModel('11111111-1111-1111-1111-111111111102', 'gemini-2.5-flash'),
      );
      expect(capturedBody['tools'], isNotNull);
      expect(capturedBody['toolConfig'], {'functionCallingConfig': {'mode': 'AUTO'}});
      expect(
        (capturedBody['contents'] as List).last['parts'][0]['functionResponse']['name'],
        'get_weather',
      );
      expect(response.toolCalls.single.name, 'get_weather');
      expect(response.toolCalls.single.arguments, {'city': 'Seoul'});
    });

    test('sanitizes numeric enum values and unsupported schema keywords in formatTools', () {
      final provider = GoogleGeminiProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111102',
          alias: 'google-gemini',
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
          apiKey: 'g-key',
        ),
        clientFactory: http.Client.new,
      );
      const timeoutTool = ToolDefinition(
        name: 'set_screen_timeout',
        description: 'Configure idle screen sleep timeout.',
        parameters: {
          '\$schema': 'https://json-schema.org/draft/2020-12/schema',
          'type': 'object',
          'additionalProperties': false,
          'properties': {
            'timeout_seconds': {
              'type': 'integer',
              'description': 'timeout seconds',
              'default': 60,
              'enum': [15, 30, 60, 120, 300, 600, 1800],
            },
          },
          'required': ['timeout_seconds'],
        },
      );

      final formatted = provider.formatTools(const [timeoutTool]);
      final decl =
          ((formatted['tools'] as List).first as Map)['functionDeclarations']
              as List;
      final params = (decl.first as Map)['parameters'] as Map<String, dynamic>;
      expect(params.containsKey('\$schema'), isFalse);
      expect(params.containsKey('additionalProperties'), isFalse);

      final timeoutProp =
          (params['properties'] as Map)['timeout_seconds'] as Map<String, dynamic>;
      expect(timeoutProp.containsKey('default'), isFalse);
      expect(timeoutProp['type'].toString().toUpperCase(), 'STRING');
      expect(timeoutProp['enum'], ['15', '30', '60', '120', '300', '600', '1800']);
      expect((timeoutProp['enum'] as List).every((e) => e is String), isTrue);
    });

    test('populates missing nested array items and handles empty object schemas', () {
      final provider = GoogleGeminiProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111102',
          alias: 'google-gemini',
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
          apiKey: 'g-key',
        ),
        clientFactory: http.Client.new,
      );
      const sheetsTool = ToolDefinition(
        name: 'google_sheets_manage',
        description: 'Manage sheets.',
        parameters: {
          'type': 'object',
          'properties': {
            'rows': {
              'type': 'array',
              'description': 'rows',
              'items': {'type': 'array'},
            },
            'metadata': {
              'type': 'object',
              'description': 'arbitrary metadata',
              'properties': <String, dynamic>{},
            },
          },
        },
      );
      const noArgTool = ToolDefinition(
        name: 'get_battery_status',
        description: 'Read battery status.',
        parameters: {'type': 'object', 'properties': <String, dynamic>{}},
      );

      final formatted = provider.formatTools(const [sheetsTool, noArgTool]);
      final decls =
          ((formatted['tools'] as List).first as Map)['functionDeclarations']
              as List;

      final sheetsParams =
          (decls[0] as Map)['parameters'] as Map<String, dynamic>;
      final rowsProp =
          (sheetsParams['properties'] as Map)['rows'] as Map<String, dynamic>;
      final innerItems = rowsProp['items'] as Map<String, dynamic>;
      expect(innerItems['type'].toString().toUpperCase(), 'ARRAY');
      expect((innerItems['items'] as Map)['type'].toString().toUpperCase(), 'STRING');

      final metaProp =
          (sheetsParams['properties'] as Map)['metadata']
              as Map<String, dynamic>;
      expect(metaProp['type'].toString().toUpperCase(), 'STRING');
      expect(metaProp.containsKey('properties'), isFalse);

      final noArgDecl = decls[1] as Map<String, dynamic>;
      expect(noArgDecl.containsKey('parameters'), isFalse);
    });
  });

  group('AnthropicProvider tool calling', () {
    test('streams content_block_start + input_json_delta and formats tool_result', () async {
      late Map<String, dynamic> capturedBody;
      final client = MockClient.streaming((request, bodyStream) async {
        capturedBody = jsonDecode(await bodyStream.bytesToString()) as Map<String, dynamic>;
        final sse = [
          'data: {"type":"content_block_start","index":0,"content_block":{"type":"tool_use","id":"toolu_1","name":"get_weather","input":{}}}\n\n',
          'data: {"type":"content_block_delta","index":0,"delta":{"type":"input_json_delta","partial_json":"{\\"city\\":\\"Osaka\\"}"}}\n\n',
          'data: {"type":"content_block_stop","index":0}\n\n',
        ].join();
        return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
      });
      final provider = AnthropicProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111103',
          alias: 'anthropic',
          baseUrl: 'https://api.anthropic.com/v1',
          apiKey: 'a-key',
        ),
        clientFactory: () => client,
      );
      final events = await provider
          .stream(
            AiRequest(
              messages: [
                AiMessage.user('Weather in Osaka?'),
                AiMessage.assistant('', toolCalls: const [ToolCall(id: 'toolu_0', name: 'get_weather', arguments: {'city': 'Osaka'})]),
                AiMessage.tool(const [ToolResult(toolCallId: 'toolu_0', toolName: 'get_weather', result: {'tempC': 24})]),
              ],
              tools: const [_weatherTool],
            ),
            _textModel('11111111-1111-1111-1111-111111111103', 'claude-sonnet-4'),
          )
          .toList();

      expect(capturedBody['tools'][0]['input_schema'], isNotNull);
      expect(capturedBody['tool_choice'], {'type': 'auto'});
      expect(
        (capturedBody['messages'] as List).last['content'][0]['type'],
        'tool_result',
      );
      expect(events.last.toolCalls.single.id, 'toolu_1');
      expect(events.last.toolCalls.single.name, 'get_weather');
      expect(events.last.toolCalls.single.arguments, {'city': 'Osaka'});
    });
  });

  group('Built-in catalog and sqlite-vec ToolEmbeddingService', () {
    test('registers built-in tools and matches deterministic Stage 1 patterns only', () async {
      final registry = ToolRegistry();
      registerBuiltInTools(registry);

      expect(registry.definitions.length, greaterThanOrEqualTo(74));
      expect(registry.find('toggle_flashlight'), isNotNull);
      expect(registry.find('generate_video'), isNotNull);
      expect(registry.find('memory_store_recall'), isNotNull);

      final flashlightCall = registry.matchDeterministic('turn on the flashlight');
      expect(flashlightCall?.name, 'toggle_flashlight');
      expect(flashlightCall?.arguments, {'state': 'on'});

      final timerCall = registry.matchDeterministic('set a timer for 5 minutes');
      expect(timerCall?.name, 'set_timer');
      expect(timerCall?.arguments, {'duration_seconds': 300});

      final timeCall = registry.matchDeterministic('what time is it?');
      expect(timeCall?.name, 'get_current_time');

      final coinCall = registry.matchDeterministic('flip a coin');
      expect(coinCall?.name, 'flip_coin');

      expect(registry.matchDeterministic('generate_video'), isNull);
    });

    test('indexes tools on download, detects stale hashes, and updates on edit/delete', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final registry = ToolRegistry();
      registerBuiltInTools(registry);
      await seedBuiltInToolsIfNeeded(db, registry);

      final vectorStore = ToolVectorStore(db, dimensions: 8);
      final service = ToolEmbeddingService(
        db: db,
        vectorStore: vectorStore,
        embedder: _FakeTextEmbedder(),
      );

      final indexed = await service.indexAllEnabledTools();
      expect(indexed, greaterThanOrEqualTo(74));
      expect(await service.syncStaleOrMissingTools(), 0);

      final now = DateTime.now();
      final custom = ToolRow(
        id: 'custom_weather_probe',
        displayName: 'Weather Probe',
        description: 'Check local weather conditions',
        parametersJson: '{"type":"object","properties":{}}',
        commonCommandsJson: '["check weather probe"]',
        isAbstract: false,
        isBuiltIn: false,
        isInternal: false,
        enabled: true,
        regexPattern: null,
        actionType: 'http_webhook',
        actionConfigJson: '{"action":"https://example.com/weather"}',
        embeddingContentHash: null,
        priority: 0,
        createdAt: now,
        updatedAt: now,
      );
      await db.saveTool(custom);
      await service.upsertToolVector(custom);
      expect((await vectorStore.indexedToolIds()).contains('custom_weather_probe'), isTrue);

      await db.deleteTool('custom_weather_probe');
      await service.deleteToolVector('custom_weather_probe');
      expect((await vectorStore.indexedToolIds()).contains('custom_weather_probe'), isFalse);
    });

    test('Tools table enforces required commonCommands (1-10) for deterministic and optional (0-10) for abstract', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime.now();

      await expectLater(
        () => db.saveTool(
          ToolRow(
            id: 'det_empty',
            displayName: 'Det Empty',
            description: 'Missing commands',
            parametersJson: '{}',
            commonCommandsJson: '[]',
            isAbstract: false,
            isBuiltIn: false,
            isInternal: false,
            enabled: true,
            regexPattern: null,
            actionType: 'native',
            actionConfigJson: '{}',
            embeddingContentHash: null,
            priority: 0,
            createdAt: now,
            updatedAt: now,
          ),
        ),
        throwsFormatException,
      );

      await db.saveTool(
        ToolRow(
          id: 'abs_empty',
          displayName: 'Abs Empty',
          description: 'Optional commands',
          parametersJson: '{}',
          commonCommandsJson: '[]',
          isAbstract: true,
          isBuiltIn: false,
          isInternal: false,
          enabled: true,
          regexPattern: null,
          actionType: 'native',
          actionConfigJson: '{}',
          embeddingContentHash: null,
          priority: 0,
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(await db.toolById('abs_empty'), isNotNull);
    });

    test('two-path routing: Path A restricts regex to top-5 shortlist; Path B scans all deterministic tools', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final registry = ToolRegistry();
      registerBuiltInTools(registry);
      await seedBuiltInToolsIfNeeded(db, registry);

      final embeddingService = ToolEmbeddingService(
        db: db,
        vectorStore: ToolVectorStore(db, dimensions: 8),
        embedder: _FakeTextEmbedder(),
      );
      await embeddingService.indexAllEnabledTools();

      // Path A (toggle ON): 'set a timer for 5 minutes' is not in the _FakeTextEmbedder
      // top-5 shortlist for 'timer' (which falls back to index 7), so Path A falls through to LLM.
      var llmCalledPathA = false;
      final pathAPipeline = ToolExecutionPipeline(
        registry: registry,
        embeddingService: embeddingService,
        resolveUseEmbeddingBeforeRegex: () => true,
      );
      await pathAPipeline.run(
        request: AiRequest(messages: [AiMessage.user('set a timer for 5 minutes')]),
        generate: (_) async {
          llmCalledPathA = true;
          return const AiResponse(text: 'ok', modelId: 'm', latency: Duration.zero);
        },
      );
      expect(llmCalledPathA, isTrue);

      // Path B (toggle OFF): scans all deterministic tools and executes set_timer immediately.
      var llmCalledPathB = false;
      final pathBPipeline = ToolExecutionPipeline(
        registry: registry,
        embeddingService: embeddingService,
        resolveUseEmbeddingBeforeRegex: () => false,
      );
      final pathBRes = await pathBPipeline.run(
        request: AiRequest(messages: [AiMessage.user('set a timer for 5 minutes')]),
        generate: (_) async {
          llmCalledPathB = true;
          return const AiResponse(text: 'unused', modelId: 'm', latency: Duration.zero);
        },
      );
      expect(llmCalledPathB, isFalse);
      expect(pathBRes.toolCalls.single.name, 'set_timer');
    });

    test('ToolRegistry merges custom user tools dynamically', () async {
      final registry = ToolRegistry();
      registerBuiltInTools(registry);
      final baseCount = registry.definitions.length;

      registry.mergeCustomTools([
        RegisteredTool(
          definition: const ToolDefinition(
            name: 'custom_jira_lookup',
            description: 'Look up a Jira ticket by key.',
            parameters: {
              'type': 'object',
              'properties': {'key': {'type': 'string'}},
              'required': ['key'],
            },
          ),
          tier: ToolTier.custom,
          execute: (call) => {'ticket': call.arguments['key'], 'status': 'Open'},
        ),
      ]);
      expect(registry.definitions.length, baseCount + 1);
      final res = await registry.execute(
        const ToolCall(name: 'custom_jira_lookup', arguments: {'key': 'KR-42'}),
      );
      expect(res.result, {'ticket': 'KR-42', 'status': 'Open'});
    });
  });

  group('Multi-turn provider round-trip compliance', () {
    test('GoogleGeminiProvider preserves thoughtSignature across search_tools -> generate_video and groups parallel calls', () async {
      final registry = ToolRegistry();
      registerBuiltInTools(registry);

      final expectedSig = base64Encode(utf8.encode('sig-gemini-turn1-abc'));
      final capturedBodies = <Map<String, dynamic>>[];
      var requestIndex = 0;

      final client = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        capturedBodies.add(body);
        requestIndex += 1;
        if (requestIndex == 1) {
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'role': 'model',
                    'parts': [
                      {
                        'functionCall': {
                          'name': 'search_tools',
                          'args': {'query': 'video generation'},
                        },
                        'thoughtSignature': expectedSig,
                      },
                      {
                        'functionCall': {
                          'name': 'get_current_time',
                          'args': {},
                        },
                      },
                    ],
                  },
                  'finishReason': 'STOP',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'role': 'model',
                  'parts': [
                    {'text': 'Video generated.'},
                  ],
                },
                'finishReason': 'STOP',
              },
            ],
          }),
          200,
        );
      });

      final provider = GoogleGeminiProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111102',
          alias: 'google-gemini',
          apiKey: 'test-key',
        ),
        clientFactory: () => client,
      );
      final model = _textModel(
        '11111111-1111-1111-1111-111111111102',
        'gemini-2.5-flash',
      );

      final pipeline = ToolExecutionPipeline(registry: registry);
      final response = await pipeline.run(
        request: AiRequest(
          messages: [AiMessage.user('generate a sunset video')],
          tools: const [searchToolsDefinition],
        ),
        generate: (req) => provider.generate(req, model),
      );

      expect(response.text, 'Video generated.');
      expect(capturedBodies.length, 2);

      final turn2Contents = capturedBodies[1]['contents'] as List;
      final modelTurn = turn2Contents[1] as Map<String, dynamic>;
      expect(modelTurn['role'], 'model');
      final modelParts = modelTurn['parts'] as List;
      expect(modelParts.length, 2);
      expect((modelParts[0] as Map)['thoughtSignature'], expectedSig);
      expect((modelParts[1] as Map).containsKey('thoughtSignature'), isFalse);

      final userToolTurn = turn2Contents[2] as Map<String, dynamic>;
      expect(userToolTurn['role'], 'user');
      final responseParts = userToolTurn['parts'] as List;
      expect(responseParts.length, 2);
      expect((responseParts[0] as Map)['functionResponse']['name'], 'search_tools');
      expect((responseParts[1] as Map)['functionResponse']['name'], 'get_current_time');
    });

    test('AnthropicProvider preserves thinking block + signature ahead of tool_use across turns', () async {
      final capturedBodies = <Map<String, dynamic>>[];
      var callNum = 0;

      final client = MockClient.streaming((request, bodyStream) async {
        final rawBody = await bodyStream.bytesToString();
        capturedBodies.add(jsonDecode(rawBody) as Map<String, dynamic>);
        callNum += 1;
        if (callNum == 1) {
          const sse =
              'data: {"type":"content_block_start","index":0,"content_block":{"type":"thinking","thinking":""}}\n\n'
              'data: {"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"Let me check."}}\n\n'
              'data: {"type":"content_block_delta","index":0,"delta":{"type":"signature_delta","signature":"anth-sig-999"}}\n\n'
              'data: {"type":"content_block_stop","index":0}\n\n'
              'data: {"type":"content_block_start","index":1,"content_block":{"type":"tool_use","id":"toolu_1","name":"get_weather","input":{}}}\n\n'
              'data: {"type":"content_block_delta","index":1,"delta":{"type":"input_json_delta","partial_json":"{\\"city\\":\\"Paris\\"}"}}\n\n'
              'data: {"type":"content_block_stop","index":1}\n\n';
          return http.StreamedResponse(
            Stream.value(utf8.encode(sse)),
            200,
          );
        }
        const sseDone =
            'data: {"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}\n\n'
            'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Sunny"}}\n\n'
            'data: {"type":"content_block_stop","index":0}\n\n';
        return http.StreamedResponse(
          Stream.value(utf8.encode(sseDone)),
          200,
        );
      });

      final provider = AnthropicProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111103',
          alias: 'anthropic',
          apiKey: 'test-key',
          baseUrl: 'https://api.anthropic.com/v1',
        ),
        clientFactory: () => client,
      );
      final model = _textModel(
        '11111111-1111-1111-1111-111111111103',
        'claude-3-7-sonnet-20250219',
      );
      final registry = ToolRegistry([
        RegisteredTool(
          definition: _weatherTool,
          execute: (_) => {'temp': 22},
        ),
      ]);
      final pipeline = ToolExecutionPipeline(registry: registry);
      final finalSnap = await pipeline
          .stream(
            request: AiRequest(
              messages: [AiMessage.user('Weather in Paris?')],
              tools: const [_weatherTool],
            ),
            streamGenerate: (req) => provider.stream(req, model),
          )
          .last;

      expect(finalSnap.text, 'Sunny');
      expect(capturedBodies.length, 2);
      final turn2Messages = capturedBodies[1]['messages'] as List;
      final assistantMsg = turn2Messages[1] as Map<String, dynamic>;
      expect(assistantMsg['role'], 'assistant');
      final contentBlocks = assistantMsg['content'] as List;
      expect((contentBlocks[0] as Map)['type'], 'thinking');
      expect((contentBlocks[0] as Map)['thinking'], 'Let me check.');
      expect((contentBlocks[0] as Map)['signature'], 'anth-sig-999');
      expect((contentBlocks[1] as Map)['type'], 'tool_use');
    });

    test('OaiSpecProvider preserves reasoning_content alongside tool_calls across turns', () async {
      final capturedBodies = <Map<String, dynamic>>[];
      var callNum = 0;

      final client = MockClient.streaming((request, bodyStream) async {
        final rawBody = await bodyStream.bytesToString();
        capturedBodies.add(jsonDecode(rawBody) as Map<String, dynamic>);
        callNum += 1;
        if (callNum == 1) {
          const sse =
              'data: {"choices":[{"delta":{"reasoning_content":"Thinking step.","tool_calls":[{"index":0,"id":"call_1","function":{"name":"get_weather","arguments":"{\\"city\\":\\"Tokyo\\"}"}}]}}]}\n\n'
              'data: [DONE]\n\n';
          return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
        }
        const sseDone =
            'data: {"choices":[{"delta":{"content":"20C in Tokyo"}}]}\n\n'
            'data: [DONE]\n\n';
        return http.StreamedResponse(Stream.value(utf8.encode(sseDone)), 200);
      });

      final provider = OaiSpecProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111106',
          alias: 'openai',
          apiKey: 'test-key',
          baseUrl: 'https://api.openai.com/v1',
        ),
        clientFactory: () => client,
      );
      final model = _textModel(
        '11111111-1111-1111-1111-111111111106',
        'deepseek-reasoner',
      );
      final registry = ToolRegistry([
        RegisteredTool(
          definition: _weatherTool,
          execute: (_) => {'temp': 20},
        ),
      ]);
      final pipeline = ToolExecutionPipeline(registry: registry);
      final finalSnap = await pipeline
          .stream(
            request: AiRequest(
              messages: [AiMessage.user('Weather in Tokyo?')],
              tools: const [_weatherTool],
            ),
            streamGenerate: (req) => provider.stream(req, model),
          )
          .last;

      expect(finalSnap.text, '20C in Tokyo');
      expect(capturedBodies.length, 2);
      final turn2Messages = capturedBodies[1]['messages'] as List;
      final assistantMsg = turn2Messages[1] as Map<String, dynamic>;
      expect(assistantMsg['role'], 'assistant');
      expect(assistantMsg['reasoning_content'], 'Thinking step.');
      expect((assistantMsg['tool_calls'] as List).single['id'], 'call_1');
    });

    test('OpenRouterProvider discovers multimodal models and executes multi-turn tool calls', () async {
      var callNum = 0;
      final client = MockClient((request) async {
        if (request.method == 'GET' && request.url.path.endsWith('/models')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 'openai/gpt-4o',
                  'canonical_slug': 'openai/gpt-4o',
                  'name': 'GPT-4o',
                  'created': 1700000000,
                  'description': 'Multimodal model',
                  'pricing': {'prompt': '0.001', 'completion': '0.002'},
                  'architecture': {
                    'tokenizer': 'GPT',
                    'input_modalities': ['text', 'image'],
                    'output_modalities': ['text'],
                  },
                  'top_provider': {'is_moderated': false},
                  'per_request_limits': {
                    'prompt_tokens': 128000,
                    'completion_tokens': 4096,
                  },
                  'supported_parameters': ['tools', 'temperature'],
                  'default_parameters': {},
                },
              ],
            }),
            200,
          );
        }
        callNum += 1;
        if (callNum == 1) {
          return http.Response(
            jsonEncode({
              'id': 'gen-1',
              'model': 'openai/gpt-4o',
              'created': 1700000000,
              'object': 'chat.completion',
              'choices': [
                {
                  'index': 0,
                  'message': {
                    'role': 'assistant',
                    'content': '',
                    'tool_calls': [
                      {
                        'id': 'call_or_1',
                        'type': 'function',
                        'function': {
                          'name': 'get_weather',
                          'arguments': '{"city":"Berlin"}',
                        },
                      },
                    ],
                  },
                  'finish_reason': 'tool_calls',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'id': 'gen-2',
            'model': 'openai/gpt-4o',
            'created': 1700000001,
            'object': 'chat.completion',
            'choices': [
              {
                'index': 0,
                'message': {
                  'role': 'assistant',
                  'content': '18C in Berlin',
                },
                'finish_reason': 'stop',
              },
            ],
          }),
          200,
        );
      });

      final provider = OpenRouterProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111107',
          alias: 'openrouter',
          apiKey: 'or-key',
        ),
        clientFactory: () => client,
      );
      final discovered = await provider.discoverModels();
      expect(discovered.single.externalModelId, 'openai/gpt-4o');
      expect(
        discovered.single.tasks.map((t) => t.task),
        containsAll([AiTaskId.textGeneration, AiTaskId.imageTextToText]),
      );

      final model = _textModel(
        '11111111-1111-1111-1111-111111111107',
        'openai/gpt-4o',
      );
      final registry = ToolRegistry([
        RegisteredTool(
          definition: _weatherTool,
          execute: (call) => {'city': call.arguments['city'], 'temp': 18},
        ),
      ]);
      final pipeline = ToolExecutionPipeline(registry: registry);
      final response = await pipeline.run(
        request: AiRequest(
          messages: [AiMessage.user('Weather in Berlin?')],
          tools: const [_weatherTool],
        ),
        generate: (req) => provider.generate(req, model),
      );
      expect(response.text, '18C in Berlin');
    });
  });
}
