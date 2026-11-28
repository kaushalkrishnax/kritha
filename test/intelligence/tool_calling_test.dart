import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
import 'package:kritha/features/intelligence/providers/remote/xai_provider.dart';
import 'package:kritha/features/intelligence/request_validation.dart';
import 'package:kritha/features/intelligence/tools/catalog/builtin_tools.dart';
import 'package:kritha/features/intelligence/tools/function_gemma_router.dart';
import 'package:kritha/features/intelligence/tools/tool_execution_pipeline.dart';
import 'package:kritha/features/intelligence/tools/tool_registry.dart';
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

const _videoTool = ToolDefinition(
  name: 'generate_video',
  description: 'Generates a short video clip from a prompt.',
  parameters: {
    'type': 'object',
    'properties': {
      'prompt': {'type': 'string'},
    },
    'required': ['prompt'],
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

class _FakeLocalRouter implements LocalToolRouter {
  _FakeLocalRouter(this.calls);

  final List<ToolCall> calls;
  int routeCount = 0;

  @override
  Future<List<ToolCall>> route(
    String userInput,
    List<ToolDefinition> tools,
  ) async {
    routeCount += 1;
    return calls;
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

    test('Layer 2 routes abstract tools via LocalToolRouter when enabled', () async {
      final registry = ToolRegistry([
        RegisteredTool(
          definition: _videoTool,
          tier: ToolTier.abstractTool,
          execute: (call) => {'videoUrl': 'https://example.com/${call.arguments['prompt']}.mp4'},
        ),
      ]);
      final router = _FakeLocalRouter(const [
        ToolCall(name: 'generate_video', arguments: {'prompt': 'sunset'}),
      ]);
      final pipeline = ToolExecutionPipeline(
        registry: registry,
        localRouter: router,
        localRouterEnabled: true,
      );
      late AiRequest seenRequest;
      final response = await pipeline.run(
        request: AiRequest(messages: [AiMessage.user('Make a sunset video')]),
        generate: (req) async {
          seenRequest = req;
          return AiResponse(text: 'Your video is ready.', modelId: 'm', latency: Duration.zero);
        },
      );
      expect(router.routeCount, 1);
      expect(seenRequest.messages.last.role, AiRole.tool);
      expect(seenRequest.messages.last.toolResults.single.toolName, 'generate_video');
      expect(response.text, 'Your video is ready.');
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
      expect(timeoutProp['type'], 'string');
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
      expect(innerItems['type'], 'array');
      expect(innerItems['items'], {'type': 'string'});

      final metaProp =
          (sheetsParams['properties'] as Map)['metadata']
              as Map<String, dynamic>;
      expect(metaProp['type'], 'string');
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

  group('Built-in catalog and LiteRtLmFunctionGemmaRouter', () {
    test('registers built-in tools and matches deterministic Layer 1 patterns', () async {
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
    });

    test('LiteRtLmFunctionGemmaRouter enforces top-K budget and falls through on invalid calls', () async {
      final registry = ToolRegistry();
      registerBuiltInTools(registry);

      final topK = LiteRtLmFunctionGemmaRouter.selectTopKTools(
        'send an email on gmail to bob',
        registry.routerEligibleDefinitions,
        maxTools: 8,
      );
      expect(topK.length, 8);
      expect(topK.any((t) => t.name == 'gmail_draft_send'), isTrue);

      final engine = _FakeToolLiteRtLmEngine(
        onComplete: (conversation, message) async {
          expect(conversation.tools.length, lessThanOrEqualTo(8));
          expect(conversation.automaticToolCalling, isFalse);
          expect(conversation.systemMessage?.text, contains('role: developer'));
          return lite.Message.model(
            contents: lite.Contents.empty,
            toolCalls: const [
              lite.ToolCall(
                name: 'gmail_search_read',
                arguments: {'query': 'from:bob'},
              ),
            ],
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
      final router = LiteRtLmFunctionGemmaRouter(
        registry: registry,
        maxCandidateTools: 8,
        resolveProviderModel: () async => (
          provider: provider,
          model: _textModel(
            '11111111-1111-1111-1111-111111111101',
            functionGemmaRouterModelId,
          ),
        ),
      );
      final calls = await router.route(
        'search my gmail for emails from bob',
        registry.routerEligibleDefinitions,
      );
      expect(calls.single.name, 'gmail_search_read');
      expect(calls.single.arguments, {'query': 'from:bob'});

      // Invalid/unknown tool name gracefully falls back to empty list for Layer 3.
      final badEngine = _FakeToolLiteRtLmEngine(
        onComplete: (_, _) async => lite.Message.model(
          contents: lite.Contents.empty,
          toolCalls: const [lite.ToolCall(name: 'nonexistent_tool', arguments: {})],
        ),
      );
      final badProvider = LiteRtLmLocalProvider(
        config: const ProviderConfig(
          id: '11111111-1111-1111-1111-111111111101',
          alias: 'local-litertlm',
        ),
        createEngine: (_) => badEngine,
        localModels: () async => const [],
      );
      final badRouter = LiteRtLmFunctionGemmaRouter(
        registry: registry,
        resolveProviderModel: () async => (
          provider: badProvider,
          model: _textModel(
            '11111111-1111-1111-1111-111111111101',
            functionGemmaRouterModelId,
          ),
        ),
      );
      final fallback = await badRouter.route(
        'do something',
        registry.routerEligibleDefinitions,
      );
      expect(fallback, isEmpty);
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
}
