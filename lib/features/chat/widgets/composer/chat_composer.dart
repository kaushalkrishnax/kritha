import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/responsive.dart';
import '../../../../core/theme.dart';
import '../../../intelligence/providers/providers.dart';
import '../../dictation_controller.dart';
import '../../live_talk_controller.dart';
import 'composer_controller.dart';
import 'dictation_bar.dart';
import 'live_talk_bar.dart';
import 'normal_composer.dart';

class ChatComposer extends ConsumerWidget {
  const ChatComposer({super.key, this.fromOverlay = false});

  final bool fromOverlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(composerProvider);
    final dictation = ref.watch(dictationProvider);
    final liveTalk = ref.watch(liveTalkProvider);
    final showEmbeddingTip = ref.watch(toolEmbeddingTipVisibleProvider);
    final viewport = viewportOf(MediaQuery.sizeOf(context).width);

    final Widget content = dictation.isActive
        ? DictationBar(
            key: const ValueKey('dictation-bar'),
            fromOverlay: fromOverlay,
          )
        : state.isLiveTalkActive
        ? LiveTalkBar(
            key: const ValueKey('live-talk'),
            phase: state.liveTalkPhase,
            audioLevel: liveTalk.audioLevel,
            onTogglePause: () =>
                ref.read(liveTalkProvider.notifier).handleMicButton(),
            onStop: () => ref.read(liveTalkProvider.notifier).stop(),
          )
        : NormalComposer(
            key: const ValueKey('normal-composer'),
            viewport: viewport,
            fromOverlay: fromOverlay,
          );

    return Padding(
      padding: EdgeInsets.only(bottom: viewport.isWide ? KrithaSpacing.s12 : 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: KrithaDimensions.maxContentWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showEmbeddingTip)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    KrithaSpacing.s12,
                    0,
                    KrithaSpacing.s12,
                    KrithaSpacing.s8,
                  ),
                  child: _ToolEmbeddingTipCard(
                    onOpenSetup: () {
                      unawaited(
                        ref
                            .read(toolEmbeddingTipVisibleProvider.notifier)
                            .dismiss(),
                      );
                      context.push('/settings/local-assistant');
                    },
                    onDismiss: () {
                      unawaited(
                        ref
                            .read(toolEmbeddingTipVisibleProvider.notifier)
                            .dismiss(),
                      );
                    },
                  ),
                ),
              AnimatedSwitcher(
                duration: KrithaMotion.normal,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      alignment: Alignment.bottomCenter,
                      child: child,
                    ),
                  );
                },
                child: content,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolEmbeddingTipCard extends StatelessWidget {
  const _ToolEmbeddingTipCard({
    required this.onOpenSetup,
    required this.onDismiss,
  });

  final VoidCallback onOpenSetup;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('tool-embedding-tip-card'),
      padding: EdgeInsets.symmetric(
        horizontal: KrithaSpacing.s12,
        vertical: KrithaSpacing.s10,
      ),
      decoration: BoxDecoration(
        color: KrithaColors.bgCard,
        borderRadius: BorderRadius.circular(KrithaRadius.base),
        border: Border.all(color: KrithaColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: KrithaColors.menuShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          KrithaIcon(
            icon: HugeIcons.strokeRoundedCpu,
            size: 18,
            color: KrithaColors.accentBlue,
          ),
          SizedBox(width: KrithaSpacing.s10),
          Expanded(
            child: Text(
              'Download the local embedding model to optimize tool lookup and reduce cloud token costs.',
              style: TextStyle(
                fontSize: KrithaText.sizeXs,
                color: KrithaColors.textSecondary,
              ),
            ),
          ),
          SizedBox(width: KrithaSpacing.s8),
          TextButton(
            onPressed: onOpenSetup,
            child: const Text('Local Assistant Setup'),
          ),
          IconButton(
            key: const ValueKey('dismiss-tool-embedding-tip'),
            onPressed: onDismiss,
            icon: KrithaIcon(
              icon: HugeIcons.strokeRoundedCancel01,
              size: 16,
              color: KrithaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
