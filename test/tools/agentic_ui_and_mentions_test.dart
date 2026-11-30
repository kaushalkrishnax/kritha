import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kritha/core/providers.dart';
import 'package:kritha/core/responsive.dart';
import 'package:kritha/data/app_database.dart';
import 'package:kritha/features/chat/chat_controller.dart';
import 'package:kritha/features/chat/live_talk_controller.dart';
import 'package:kritha/features/chat/speech_playback_controller.dart';
import 'package:kritha/features/chat/widgets/composer/composer_controller.dart';
import 'package:kritha/features/chat/widgets/composer/normal_composer.dart';
import 'package:kritha/features/chat/widgets/composer/tool_mention_helper.dart';
import 'package:kritha/features/chat/widgets/message_list.dart';
import 'package:kritha/features/intelligence/inference_provider.dart';
import 'package:kritha/features/intelligence/models/ai_request.dart';
import 'package:kritha/features/intelligence/models/ai_response.dart';
import 'package:kritha/features/intelligence/models/model_capabilities.dart';
import 'package:kritha/features/intelligence/models/tool_models.dart';
import 'package:kritha/features/intelligence/providers/local/litertlm_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/anthropic_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/google_gemini_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/mistral_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/oai_spec_provider.dart';
import 'package:kritha/features/intelligence/providers/remote/openrouter_provider.dart';
import 'package:kritha/features/intelligence/tools/catalog/builtin_tools.dart';
import 'package:kritha/features/intelligence/tools/tool_embedding_service.dart';
import 'package:kritha/features/intelligence/tools/tool_execution_pipeline.dart';
import 'package:kritha/features/intelligence/tools/tool_registry.dart';
import 'package:kritha/features/intelligence/tools/tool_seed_catalog.dart';
import 'package:kritha/features/intelligence/tools/tool_vector_store.dart';
import 'package:kritha/models/chat_activity.dart';
import 'package:kritha/models/chat_message.dart';
import 'package:litertlm/litertlm.dart' as lite;
import 'package:material_ui/material_ui.dart';

class _StubLiveTalkNotifier extends LiveTalkNotifier {
  @override
  LiveTalkState build() => const LiveTalkState();
}

class _StubSpeechNotifier extends SpeechPlaybackNotifier {
  @override
  SpeechPlaybackState build() => const SpeechPlaybackState();
}

class _StubChatController extends ChatController {
  @override
  Future<ChatState> build() async =>
      const ChatState(sessions: [], archivedSessions: [], messages: []);
}

class _ChannelLiteRtEngine implements LiteRtLmEngine {
  @override
  Future<void> initialize() async {}

  @override
  Future<lite.Message> complete({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  }) async => lite.Message.model(
    contents: lite.Contents.text('Final answer'),
    channels: const {'thought': 'Internal reasoning'},
  );

  @override
  Stream<lite.Message> stream({
    required lite.ConversationConfig conversation,
    required lite.Message message,
  }) async* {
    yield lite.Message.model(
      contents: lite.Contents.empty,
      channels: const {'thought': 'Step 1 '},
    );
    yield lite.Message.model(
      contents: lite.Contents.text('Hello'),
      channels: const {'thought': 'Step 2'},
    );
  }

  @override
  Future<void> dispose() async {}
}

ProviderModel _textModel(String providerId, String externalId) => ProviderModel(
  id: 'm-$externalId',
  providerId: providerId,
  externalModelId: externalId,
  displayName: externalId,
  capabilities: const {InferenceCapability.textGeneration},
  tasks: const [],
  modelPath: providerId == localLitertlmProviderId ? '/tmp/m.litertlm' : null,
  artifacts: const [],
  metadata: const {},
);

