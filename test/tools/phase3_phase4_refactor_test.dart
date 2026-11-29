import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kritha/core/providers.dart';
import 'package:kritha/core/storage/secure_storage_service.dart';
import 'package:kritha/data/app_database.dart';
import 'package:kritha/features/chat/live_talk_controller.dart';
import 'package:kritha/features/chat/widgets/chat_sidebar.dart';
import 'package:kritha/features/chat/widgets/composer/chat_composer.dart';
import 'package:kritha/features/intelligence/models/task_registry.dart';
import 'package:kritha/features/intelligence/providers/providers.dart';
import 'package:kritha/features/intelligence/tools/tool_embedding_service.dart';
import 'package:kritha/features/intelligence/tools/tool_vector_store.dart';
import 'package:kritha/features/models/active/active_models.dart';
import 'package:kritha/features/models/provider_models_content.dart';
import 'package:kritha/features/models/setup/model_artifact_storage.dart';
import 'package:kritha/features/providers/provider_stores.dart';
import 'package:kritha/features/settings/local_assistant_setup_screen.dart';
import 'package:kritha/features/tools/tools_management_screen.dart';
import 'package:kritha/models/model_record.dart';
import 'package:kritha/services/runtime_probe.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_workspace.dart';

class _MissingEmbedder implements TextEmbedder {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<Float32List> embed(String text) async => Float32List(8);
}

class _StubLiveTalkNotifier extends LiveTalkNotifier {
  @override
  LiveTalkState build() => const LiveTalkState();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'first-time tool use shows bottom token-cost card once when EmbeddingGemma is not downloaded',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          liveTalkProvider.overrideWith(_StubLiveTalkNotifier.new),
          toolEmbeddingServiceProvider.overrideWithValue(
            ToolEmbeddingService(
              db: db,
              vectorStore: ToolVectorStore(db, dimensions: 8),
              embedder: _MissingEmbedder(),
            ),
          ),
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
                child: ChatComposer(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tool-embedding-tip-card')),
        findsNothing,
      );

