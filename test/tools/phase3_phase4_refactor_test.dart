import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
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
import 'package:kritha/features/intelligence/providers/local/embedding_gemma_runtime.dart';
import 'package:kritha/features/intelligence/providers/providers.dart';
import 'package:kritha/features/intelligence/tools/catalog/builtin_tools.dart';
import 'package:kritha/features/intelligence/tools/device_tool_executor.dart';
import 'package:kritha/features/intelligence/tools/tool_embedding_service.dart';
import 'package:kritha/features/intelligence/tools/tool_registry.dart';
import 'package:kritha/features/intelligence/tools/tool_seed_catalog.dart';
import 'package:kritha/features/intelligence/tools/tool_vector_store.dart';
import 'package:kritha/features/models/active/active_models.dart';
import 'package:kritha/features/models/provider_models_content.dart';
import 'package:kritha/features/models/setup/model_artifact_storage.dart';
import 'package:kritha/features/providers/provider_stores.dart';
import 'package:kritha/features/settings/local_assistant_setup_controller.dart';
import 'package:kritha/features/settings/local_assistant_setup_screen.dart';
import 'package:kritha/features/tools/tools_management_screen.dart';
import 'package:kritha/models/model_record.dart';
import 'package:kritha/services/download_manager.dart';
import 'package:kritha/services/download_notifications.dart';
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

      // Collapsed card hides Built-in tag, lock icon, and delete button.
      expect(find.text('Built-in'), findsNothing);
      expect(find.byIcon(Icons.lock_outline), findsNothing);
      expect(
        find.byKey(const ValueKey('delete-tool-toggle_flashlight')),
        findsNothing,
      );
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
    'LocalAssistantSetupScreen renders EmbeddingGemma toggle OFF and disabled before download, interactive after download',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final tempDir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('kritha_embed_test_'),
      ))!;
      await tester.runAsync(() => db.useEmbeddingBeforeRegex());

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

      expect(
        find.text('Enable for slower, more accurate tool calling'),
        findsOneWidget,
      );
      expect(find.textContaining('regex'), findsNothing);

      final disabledSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('use-embedding-before-regex-switch')),
      );
      expect(disabledSwitch.value, isFalse);
      expect(disabledSwitch.onChanged, isNull);

      final paths = resolveEmbeddingGemmaPaths(tempDir.path);
      final modelFile = File(paths.modelPath);
      final tokenizerFile = File(paths.tokenizerPath);
      await tester.runAsync(() async {
        await modelFile.parent.create(recursive: true);
        await modelFile.writeAsBytes([1, 2, 3, 4]);
        await tokenizerFile.writeAsBytes([5, 6, 7, 8]);
      });

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('installed-scope'),
          overrides: [
            databaseProvider.overrideWithValue(db),
            documentsPathProvider.overrideWith((_) async => tempDir.path),
          ],
          child: const MaterialApp(
            home: LocalAssistantSetupScreen(),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.textContaining('Installed').evaluate().isNotEmpty) break;
      }

      final enabledSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('use-embedding-before-regex-switch')),
      );
      expect(enabledSwitch.value, isFalse);
      expect(enabledSwitch.onChanged, isNotNull);

      await tester.tap(
        find.byKey(const ValueKey('use-embedding-before-regex-switch')),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      final useEmbedding = await tester.runAsync(
        () => db.useEmbeddingBeforeRegex(),
      );
      expect(useEmbedding, isTrue);
      await tester.runAsync(() async {
        await db.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
    },
  );

  test(
    'EmbeddingGemma bucket URLs, SentencePiece tokenizer, and TFLite runtime produce normalized Float32List',
    () async {
      expect(embeddingGemmaModelUrl, isNot(contains('/resolve/main/')));
      expect(embeddingGemmaTokenizerUrl, isNot(contains('/resolve/main/')));
      expect(
        embeddingGemmaModelUrl,
        'https://huggingface.co/buckets/kaushalkrishnax/embeddinggemma-300m-bucket/resolve/embeddinggemma-300M_seq512_mixed-precision.tflite',
      );
      expect(
        embeddingGemmaTokenizerUrl,
        'https://huggingface.co/buckets/kaushalkrishnax/embeddinggemma-300m-bucket/resolve/sentencepiece.model',
      );

      final protoBytes = _buildTestSentencePieceModel([
        (piece: '<unk>', score: 0.0, type: 2),
        (piece: '<s>', score: 0.0, type: 3),
        (piece: '</s>', score: 0.0, type: 4),
        (piece: '\u2581turn', score: -1.0, type: 1),
        (piece: '\u2581on', score: -1.0, type: 1),
        (piece: '\u2581torch', score: -1.0, type: 1),
      ]);

      final tempDir = await Directory.systemTemp.createTemp('kritha_sp_test_');
      addTearDown(() => tempDir.delete(recursive: true));
      final paths = resolveEmbeddingGemmaPaths(tempDir.path);

      final runtime = EmbeddingGemmaRuntime(
        dimensions: 4,
        onRunInference: (modelPath, inputIds, attentionMask) async {
          expect(modelPath, paths.modelPath);
          expect(inputIds.length, 512);
          expect(attentionMask.length, 512);
          // <s> + 3 tokens + </s>
          expect(inputIds.sublist(0, 5), [1, 3, 4, 5, 2]);
          expect(attentionMask.sublist(0, 6), [1, 1, 1, 1, 1, 0]);
          return Float32List.fromList([3.0, 4.0, 0.0, 0.0]);
        },
      );

      final embedder = EmbeddingGemmaTextEmbedder(
        resolveModelPath: () async => paths.modelPath,
        resolveTokenizerPath: () async => paths.tokenizerPath,
        dimensions: 4,
        runtime: runtime,
      );

      expect(await embedder.isAvailable(), isFalse);
      await File(paths.modelPath).parent.create(recursive: true);
      await File(paths.modelPath).writeAsBytes([1, 2, 3]);
      expect(await embedder.isAvailable(), isFalse);
      await File(paths.tokenizerPath).writeAsBytes(protoBytes);
      expect(await embedder.isAvailable(), isTrue);

      final vec = await embedder.embed('turn on torch');
      expect(vec.length, 4);
      final norm = math.sqrt(vec.fold<double>(0.0, (s, v) => s + v * v));
      expect(norm, closeTo(1.0, 1e-5));
      expect(vec[0], closeTo(0.6, 1e-5));
      expect(vec[1], closeTo(0.8, 1e-5));
    },
  );

  test(
    'KrithaDownloadManager downloads multi-file batches with notifications',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('kritha_dl_mgr_');
      addTearDown(() => tempDir.delete(recursive: true));

      final shown = <DownloadNotification>[];
      final cancelled = <DownloadNotification>[];
      final coordinator = DownloadNotificationCoordinator(
        _RecordingNotificationPlatform(shown: shown, cancelled: cancelled),
      );
      final dio = Dio()..httpClientAdapter = _FakeStreamAdapter();
      final manager = KrithaDownloadManager(
        notifications: coordinator,
        dio: dio,
      );
      addTearDown(manager.dispose);

      var completedCallbackRan = false;
      final fileA = '${tempDir.path}/a.bin';
      final fileB = '${tempDir.path}/b.bin';

      await manager.enqueueFiles(
        id: 'test-batch',
        title: 'EmbeddingGemma',
        subtitle: 'a.bin + b.bin',
        files: [
          DownloadFileSpec(
            url: 'https://example.test/a.bin',
            destinationPath: fileA,
          ),
          DownloadFileSpec(
            url: 'https://example.test/b.bin',
            destinationPath: fileB,
          ),
        ],
        onCompleted: () async {
          completedCallbackRan = true;
        },
      );

      expect(completedCallbackRan, isTrue);
      expect(await File(fileA).readAsString(), 'alpha-model-bytes');
      expect(await File(fileB).readAsString(), 'beta-tokenizer-bytes');
      expect(shown, isNotEmpty);
      expect(cancelled, isNotEmpty);
      expect(
        manager.snapshotFor('test-batch')?.status,
        DownloadTaskStatus.completed,
      );
    },
  );

  test(
    'DeviceToolExecutor reports honest MissingPluginException errors instead of stubs and executes Dart tools',
    () async {
      final torchMissing = await DeviceToolExecutor.executeNative(
        'toggle_flashlight',
        const {'state': 'on'},
      );
      expect(torchMissing['status'], 'error');
      expect(
        '${torchMissing['tool_response']}'.toLowerCase(),
        contains('missing plugin'),
      );

      final formattedOn = ToolResponseFormatter.format(
        'toggle_flashlight',
        const {'state': 'on'},
        const {'status': 'ok', 'state': 'on'},
      );
      expect(formattedOn, 'Turned on Torch');

      final coin = await DeviceToolExecutor.executeNative('flip_coin', const {});
      expect(coin['status'], 'ok');
      expect('${coin['tool_response']}', startsWith('Coin landed on '));
    },
  );

  testWidgets(
    'LocalAssistantSetupScreen completes download and tool indexing after widget unmounts mid-download',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final tempDir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('kritha_unmount_dl_'),
      ))!;
      await tester.runAsync(() async {
        final registry = ToolRegistry();
        registerBuiltInTools(registry);
        await seedBuiltInToolsIfNeeded(db, registry);
      });

      final firstChunkGate = Completer<void>();
      final adapter = _GatedStreamAdapter(gate: firstChunkGate);
      final dio = Dio()..httpClientAdapter = adapter;
      final shownNotifications = <DownloadNotification>[];
      final coordinator = DownloadNotificationCoordinator(
        _RecordingNotificationPlatform(
          shown: shownNotifications,
          cancelled: [],
        ),
      );
      final manager = KrithaDownloadManager(
        notifications: coordinator,
        dio: dio,
      );
      final vectorStore = ToolVectorStore(db, dimensions: 4);
      var embedCalls = 0;
      final embedService = ToolEmbeddingService(
        db: db,
        vectorStore: vectorStore,
        embedder: EmbeddingGemmaTextEmbedder(
          resolveModelPath: () async =>
              resolveEmbeddingGemmaPaths(tempDir.path).modelPath,
          resolveTokenizerPath: () async =>
              resolveEmbeddingGemmaPaths(tempDir.path).tokenizerPath,
          dimensions: 4,
          onEmbed: (_, _) async {
            embedCalls++;
            return Float32List.fromList([1, 0, 0, 0]);
          },
        ),
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          documentsPathProvider.overrideWith((_) async => tempDir.path),
          downloadManagerProvider.overrideWithValue(manager),
          toolEmbeddingServiceProvider.overrideWithValue(embedService),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LocalAssistantSetupScreen()),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.text('Download').evaluate().isNotEmpty) break;
      }
      expect(find.text('Download'), findsOneWidget);

      await tester.tap(find.text('Download'));
      await tester.pump();

      // Unmount LocalAssistantSetupScreen while download is still gated.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SizedBox.shrink()),
        ),
      );
      await tester.pump();

      // Release the gated download stream after widget unmount.
      firstChunkGate.complete();
      for (var i = 0; i < 150; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
        final snap = manager.snapshotFor(lockedEmbeddingGemmaModelId);
        final indexed = await tester.runAsync(() => vectorStore.indexedToolIds());
        if (snap != null && !snap.isActive && (indexed?.length ?? 0) >= 70) {
          break;
        }
      }

      final savedArtifacts = await tester.runAsync(
        () => db.artifactsForModel(lockedEmbeddingGemmaModelId),
      );
      final indexedIds = await tester.runAsync(
        () => vectorStore.indexedToolIds(),
      );
      final paths = resolveEmbeddingGemmaPaths(tempDir.path);
      final setupErr = container.read(localAssistantSetupProvider).error;
      final dlSnap = manager.snapshotFor(lockedEmbeddingGemmaModelId);
      expect(setupErr, isNull, reason: 'setup error: $setupErr, dl: ${dlSnap?.status} ${dlSnap?.error}');
      expect(
        dlSnap?.status,
        DownloadTaskStatus.completed,
        reason:
            'status=${dlSnap?.status} rec=${dlSnap?.receivedBytes} tot=${dlSnap?.totalBytes} err=${dlSnap?.error} fetches=${adapter.fetchCalls} shown=${shownNotifications.length}',
      );
      expect(savedArtifacts?.length, 2);
      expect(
        indexedIds,
        isNotEmpty,
        reason: 'embedCalls=$embedCalls',
      );
      expect(File(paths.modelPath).existsSync(), isTrue);
      expect(File(paths.tokenizerPath).existsSync(), isTrue);

      await tester.runAsync(() async {
        container.dispose();
        await manager.dispose();
        await db.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
    },
  );
}