void main() {
  test('ToolExecutionPipeline sends only search_tools by default and injects @mentioned tools', () async {
    final registry = ToolRegistry();
    registerBuiltInTools(registry);

    final pipeline = ToolExecutionPipeline(registry: registry);
    late List<String> turn1Tools;
    await pipeline.run(
      request: AiRequest(messages: [AiMessage.user('Explain quantum tunneling')]),
      generate: (req) async {
        turn1Tools = [for (final t in req.tools) t.name];
        return const AiResponse(text: 'Done', modelId: 'm', latency: Duration.zero);
      },
    );
    expect(turn1Tools, [searchToolsName]);

    late List<String> hintedTools;
    await pipeline.run(
      request: AiRequest(
        messages: [AiMessage.user('Check @web_search for Flutter updates')],
      ),
      generate: (req) async {
        hintedTools = [for (final t in req.tools) t.name];
        return const AiResponse(text: 'Done', modelId: 'm', latency: Duration.zero);
      },
    );
    expect(hintedTools, containsAll(['web_search', searchToolsName]));
    expect(hintedTools.length, 2);
  });

  test('ToolExecutionPipeline.stream yields tool_response for deterministic calls and emits multi-turn events', () async {
    final registry = ToolRegistry();
    registerBuiltInTools(registry);
    final pipeline = ToolExecutionPipeline(registry: registry);

    final detStream = await pipeline
        .stream(
          request: AiRequest(messages: [AiMessage.user('flip a coin')]),
          streamGenerate: (_) => const Stream.empty(),
        )
        .toList();
    expect(detStream.length, 2);
    expect(
      (detStream.first.providerMetadata['agentic_events'] as List).first['type'],
      'tool_running',
    );
    expect(detStream.last.text, startsWith('Coin landed on '));
    expect(detStream.last.text, isNot(startsWith('{')));
    expect(
      (detStream.last.providerMetadata['agentic_events'] as List).map((e) => e['type']),
      containsAll(['tool_completed', 'text_delta']),
    );

    var turn = 0;
    final agenticEvents = <Map<String, dynamic>>[];
    final responses = await pipeline
        .stream(
          request: AiRequest(messages: [AiMessage.user('Check weather')]),
          streamGenerate: (req) async* {
            turn++;
            if (turn == 1) {
              yield const AiResponse(
                text: '',
                thinking: 'Thinking step...',
                modelId: 'm',
                latency: Duration.zero,
              );
              yield const AiResponse(
                text: '',
                thinking: 'Thinking step...',
                modelId: 'm',
                latency: Duration.zero,
                toolCalls: [
                  ToolCall(id: 'c1', name: 'get_current_time', arguments: {}),
                ],
              );
            } else {
              yield const AiResponse(
                text: 'Current time checked.',
                modelId: 'm',
                latency: Duration.zero,
              );
            }
          },
        )
        .toList();

    for (final resp in responses) {
      final ev = resp.providerMetadata['agentic_events'];
      if (ev is List) {
        for (final item in ev) {
          if (item is Map) {
            agenticEvents.add({for (final e in item.entries) '${e.key}': e.value});
          }
        }
      }
    }
    expect(agenticEvents.map((e) => e['type']), [
      'thinking_delta',
      'tool_running',
      'tool_completed',
      'text_delta',
    ]);
    expect(agenticEvents[1]['runningStatus'], 'Checking current time');
    expect(agenticEvents[2]['completedStatus'], 'Checked current time');
  });

  test('RegisteredTool falls back to default Calling/Called status strings when unset', () {
    final tool = RegisteredTool(
      definition: const ToolDefinition(name: 'my_custom', description: 'desc'),
      execute: (_) => const {},
    );
    expect(tool.effectiveRunningStatus, 'Calling tool: my_custom');
    expect(tool.effectiveCompletedStatus, 'Called tool: my_custom');
  });

  test('ToolMentionHelper detects independent @, orders recently used abstract tools, and maps IDs/display names', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final registry = ToolRegistry();
    registerBuiltInTools(registry);
    await seedBuiltInToolsIfNeeded(db, registry);

    await db.recordToolUsage('gmail_search_read');
    await db.recordToolUsage('web_search');
    final recent = await db.recentlyUsedToolIds();
    final all = await db.allTools();
    final ordered = ToolMentionHelper.orderAbstractTools(all, recent);

    expect(ordered.any((t) => !t.isAbstract), isFalse);
    expect(ordered[0].id, 'web_search');
    expect(ordered[1].id, 'gmail_search_read');

    expect(
      ToolMentionHelper.detectActiveMention(
        const TextEditingValue(
          text: '@',
          selection: TextSelection.collapsed(offset: 1),
        ),
      )?.query,
      '',
    );
    expect(
      ToolMentionHelper.detectActiveMention(
        const TextEditingValue(
          text: 'hello @web',
          selection: TextSelection.collapsed(offset: 10),
        ),
      )?.query,
      'web',
    );
    expect(
      ToolMentionHelper.detectActiveMention(
        const TextEditingValue(
          text: 'email@web',
          selection: TextSelection.collapsed(offset: 9),
        ),
      ),
      isNull,
    );
    expect(
      ToolMentionHelper.detectActiveMention(
        const TextEditingValue(
          text: '@web ',
          selection: TextSelection.collapsed(offset: 5),
        ),
      ),
      isNull,
    );

    final canonical = ToolMentionHelper.toCanonical(
      'Check @Real-Time Web Search please',
      ordered,
    );
    expect(canonical, 'Check @web_search please');
    expect(
      ToolMentionHelper.toDisplay(canonical, ordered),
      'Check @Real-Time Web Search please',
    );
  });

  testWidgets('NormalComposer shows abstract @tool menu, selects top item on Enter, and stores @tool_id in draftText', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final registry = ToolRegistry();
    registerBuiltInTools(registry);
    await seedBuiltInToolsIfNeeded(db, registry);
    await db.recordToolUsage('web_search');

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        liveTalkProvider.overrideWith(_StubLiveTalkNotifier.new),
        chatControllerProvider.overrideWith(_StubChatController.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: NormalComposer(viewport: KrithaViewport.compact),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.enterText(field, '@');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tool-mention-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('tool-mention-item-web_search')), findsOneWidget);
    // Deterministic tools must not appear in @ menu.
    expect(find.byKey(const ValueKey('tool-mention-item-toggle_flashlight')), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tool-mention-menu')), findsNothing);
    final controller = tester.widget<TextField>(field).controller!;
    expect(controller.text, '@Real-Time Web Search ');
    expect(container.read(composerProvider).draftText, '@web_search ');
  });

  testWidgets('MessageList renders Working indicator, ActivityCard expand/collapse rules, and blue user mentions', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final registry = ToolRegistry();
    registerBuiltInTools(registry);
    await seedBuiltInToolsIfNeeded(db, registry);

    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    final activity1 = ChatActivity(
      id: 'act-1',
      isCompleted: true,
      isExpanded: false,
      items: const [
        ActivityItem(
          id: 't1',
          kind: ActivityItemKind.thinking,
          thinkingText: 'Checking **context** first',
          isCompleted: true,
        ),
        ActivityItem(
          id: 'call1',
          kind: ActivityItemKind.tool,
          toolId: 'open_url',
          runningStatus: 'Opening the URL',
          completedStatus: 'Opened the URL',
          arguments: {'url': 'https://example.com'},
          output: {'status': 'ok', 'tool_response': 'Opened https://example.com'},
          isCompleted: true,
        ),
      ],
    );

    final messages = [
      ChatMessage(
        id: 'm1',
        role: ChatRole.user,
        text: 'Open @web_search now',
        createdAt: DateTime(2026, 11, 29, 10, 0),
      ),
      ChatMessage(
        id: 'm2',
        role: ChatRole.assistant,
        text: 'Here is the result.',
        createdAt: DateTime(2026, 11, 29, 10, 1),
        segments: [
          ChatSegment.activity(activity1),
          const ChatSegment.text('Here is the result.'),
        ],
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          speechPlaybackProvider.overrideWith(_StubSpeechNotifier.new),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: MessageList(
              messages: messages,
              sending: true,
              streamingText: null,
              failure: null,
              onRetry: () {},
              scrollController: scrollController,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump();

    // User bubble translates @web_search -> @Real-Time Web Search
    expect(find.textContaining('@Real-Time Web Search', findRichText: true), findsOneWidget);

    // No fake Thinking...; shows Working indicator while awaiting reply
    expect(find.byKey(const ValueKey('working-indicator-row')), findsOneWidget);
    expect(find.text('Working'), findsOneWidget);
    expect(find.text('Thinking…'), findsNothing);

    // Activity starts collapsed by default
    expect(find.text('Worked for 0m 0s'), findsOneWidget);
    expect(find.text('Opening the URL'), findsNothing);

    // Tap activity header to expand
    await tester.tap(find.byKey(const ValueKey('activity-toggle-act-1')));
    await tester.pump();

    expect(find.text('Thought process'), findsOneWidget);
    expect(find.text('Opening the URL'), findsOneWidget);
    // Input & output are expanded by default; tap status title to collapse input
    await tester.tap(find.byKey(const ValueKey('tool-input-toggle-call1')));
    await tester.pump();
    expect(find.byKey(const ValueKey('tool-output-toggle-call1')), findsOneWidget);
  });

  test('Providers emit thinking tokens in AiResponse across Gemini, Anthropic, OAI, Mistral, OpenRouter, and LiteRT-LM', () async {
    // 1. Gemini
    final geminiClient = MockClient.streaming((req, body) async {
      final payload = jsonEncode({
        'candidates': [
          {
            'content': {
              'role': 'model',
              'parts': [
                {'text': 'Gemini thought ', 'thought': true},
                {'text': 'Gemini answer'},
              ],
            },
          },
        ],
      });
      return http.StreamedResponse(
        Stream.value(utf8.encode('data: $payload\n\n')),
        200,
      );
    });
    final gemini = GoogleGeminiProvider(
      config: const ProviderConfig(
        id: '11111111-1111-1111-1111-111111111102',
        alias: 'google-gemini',
        apiKey: 'k',
      ),
      clientFactory: () => geminiClient,
    );
    final gemEvents = await gemini
        .stream(
          AiRequest(messages: [AiMessage.user('hi')]),
          _textModel('11111111-1111-1111-1111-111111111102', 'gemini-2.5-flash'),
        )
        .toList();
    expect(gemEvents.last.thinking, 'Gemini thought ');
    expect(gemEvents.last.text, 'Gemini answer');

    // 2. Anthropic
    final anthClient = MockClient.streaming((req, body) async {
      const sse =
          'data: {"type":"content_block_start","index":0,"content_block":{"type":"thinking","thinking":""}}\n\n'
          'data: {"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"Claude thought"}}\n\n'
          'data: {"type":"content_block_stop","index":0}\n\n'
          'data: {"type":"content_block_start","index":1,"content_block":{"type":"text","text":""}}\n\n'
          'data: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"Claude answer"}}\n\n';
      return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
    });
    final anthropic = AnthropicProvider(
      config: const ProviderConfig(
        id: '11111111-1111-1111-1111-111111111103',
        alias: 'anthropic',
        apiKey: 'k',
        baseUrl: 'https://api.anthropic.com/v1',
      ),
      clientFactory: () => anthClient,
    );
    final anthEvents = await anthropic
        .stream(
          AiRequest(messages: [AiMessage.user('hi')]),
          _textModel('11111111-1111-1111-1111-111111111103', 'claude-sonnet-4'),
        )
        .toList();
    expect(anthEvents.first.thinking, 'Claude thought');
    expect(anthEvents.last.text, 'Claude answer');

    // 3. OAI-compatible
    final oaiClient = MockClient.streaming((req, body) async {
      const sse =
          'data: {"choices":[{"delta":{"reasoning_content":"OAI thought"}}]}\n\n'
          'data: {"choices":[{"delta":{"content":"OAI answer"}}]}\n\n'
          'data: [DONE]\n\n';
      return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
    });
    final oai = OaiSpecProvider(
      config: const ProviderConfig(
        id: '11111111-1111-1111-1111-111111111106',
        alias: 'openai',
        apiKey: 'k',
        baseUrl: 'https://api.openai.com/v1',
      ),
      clientFactory: () => oaiClient,
    );
    final oaiEvents = await oai
        .stream(
          AiRequest(messages: [AiMessage.user('hi')]),
          _textModel('11111111-1111-1111-1111-111111111106', 'o3-mini'),
        )
        .toList();
    expect(oaiEvents.first.thinking, 'OAI thought');
    expect(oaiEvents.last.text, 'OAI answer');

    // 4. OpenRouter
    final orClient = MockClient.streaming((req, body) async {
      const sse =
          'data: {"choices":[{"delta":{"reasoning":"OR thought"}}]}\n\n'
          'data: {"choices":[{"delta":{"content":"OR answer"}}]}\n\n'
          'data: [DONE]\n\n';
      return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
    });
    final orProvider = OpenRouterProvider(
      config: const ProviderConfig(
        id: '11111111-1111-1111-1111-111111111107',
        alias: 'openrouter',
        apiKey: 'k',
      ),
      clientFactory: () => orClient,
    );
    final orEvents = await orProvider
        .stream(
          AiRequest(messages: [AiMessage.user('hi')]),
          _textModel('11111111-1111-1111-1111-111111111107', 'deepseek/deepseek-r1'),
        )
        .toList();
    expect(orEvents.first.thinking, 'OR thought');
    expect(orEvents.last.text, 'OR answer');

    // 5. Mistral
    final misClient = MockClient.streaming((req, body) async {
      const sse =
          'data: {"id":"1","object":"chat.completion.chunk","created":1,"model":"magistral","choices":[{"index":0,"delta":{"content":[{"type":"thinking","thinking":[{"type":"text","text":"Mistral thought"}],"closed":false}]}}]}\n\n'
          'data: {"id":"1","object":"chat.completion.chunk","created":1,"model":"magistral","choices":[{"index":0,"delta":{"content":"Mistral answer"}}]}\n\n'
          'data: [DONE]\n\n';
      return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
    });
    final mistral = MistralProvider(
      config: const ProviderConfig(
        id: '11111111-1111-1111-1111-111111111105',
        alias: 'mistral',
        apiKey: 'k',
      ),
      clientFactory: () => misClient,
    );
    final misEvents = await mistral
        .stream(
          AiRequest(messages: [AiMessage.user('hi')]),
          _textModel('11111111-1111-1111-1111-111111111105', 'magistral-medium'),
        )
        .toList();
    expect(misEvents.first.thinking, 'Mistral thought');
    expect(misEvents.last.text, 'Mistral answer');

    // 6. Local LiteRT-LM channels
    final local = LiteRtLmLocalProvider(
      config: const ProviderConfig(
        id: localLitertlmProviderId,
        alias: 'local-litertlm',
      ),
      createEngine: (_) => _ChannelLiteRtEngine(),
      localModels: () async => const [],
    );
    final localEvents = await local
        .stream(
          AiRequest(messages: [AiMessage.user('hi')]),
          _textModel(localLitertlmProviderId, 'gemma-4'),
        )
        .toList();
    expect(localEvents.last.thinking, 'Step 1 Step 2');
    expect(localEvents.last.text, 'Hello');
  });

  test('SQLite persists ChatMessage.segments and custom tool running/completed statuses', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.now();

    final customTool = ToolRow(
      id: 'deploy_hook',
      displayName: 'Deploy Hook',
      description: 'Triggers deployment',
      parametersJson: '{"type":"object","properties":{}}',
      commonCommandsJson: '[]',
      isAbstract: true,
      isBuiltIn: false,
      isInternal: false,
      enabled: true,
      regexPattern: null,
      actionType: 'http_webhook',
      actionConfigJson: '{"action":"https://example.com/deploy"}',
      embeddingContentHash: null,
      runningStatus: 'Triggering deploy',
      completedStatus: 'Triggered deploy',
      priority: 0,
      createdAt: now,
      updatedAt: now,
    );
    await db.saveTool(customTool);
    final loadedTool = await db.toolById('deploy_hook');
    expect(loadedTool?.runningStatus, 'Triggering deploy');
    expect(loadedTool?.completedStatus, 'Triggered deploy');

    final msg = ChatMessage(
      id: 's1-000001-a',
      role: ChatRole.assistant,
      text: 'Mid reply\n\nFinal reply',
      createdAt: now,
      segments: [
        const ChatSegment.activity(
          ChatActivity(
            id: 'a1',
            isCompleted: true,
            spicyLine: 'Combobulating the neural spaghetti',
            items: [
              ActivityItem(
                id: 'i1',
                kind: ActivityItemKind.thinking,
                thinkingText: 'First thought',
                isCompleted: true,
              ),
              ActivityItem(
                id: 'i2',
                kind: ActivityItemKind.tool,
                toolId: 'deploy_hook',
                runningStatus: 'Triggering deploy',
                completedStatus: 'Triggered deploy',
                arguments: {'env': 'prod'},
                output: {'status': 'ok', 'tool_response': 'Deployed'},
                isCompleted: true,
              ),
            ],
          ),
        ),
        const ChatSegment.text('Mid reply'),
        const ChatSegment.activity(
          ChatActivity(
            id: 'a2',
            isCompleted: true,
            items: [
              ActivityItem(
                id: 'i3',
                kind: ActivityItemKind.thinking,
                thinkingText: 'Second thought',
                isCompleted: true,
              ),
            ],
          ),
        ),
        const ChatSegment.text('Final reply'),
      ],
    );
    await db.saveMessage(msg, sessionId: 's1');
    final reloaded = await db.messagesForSession('s1');
    expect(reloaded.single.segments.length, 4);
    expect(reloaded.single.segments[0].kind, ChatSegmentKind.activity);
    expect(reloaded.single.segments[0].activity!.items.length, 2);
    expect(reloaded.single.segments[1].text, 'Mid reply');
    expect(reloaded.single.segments[2].kind, ChatSegmentKind.activity);
    expect(reloaded.single.segments[3].text, 'Final reply');
  });

  testWidgets(
    'MessageList preserves streamingSegments activities when sending is false and failure occurs',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      const preserved = ChatActivity(
        id: 'act-fail-1',
        isCompleted: true,
        items: [
          ActivityItem(
            id: 'call-fail-1',
            kind: ActivityItemKind.tool,
            callId: 'c1',
            toolId: 'search_tools',
            runningStatus: 'Searching tools',
            completedStatus: 'Searched tools',
            arguments: {'query': 'alarm'},
            output: {'tools': []},
            isCompleted: true,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            speechPlaybackProvider.overrideWith(_StubSpeechNotifier.new),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: MessageList(
                messages: [
                  ChatMessage(
                    id: 'u1',
                    role: ChatRole.user,
                    text: 'Set an alarm',
                    createdAt: DateTime(2026, 11, 30, 0, 10),
                  ),
                ],
                sending: false,
                streamingText: null,
                streamingSegments: const [ChatSegment.activity(preserved)],
                failure: const ChatFailure(
                  sessionId: 's1',
                  message: 'The selected model could not answer. Try again.',
                  retryable: true,
                ),
                onRetry: () {},
                scrollController: scrollController,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('activity-toggle-act-fail-1')), findsOneWidget);
      expect(find.textContaining('Used Search Tools', findRichText: true), findsOneWidget);
      expect(find.byKey(const ValueKey('reply-failure')), findsOneWidget);
    },
  );

  test('ToolExecutionPipeline search_tools falls back when embedder throws', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final registry = ToolRegistry();
    registry.register(
      RegisteredTool(
        definition: const ToolDefinition(
          name: 'weather_lookup',
          description: 'Get the current weather forecast for a city.',
        ),
        tier: ToolTier.abstractTool,
        displayName: 'Weather Lookup',
        execute: (call) => {'tool_response': 'Sunny in ${call.arguments['city']}'},
      ),
    );

    final vectorStore = ToolVectorStore(db, dimensions: 2);
    await vectorStore.upsertEmbedding(
      'weather_lookup',
      Float32List.fromList([1.0, 0.0]),
    );
    final embeddingService = ToolEmbeddingService(
      db: db,
      vectorStore: vectorStore,
      embedder: _ThrowingEmbedder(),
    );

    final pipeline = ToolExecutionPipeline(
      registry: registry,
      embeddingService: embeddingService,
    );

    var turn = 0;
    final events = await pipeline
        .stream(
          request: AiRequest(
            messages: [AiMessage.user('Check weather in Paris')],
          ),
          streamGenerate: (req) async* {
            turn++;
            if (turn == 1) {
              yield const AiResponse(
                text: '',
                modelId: 'm',
                latency: Duration.zero,
                toolCalls: [
                  ToolCall(
                    id: 'call_search',
                    name: searchToolsName,
                    arguments: {'query': 'weather'},
                  ),
                ],
              );
            } else {
              // weather_lookup should have been unlocked by keyword/registry fallback.
              expect(
                req.tools.any((t) => t.name == 'weather_lookup'),
                isTrue,
              );
              yield const AiResponse(
                text: 'Found weather tool.',
                modelId: 'm',
                latency: Duration.zero,
              );
            }
          },
        )
        .toList();

    expect(turn, 2);
    expect(events.last.text, 'Found weather tool.');
  });

  test('ToolRegistry.execute marks permission_denied and unavailable as isError', () async {
    final registry = ToolRegistry();
    registry.register(
      RegisteredTool(
        definition: const ToolDefinition(
          name: 'perm_tool',
          description: 'Needs permission',
        ),
        execute: (_) => const {
          'status': 'permission_denied',
          'tool_response': 'Please allow Camera permission',
        },
      ),
    );
    final res = await registry.execute(
      const ToolCall(id: 'c1', name: 'perm_tool', arguments: {}),
    );
    expect(res.isError, isTrue);
  });
}

class _ThrowingEmbedder implements TextEmbedder {
  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Float32List> embed(String text) async {
    throw PlatformException(code: 'EMBED_ERR', message: 'native failure');
  }
}
