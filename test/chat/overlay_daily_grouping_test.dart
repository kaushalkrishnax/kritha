import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kritha/core/providers.dart';
import 'package:kritha/data/app_database.dart';
import 'package:kritha/features/chat/chat_controller.dart';
import 'package:kritha/features/intelligence/intelligence_engine.dart';
import 'package:kritha/features/intelligence/models/ai_request.dart';
import 'package:kritha/features/intelligence/models/ai_response.dart';
import 'package:kritha/features/intelligence/models/task_registry.dart';
import 'package:kritha/features/intelligence/providers/provider_registry.dart';
import 'package:kritha/features/intelligence/providers/providers.dart';
import 'package:kritha/features/intelligence/tools/catalog/builtin_tools.dart';
import 'package:kritha/features/intelligence/tools/tool_execution_pipeline.dart';
import 'package:kritha/features/intelligence/tools/tool_registry.dart';
import 'package:kritha/features/models/active/active_models.dart';
import 'package:kritha/features/models/catalogue/catalogue_model.dart';
import 'package:kritha/features/models/model_record_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeActiveModelsController extends ActiveModelsController {
  @override
  Future<ActiveModelsState> build() async => ActiveModelsState(
    config: const ActiveModelConfig(
      singleModels: {ModelCapability.text: 'fake-model'},
    ),
    assignments: {
      ModelCapability.text: ActiveModelAssignment(
        capability: ModelCapability.text,
        modelId: 'fake-model',
        displayName: 'Fake Model',
        activatedAt: DateTime(2026),
        enabledTaskIds: [AiTaskId.textGeneration.id],
      ),
    },
    recents: const [],
    recentRefs: const [],
    models: const {},
    tags: const {},
    artifactFiles: const {},
  );
}

class _FakeEngine extends IntelligenceEngine {
  _FakeEngine({
    required super.modelRepository,
    required super.registry,
    required super.documentsPath,
    required ToolExecutionPipeline pipeline,
  }) : _pipeline = pipeline,
       super(toolPipeline: pipeline);

  final ToolExecutionPipeline _pipeline;
  int llmCalls = 0;

  @override
  Stream<AiResponse> stream(AiRequest request) {
    return _pipeline.stream(
      request: request,
      streamGenerate: (_) async* {
        llmCalls++;
        yield const AiResponse(
          text: 'LLM fallback reply',
          modelId: 'fake-model',
          latency: Duration.zero,
        );
      },
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('same-day deterministic overlay commands group into one daily Drift session', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final registry = ToolRegistry();
    registerBuiltInTools(registry);
    final pipeline = ToolExecutionPipeline(registry: registry);

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        toolRegistryProvider.overrideWithValue(registry),
        toolExecutionPipelineProvider.overrideWithValue(pipeline),
        activeModelsProvider.overrideWith(_FakeActiveModelsController.new),
        intelligenceEngineProvider.overrideWith((ref) {
          return _FakeEngine(
            modelRepository: ref.watch(modelRepositoryProvider),
            registry: ProviderRegistry(),
            documentsPath: Future.value('/tmp'),
            pipeline: pipeline,
          );
        }),
      ],
    );
    addTearDown(container.dispose);

    await container.read(chatControllerProvider.future);
    final engine = container.read(intelligenceEngineProvider) as _FakeEngine;
    final controller = container.read(chatControllerProvider.notifier);

    await controller.send('flip a coin', fromOverlay: true);
    await controller.send('what time is it', fromOverlay: true);

    expect(engine.llmCalls, 0);

    final todayId = ChatController.dailyDeterministicSessionId(DateTime.now());
    final sessions = await db.allSessions();
    final dailySessions = sessions.where((s) => s.id == todayId).toList();
    expect(dailySessions.length, 1);

    final messages = await db.messagesForSession(todayId);
    expect(messages.length, 4);
    expect(messages[0].text, 'flip a coin');
    expect(messages[2].text, 'what time is it');

    await controller.send('explain quantum entanglement briefly', fromOverlay: true);

    final dailyAfterLlm = await db.messagesForSession(todayId);
    expect(dailyAfterLlm.length, 4);
  });
}
