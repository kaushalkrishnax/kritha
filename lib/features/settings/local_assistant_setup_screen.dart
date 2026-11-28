import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../models/model_record.dart';
import '../../widgets/back_navigation.dart';
import '../intelligence/models/task_registry.dart';
import '../intelligence/tools/function_gemma_router.dart';
import '../models/active/active_models.dart';
import '../models/catalogue/catalogue_providers.dart';
import '../models/model_record_store.dart';
import '../models/widgets/workspace_header.dart';
import 'widgets/settings_primitives.dart';

// Dedicated Settings screen for installing/removing the locked Layer 2 FunctionGemma 270M bundle.
class LocalAssistantSetupScreen extends ConsumerStatefulWidget {
  const LocalAssistantSetupScreen({super.key});

  @override
  ConsumerState<LocalAssistantSetupScreen> createState() =>
      _LocalAssistantSetupScreenState();
}

class _LocalAssistantSetupScreenState
    extends ConsumerState<LocalAssistantSetupScreen> {
  bool _loading = true;
  bool _downloading = false;
  double? _progress;
  String? _error;
  String? _installedPath;
  int? _fileSizeBytes;
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshStatus());
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<String> _targetFilePath() async {
    final docs = await getApplicationDocumentsDirectory();
    final sanitized = functionGemmaRouterModelId.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );
    return '${docs.path}/models/$sanitized/default/functiongemma-270m.litertlm';
  }

  Future<void> _refreshStatus() async {
    setState(() => _loading = true);
    try {
      final path = await _targetFilePath();
      final file = File(path);
      final exists = await file.exists();
      final size = exists ? await file.length() : null;
      if (!mounted) return;
      setState(() {
        _installedPath = exists ? path : null;
        _fileSizeBytes = size;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    if (_downloading) return;
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
    });

    try {
      final path = await _targetFilePath();
      final file = File(path);
      await file.parent.create(recursive: true);

      // Resolve .litertlm file URL from Hugging Face Hub or fall back to standard path.
      String downloadUrl =
          'https://huggingface.co/$functionGemmaRouterModelId/resolve/main/model.litertlm';
      try {
        final details = await ref
            .read(modelCatalogueProvider)
            .details(functionGemmaRouterModelId);
        for (final sibling in details.files) {
          if (sibling.path.toLowerCase().endsWith('.litertlm')) {
            downloadUrl =
                'https://huggingface.co/$functionGemmaRouterModelId/resolve/main/${sibling.path}';
            break;
          }
        }
      } on Object {
        // Use default model.litertlm URL if metadata lookup fails.
      }

      final dio = Dio();
      await dio.download(
        downloadUrl,
        path,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _progress = total > 0 ? (received / total).clamp(0.0, 1.0) : null;
          });
        },
      );

      final now = DateTime.now();
      final size = await file.length();
      final repository = ref.read(modelRepositoryProvider);
      await repository.saveModel(
        ModelRecord(
          id: lockedFunctionGemmaModelId,
          providerId: localLitertlmProviderId,
          externalModelId: functionGemmaRouterModelId,
          displayName: 'FunctionGemma 270M (Layer 2 Router)',
          isSystemLocked: true,
          tasks: const [
            TaskDeclaration(
              task: AiTaskId.textGeneration,
              confidence: TaskMetadataConfidence.explicit,
              source: TaskMetadataSource.manual,
            ),
          ],
          metadata: const {
            'layer': '2',
            'system_locked': true,
            'repositoryId': functionGemmaRouterModelId,
          },
          createdAt: now,
          updatedAt: now,
        ),
        artifacts: [
          ModelArtifactRecord(
            id: '$lockedFunctionGemmaModelId::weights',
            modelId: lockedFunctionGemmaModelId,
            externalPath: downloadUrl,
            kind: 'weights',
            sourceType: 'repository',
            targetPath: path,
            format: 'litertlm',
            sizeBytes: size,
            enabled: true,
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );
      ref.invalidate(activeModelsProvider);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _installedPath = path;
        _fileSizeBytes = size;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = 'Download failed: $error';
      });
    }
  }

  Future<void> _deleteBundleFile() async {
    try {
      final path = _installedPath ?? await _targetFilePath();
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
      await ref.read(databaseProvider).deleteArtifactsForModel(
        lockedFunctionGemmaModelId,
      );
      ref.invalidate(activeModelsProvider);
      if (!mounted) return;
      setState(() {
        _installedPath = null;
        _fileSizeBytes = null;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Delete failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    watchKrithaPalette(context);
    final isInstalled = _installedPath != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            WorkspaceHeader(
              title: 'Local Assistant Setup',
              onBack: () => goBackOrExit(context),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(KrithaSpacing.s16),
                children: [
                  SettingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            KrithaIcon(
                              icon: HugeIcons.strokeRoundedCpu,
                              size: KrithaIcons.lg,
                              color: KrithaColors.accentBlue,
                            ),
                            SizedBox(width: KrithaSpacing.s12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'FunctionGemma 270M (Layer 2)',
                                    style: TextStyle(
                                      fontSize: KrithaText.sizeBase,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    functionGemmaRouterModelId,
                                    style: TextStyle(
                                      fontSize: KrithaText.size2xs,
                                      color: KrithaColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: KrithaSpacing.s12),
                        Text(
                          'On-device tool router for abstract intents and custom user tools. '
                          'This system model is locked and its bundle can only be managed here.',
                          style: TextStyle(
                            fontSize: KrithaText.sizeSm,
                            color: KrithaColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: KrithaSpacing.s16),
                        if (_loading)
                          const LinearProgressIndicator()
                        else if (_downloading) ...[
                          LinearProgressIndicator(value: _progress),
                          SizedBox(height: KrithaSpacing.s8),
                          Text(
                            _progress == null
                                ? 'Downloading bundle...'
                                : 'Downloading ${(_progress! * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: KrithaText.sizeXs,
                              color: KrithaColors.textMuted,
                            ),
                          ),
                        ] else if (isInstalled) ...[
                          Text(
                            'Installed (${((_fileSizeBytes ?? 0) / (1024 * 1024)).toStringAsFixed(1)} MB)',
                            style: TextStyle(
                              fontSize: KrithaText.sizeSm,
                              fontWeight: FontWeight.w600,
                              color: KrithaColors.success,
                            ),
                          ),
                          SizedBox(height: KrithaSpacing.s12),
                          OutlinedButton.icon(
                            onPressed: _deleteBundleFile,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: KrithaColors.error,
                            ),
                            icon: KrithaIcon(
                              icon: HugeIcons.strokeRoundedTrash,
                              size: 16,
                              color: KrithaColors.error,
                            ),
                            label: const Text('Delete Bundle File'),
                          ),
                        ] else ...[
                          FilledButton.icon(
                            onPressed: _downloadAndInstall,
                            icon: KrithaIcon(
                              icon: HugeIcons.strokeRoundedDownload04,
                              size: 16,
                            ),
                            label: Text(
                              _error == null
                                  ? 'Download & Install'
                                  : 'Retry Download',
                            ),
                          ),
                        ],
                        if (_error != null) ...[
                          SizedBox(height: KrithaSpacing.s10),
                          Text(
                            _error!,
                            style: TextStyle(
                              fontSize: KrithaText.sizeXs,
                              color: KrithaColors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
