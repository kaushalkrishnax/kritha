import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/app_database.dart';
import '../../models/model_record.dart';
import '../../services/download_manager.dart';
import '../intelligence/models/task_registry.dart';
import '../intelligence/providers/providers.dart';
import '../intelligence/tools/tool_embedding_service.dart';
import '../models/active/active_models.dart';
import '../models/model_record_store.dart';

class LocalAssistantSetupState {
  const LocalAssistantSetupState({
    this.loading = true,
    this.useEmbeddingBeforeRegex = false,
    this.installedPath,
    this.fileSizeBytes,
    this.error,
  });

  final bool loading;
  final bool useEmbeddingBeforeRegex;
  final String? installedPath;
  final int? fileSizeBytes;
  final String? error;

  bool get isInstalled => installedPath != null;

  LocalAssistantSetupState copyWith({
    bool? loading,
    bool? useEmbeddingBeforeRegex,
    String? installedPath,
    bool clearInstalledPath = false,
    int? fileSizeBytes,
    bool clearFileSizeBytes = false,
    String? error,
    bool clearError = false,
  }) {
    return LocalAssistantSetupState(
      loading: loading ?? this.loading,
      useEmbeddingBeforeRegex:
          useEmbeddingBeforeRegex ?? this.useEmbeddingBeforeRegex,
      installedPath: clearInstalledPath
          ? null
          : (installedPath ?? this.installedPath),
      fileSizeBytes: clearFileSizeBytes
          ? null
          : (fileSizeBytes ?? this.fileSizeBytes),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// Long-lived (non-autoDispose) controller owning the EmbeddingGemma download,
// Drift registration, and background sqlite-vec indexing lifecycle.
class LocalAssistantSetupController
    extends Notifier<LocalAssistantSetupState> {
  static const int expectedModelBytes = 179 * 1024 * 1024;
  static const int expectedTokenizerBytes = 4907335;

  @override
  LocalAssistantSetupState build() {
    ref.keepAlive();
    unawaited(refreshStatus(showLoading: false));
    return const LocalAssistantSetupState();
  }

  Future<({String directory, String modelPath, String tokenizerPath})>
  _targetPaths() async {
    final docs = await ref.read(documentsPathProvider);
    return resolveEmbeddingGemmaPaths(docs);
  }

  Future<void> refreshStatus({bool showLoading = true}) async {
    if (!ref.mounted) return;
    if (showLoading) {
      state = state.copyWith(loading: true);
    }
    try {
      final paths = await _targetPaths();
      final modelFile = File(paths.modelPath);
      final tokenizerFile = File(paths.tokenizerPath);
      final installed =
          await modelFile.exists() && await tokenizerFile.exists();
      final size = installed
          ? await modelFile.length() + await tokenizerFile.length()
          : null;
      final useEmbeddingBeforeRegex = await ref
          .read(databaseProvider)
          .useEmbeddingBeforeRegex();
      if (!ref.mounted) return;
      state = state.copyWith(
        loading: false,
        installedPath: installed ? paths.modelPath : null,
        clearInstalledPath: !installed,
        fileSizeBytes: size,
        clearFileSizeBytes: !installed,
        useEmbeddingBeforeRegex: useEmbeddingBeforeRegex,
      );
      if (installed && ref.mounted) {
        unawaited(
          ref
              .read(toolEmbeddingServiceProvider)
              .syncStaleOrMissingTools()
              .catchError((Object _) => 0),
        );
      }
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        loading: false,
        error: 'Status check failed: ${KrithaDownloadManager.formatError(error)}',
      );
    }
  }

  Future<void> setUseEmbeddingBeforeRegex(bool value) async {
    state = state.copyWith(useEmbeddingBeforeRegex: value);
    await ref.read(databaseProvider).setUseEmbeddingBeforeRegex(value);
  }

  Future<void> downloadAndInstall() async {
    final manager = ref.read(downloadManagerProvider);
    final existing = manager.snapshotFor(lockedEmbeddingGemmaModelId);
    if (existing != null && existing.isActive) return;

    state = state.copyWith(clearError: true);
    try {
      final paths = await _targetPaths();
      final modelFile = File(paths.modelPath);
      final tokenizerFile = File(paths.tokenizerPath);

      await manager.enqueueFiles(
        id: lockedEmbeddingGemmaModelId,
        title: 'EmbeddingGemma',
        subtitle: '$embeddingGemmaFileName + $embeddingGemmaTokenizerFileName',
        files: [
          DownloadFileSpec(
            url: embeddingGemmaModelUrl,
            destinationPath: paths.modelPath,
            expectedBytes: expectedModelBytes,
          ),
          DownloadFileSpec(
            url: embeddingGemmaTokenizerUrl,
            destinationPath: paths.tokenizerPath,
            expectedBytes: expectedTokenizerBytes,
          ),
        ],
        onCompleted: () async {
          final now = DateTime.now();
          final modelSize = await modelFile.length();
          final tokenizerSize = await tokenizerFile.length();
          final repository = ref.read(modelRepositoryProvider);
          await repository.saveModel(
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
              metadata: const {
                'system_locked': true,
                'repositoryId': embeddingGemmaModelId,
              },
              createdAt: now,
              updatedAt: now,
            ),
            artifacts: [
              ModelArtifactRecord(
                id: '$lockedEmbeddingGemmaModelId::weights',
                modelId: lockedEmbeddingGemmaModelId,
                externalPath: embeddingGemmaModelUrl,
                kind: 'weights',
                sourceType: 'repository',
                targetPath: paths.modelPath,
                format: 'tflite',
                sizeBytes: modelSize,
                enabled: true,
                createdAt: now,
                updatedAt: now,
              ),
              ModelArtifactRecord(
                id: '$lockedEmbeddingGemmaModelId::tokenizer',
                modelId: lockedEmbeddingGemmaModelId,
                externalPath: embeddingGemmaTokenizerUrl,
                kind: 'tokenizer',
                sourceType: 'repository',
                targetPath: paths.tokenizerPath,
                format: 'sentencepiece',
                sizeBytes: tokenizerSize,
                enabled: true,
                createdAt: now,
                updatedAt: now,
              ),
            ],
          );
          if (!ref.mounted) return;
          ref.invalidate(activeModelsProvider);
          // Index all enabled tools into sqlite-vec in the background without blocking UI.
          unawaited(
            ref
                .read(toolEmbeddingServiceProvider)
                .indexAllEnabledTools()
                .catchError((Object _) => 0),
          );
        },
      );
      if (!ref.mounted) return;
      await refreshStatus();
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        error: 'Download failed: ${KrithaDownloadManager.formatError(error)}',
      );
    }
  }

  void pauseDownload() {
    ref.read(downloadManagerProvider).pause(lockedEmbeddingGemmaModelId);
  }

  void resumeDownload() {
    ref.read(downloadManagerProvider).resume(lockedEmbeddingGemmaModelId);
  }

  void cancelDownload() {
    ref.read(downloadManagerProvider).cancel(lockedEmbeddingGemmaModelId);
  }

  Future<void> deleteBundle() async {
    try {
      final paths = await _targetPaths();
      for (final path in [paths.modelPath, paths.tokenizerPath]) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
      await ref.read(databaseProvider).deleteArtifactsForModel(
        lockedEmbeddingGemmaModelId,
      );
      if (!ref.mounted) return;
      ref.invalidate(activeModelsProvider);
      state = state.copyWith(
        clearInstalledPath: true,
        clearFileSizeBytes: true,
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        error: 'Delete failed: ${KrithaDownloadManager.formatError(error)}',
      );
    }
  }
}

final localAssistantSetupProvider =
    NotifierProvider<LocalAssistantSetupController, LocalAssistantSetupState>(
      LocalAssistantSetupController.new,
    );