      await container
          .read(toolEmbeddingTipVisibleProvider.notifier)
          .notifyToolInvoked();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tool-embedding-tip-card')),
        findsOneWidget,
      );
      expect(find.text('Local Assistant Setup'), findsOneWidget);
      expect(await db.toolEmbeddingTipShown(), isTrue);

      await tester.tap(find.byKey(const ValueKey('dismiss-tool-embedding-tip')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tool-embedding-tip-card')),
        findsNothing,
      );

      await container
          .read(toolEmbeddingTipVisibleProvider.notifier)
          .notifyToolInvoked();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('tool-embedding-tip-card')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Tools item appears in Sidebar and ToolsManagementScreen renders locked built-in controls',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: Scaffold(
              body: ChatSidebar(
                onNewChat: () {},
                onSettings: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tools'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const MaterialApp(home: ToolsManagementScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'toggle_flashlight');
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.lock_outline), findsWidgets);
      final deleteBtn = tester.widget<IconButton>(
        find.byKey(const ValueKey('delete-tool-toggle_flashlight')),
      );
      expect(deleteBtn.onPressed, isNull);
    },
  );

  testWidgets(
    'Provider Models renders system-locked model with disabled controls and allows direct editing without variants',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.seedDefaultProviders();
      final now = DateTime.now();

      await db.saveModelRecord(
        ModelRecord(
          id: lockedEmbeddingGemmaModelId,
          providerId: localLitertlmProviderId,
          externalModelId: embeddingGemmaModelId,
          displayName: 'EmbeddingGemma',
          isSystemLocked: true,
          tasks: const [
            TaskDeclaration(
              task: AiTaskId.embeddings,
              confidence: TaskMetadataConfidence.explicit,
              source: TaskMetadataSource.manual,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      );

      await db.saveModelRecord(
        ModelRecord(
          id: 'local-gemma-1',
          providerId: localLitertlmProviderId,
          externalModelId: 'google/gemma-3-1b',
          displayName: 'Gemma 3 1B',
          tasks: const [
            TaskDeclaration(
              task: AiTaskId.textGeneration,
              confidence: TaskMetadataConfidence.explicit,
              source: TaskMetadataSource.manual,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            documentsPathProvider.overrideWith((_) async => '/tmp/kritha_docs'),
            secureStorageServiceProvider.overrideWithValue(
              InMemorySecureStorageService(),
            ),
            activeModelStoreProvider.overrideWithValue(
              InMemoryActiveModelStore(),
            ),
            recentModelStoreProvider.overrideWithValue(
              InMemoryRecentModelStore(),
            ),
            providerSettingsStoreProvider.overrideWithValue(
              InMemoryProviderSettingsStore(),
            ),
            providerCredentialStoreProvider.overrideWithValue(
              InMemoryProviderCredentialStore(),
            ),
            providerUsageStoreProvider.overrideWithValue(
              InMemoryProviderUsageStore(),
            ),
            runtimeStatusProvider.overrideWith(
              (_) async => const RuntimeStatus(
                liteRtLmReady: true,
                sherpaVersion: 'test',
                onnxRuntimeVersion: 'test',
                sqliteVersion: 'test',
                secureStorageReady: true,
                preferencesReady: true,
                microphone: 'granted',
                recorderReady: true,
                audioPlayerReady: true,
                dioBaseUrl: '',
                documentsPath: '/tmp/kritha_docs',
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ProviderModelsContent()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Layer 2'), findsNothing);
      expect(find.textContaining('variant'), findsNothing);

      await tester.tap(find.text('EmbeddingGemma'));
      await tester.pumpAndSettle();

      final lockedDelete = tester.widget<ButtonStyleButton>(
        find.byKey(const ValueKey('delete-model-$lockedEmbeddingGemmaModelId')),
      );
      expect(lockedDelete.onPressed, isNull);
      expect(find.byIcon(Icons.lock_outline), findsWidgets);

      await tester.tap(find.text('Gemma 3 1B'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('save-model-local-gemma-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('manage-setup-local-gemma-1')),
        findsOneWidget,
      );

      final storagePath = FileModelArtifactStorage.rootFor(
        documentsPath: '/tmp/kritha_docs',
        modelId: 'google/gemma-3-1b',
      );
      expect(storagePath, endsWith('google_gemma-3-1b/default'));
    },
  );

  testWidgets(
    'LocalAssistantSetupScreen renders EmbeddingGemma toggle ON and disabled before download, interactive after download',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final tempDir = await Directory.systemTemp.createTemp('kritha_embed_test_');
      addTearDown(() => tempDir.delete(recursive: true));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            documentsPathProvider.overrideWith((_) async => tempDir.path),
          ],
          child: const MaterialApp(home: LocalAssistantSetupScreen()),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();

      final disabledSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('use-embedding-before-regex-switch')),
      );
      expect(disabledSwitch.value, isTrue);
      expect(disabledSwitch.onChanged, isNull);

      final sanitized = embeddingGemmaModelId.replaceAll(
        RegExp(r'[^a-zA-Z0-9._-]'),
        '_',
      );
      final bundle = File(
        '${tempDir.path}/models/$sanitized/default/$embeddingGemmaFileName',
      );
      await tester.runAsync(() async {
        await bundle.parent.create(recursive: true);
        await bundle.writeAsBytes([1, 2, 3, 4]);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            documentsPathProvider.overrideWith((_) async => tempDir.path),
          ],
          child: const MaterialApp(
            key: ValueKey('installed-setup'),
            home: LocalAssistantSetupScreen(),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();

      final enabledSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('use-embedding-before-regex-switch')),
      );
      expect(enabledSwitch.value, isTrue);
      expect(enabledSwitch.onChanged, isNotNull);

      await tester.tap(
        find.byKey(const ValueKey('use-embedding-before-regex-switch')),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      final useEmbedding = await tester.runAsync(
        () => db.useEmbeddingBeforeRegex(),
      );
      expect(useEmbedding, isFalse);
    },
  );
}
