import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../services/download_manager.dart';
import '../../widgets/back_navigation.dart';
import '../intelligence/tools/tool_embedding_service.dart';
import '../models/widgets/workspace_header.dart';
import 'local_assistant_setup_controller.dart';
import 'widgets/settings_primitives.dart';

// Dedicated Settings screen for installing or removing the system EmbeddingGemma bundle.
class LocalAssistantSetupScreen extends ConsumerWidget {
  const LocalAssistantSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    watchKrithaPalette(context);
    final setupState = ref.watch(localAssistantSetupProvider);
    final controller = ref.read(localAssistantSetupProvider.notifier);
    final task = ref
        .watch(downloadTaskProvider(lockedEmbeddingGemmaModelId))
        .value;
    final isDownloading = task?.isActive ?? false;
    final isPaused = task?.isPaused ?? false;
    final progress = task?.progress;
    final displayError =
        setupState.error ??
        (task?.status == DownloadTaskStatus.failed ? task?.error : null);
    final isInstalled = setupState.isInstalled && !isDownloading;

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
                                    'EmbeddingGemma',
                                    style: TextStyle(
                                      fontSize: KrithaText.sizeBase,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    embeddingGemmaModelId,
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
                        SizedBox(height: KrithaSpacing.s16),
                        if (setupState.loading)
                          const LinearProgressIndicator()
                        else if (isDownloading) ...[
                          LinearProgressIndicator(value: progress),
                          SizedBox(height: KrithaSpacing.s8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isPaused
                                      ? 'Paused'
                                      : progress == null
                                      ? 'Downloading...'
                                      : 'Downloading ${(progress * 100).toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: KrithaText.sizeXs,
                                    color: KrithaColors.textMuted,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: isPaused
                                    ? controller.resumeDownload
                                    : controller.pauseDownload,
                                child: Text(isPaused ? 'Resume' : 'Pause'),
                              ),
                              TextButton(
                                onPressed: controller.cancelDownload,
                                child: const Text('Cancel'),
                              ),
                            ],
                          ),
                        ] else if (isInstalled) ...[
                          Text(
                            'Installed (${((setupState.fileSizeBytes ?? 0) / (1024 * 1024)).toStringAsFixed(1)} MB)',
                            style: TextStyle(
                              fontSize: KrithaText.sizeSm,
                              fontWeight: FontWeight.w600,
                              color: KrithaColors.success,
                            ),
                          ),
                          SizedBox(height: KrithaSpacing.s12),
                          OutlinedButton.icon(
                            onPressed: () => unawaited(controller.deleteBundle()),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: KrithaColors.error,
                            ),
                            icon: KrithaIcon(
                              icon: HugeIcons.strokeRoundedTrash,
                              size: 16,
                              color: KrithaColors.error,
                            ),
                            label: const Text('Delete'),
                          ),
                        ] else ...[
                          FilledButton.icon(
                            onPressed: () =>
                                unawaited(controller.downloadAndInstall()),
                            icon: KrithaIcon(
                              icon: HugeIcons.strokeRoundedDownload04,
                              size: 16,
                            ),
                            label: Text(
                              displayError == null
                                  ? 'Download'
                                  : 'Retry Download',
                            ),
                          ),
                        ],
                        if (displayError != null) ...[
                          SizedBox(height: KrithaSpacing.s10),
                          Text(
                            displayError,
                            style: TextStyle(
                              fontSize: KrithaText.sizeXs,
                              color: KrithaColors.error,
                            ),
                          ),
                        ],
                        SizedBox(height: KrithaSpacing.s16),
                        const Divider(height: 1),
                        SizedBox(height: KrithaSpacing.s8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Enable for slower, more accurate tool calling',
                                style: TextStyle(
                                  fontSize: KrithaText.sizeSm,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Switch(
                              key: const ValueKey(
                                'use-embedding-before-regex-switch',
                              ),
                              value: isInstalled
                                  ? setupState.useEmbeddingBeforeRegex
                                  : false,
                              onChanged: isInstalled
                                  ? (v) => unawaited(
                                      controller.setUseEmbeddingBeforeRegex(v),
                                    )
                                  : null,
                            ),
                          ],
                        ),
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