class _GatedStreamAdapter implements HttpClientAdapter {
  _GatedStreamAdapter({required this.gate});

  final Completer<void> gate;
  int fetchCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    fetchCalls++;
    await gate.future;
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    return ResponseBody(
      Stream<Uint8List>.value(bytes),
      200,
      headers: {
        Headers.contentLengthHeader: ['${bytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeStreamAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final text = options.uri.path == '/a.bin'
        ? 'alpha-model-bytes'
        : 'beta-tokenizer-bytes';
    final bytes = Uint8List.fromList(utf8.encode(text));
    return ResponseBody(
      Stream<Uint8List>.value(bytes),
      200,
      headers: {
        Headers.contentLengthHeader: ['${bytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _RecordingNotificationPlatform implements DownloadNotificationPlatform {
  _RecordingNotificationPlatform({
    required this.shown,
    required this.cancelled,
  });

  final List<DownloadNotification> shown;
  final List<DownloadNotification> cancelled;

  @override
  Future<void> initialize(DownloadNotificationActionHandler onAction) async {}

  @override
  Future<void> show(DownloadNotification notification) async {
    shown.add(notification);
  }

  @override
  Future<void> cancel(DownloadNotification notification) async {
    cancelled.add(notification);
  }
}

Uint8List _buildTestSentencePieceModel(
  List<({String piece, double score, int type})> entries,
) {
  final out = BytesBuilder();
  for (final entry in entries) {
    final pieceMsg = BytesBuilder();
    final strBytes = utf8.encode(entry.piece);
    pieceMsg.addByte((1 << 3) | 2);
    pieceMsg.add(_encodeVarint(strBytes.length));
    pieceMsg.add(strBytes);
    final scoreBytes = ByteData(4)..setFloat32(0, entry.score, Endian.little);
    pieceMsg.addByte((2 << 3) | 5);
    pieceMsg.add(scoreBytes.buffer.asUint8List());
    pieceMsg.addByte((3 << 3) | 0);
    pieceMsg.add(_encodeVarint(entry.type));
    final msgBytes = pieceMsg.toBytes();
    out.addByte((1 << 3) | 2);
    out.add(_encodeVarint(msgBytes.length));
    out.add(msgBytes);
  }
  return out.toBytes();
}

List<int> _encodeVarint(int value) {
  var v = value;
  final bytes = <int>[];
  while (v >= 0x80) {
    bytes.add((v & 0x7F) | 0x80);
    v >>= 7;
  }
  bytes.add(v);
  return bytes;
}
