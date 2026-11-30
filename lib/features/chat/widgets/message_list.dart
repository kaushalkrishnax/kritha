import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../core/responsive.dart';
import '../../../core/theme.dart';
import '../../../data/app_database.dart';
import '../../../models/chat_activity.dart';
import '../../../models/chat_message.dart';
import '../../../widgets/context_menu.dart';
import '../../intelligence/providers/providers.dart';
import '../chat_controller.dart';
import '../speech_playback_controller.dart';
import 'activity_card.dart';
import 'attachment_view.dart';
import 'composer/composer_controller.dart';
import 'composer/tool_mention_helper.dart';
import 'markdown_view.dart';
import 'response_actions.dart';

class MessageList extends StatelessWidget {
  const MessageList({
    super.key,
    required this.messages,
    required this.sending,
    this.generatingImage = false,
    required this.streamingText,
    this.streamingSegments = const <ChatSegment>[],
    this.onToggleStreamingActivity,
    required this.failure,
    required this.onRetry,
    required this.scrollController,
    this.topPadding = 0,
    this.bottomPadding = KrithaSpacing.s16,
  });

  final List<ChatMessage> messages;
  final bool sending;
  final bool generatingImage;

  /// Partial assistant text for the in-flight reply, if any.
  final String? streamingText;

  /// Ordered multi-turn activities and response text blocks while streaming.
  final List<ChatSegment> streamingSegments;
  final ValueChanged<String>? onToggleStreamingActivity;

  /// Failure for the last reply, when one was not produced.
  final ChatFailure? failure;

  final VoidCallback onRetry;
  final ScrollController scrollController;

  /// Space reserved for floating header.
  final double topPadding;

  /// Space reserved for floating composer.
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = viewportOf(MediaQuery.sizeOf(context).width);
        final contentWidth = viewport.usesCenteredColumn
            ? math.min(constraints.maxWidth, KrithaDimensions.maxContentWidth)
            : constraints.maxWidth;
        final bubbleMaxWidth = math.min(
          (contentWidth - KrithaSpacing.screenPadding * 2) * 0.80,
          560.0,
        );

        final showPreservedStreaming = !sending && streamingSegments.isNotEmpty;
        return ListView.builder(
          controller: scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            KrithaSpacing.screenPadding,
            topPadding,
            KrithaSpacing.screenPadding,
            bottomPadding,
          ),
          itemCount:
              messages.length +
              (sending ? 1 : 0) +
              (showPreservedStreaming ? 1 : 0) +
              (failure != null && !sending ? 1 : 0),
          itemBuilder: (context, index) {
            final Widget item;
            if (index < messages.length) {
              final message = messages[index];
              item = switch (message.role) {
                ChatRole.user => _UserMessage(
                  message: message,
                  maxWidth: bubbleMaxWidth,
                ),
                ChatRole.assistant => _AssistantMessage(message: message),
              };
            } else if (sending) {
              final partial = streamingText;
              if (generatingImage && (partial == null || partial.isEmpty)) {
                item = const _ImageGeneratingCard();
              } else if (streamingSegments.isNotEmpty) {
                item = _StreamingTimeline(
                  segments: streamingSegments,
                  onToggleActivity: onToggleStreamingActivity,
                );
              } else {
                item = partial == null || partial.isEmpty
                    ? const WorkingIndicatorRow()
                    : _StreamingMessage(text: partial);
              }
            } else if (showPreservedStreaming && index == messages.length) {
              item = _StreamingTimeline(
                segments: streamingSegments,
                onToggleActivity: onToggleStreamingActivity,
              );
            } else {
              item = _ReplyFailureRow(failure: failure!, onRetry: onRetry);
            }

            final padded = Padding(
              padding: EdgeInsets.only(bottom: KrithaSpacing.messageGap),
              child: item,
            );
            if (!viewport.usesCenteredColumn) return padded;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: KrithaDimensions.maxContentWidth,
                ),
                child: padded,
              ),
            );
          },
        );
      },
    );
  }
}

class _UserMessage extends ConsumerWidget {
  const _UserMessage({required this.message, required this.maxWidth});

  final ChatMessage message;
  final double maxWidth;

  Future<void> _copy(BuildContext context, List<ToolRow> abstractTools) async {
    final display = ToolMentionHelper.toDisplay(message.text, abstractTools);
    await Clipboard.setData(ClipboardData(text: display));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Message copied')));
  }

  Future<void> _openMenu(
    BuildContext bubbleContext,
    WidgetRef ref,
    List<ToolRow> abstractTools,
  ) async {
    final selected = await showKrithaContextMenu(
      context: bubbleContext,
      anchor: ContextMenuAnchor.fromContext(bubbleContext),
      align: ContextMenuAlign.right,
      header: Text(
        _formatMessageTime(message.createdAt),
        style: TextStyle(
          color: KrithaColors.textMuted,
          fontSize: KrithaText.sizeBase,
        ),
      ),
      items: [
        ContextMenuItem(
          id: 'copy',
          label: 'Copy',
          icon: HugeIcons.strokeRoundedCopy01,
        ),
        ContextMenuItem(
          id: 'edit',
          label: 'Edit message',
          icon: HugeIcons.strokeRoundedEdit03,
        ),
      ],
    );
    if (!bubbleContext.mounted) return;
    switch (selected) {
      case 'copy':
        await _copy(bubbleContext, abstractTools);
      case 'edit':
        ref
            .read(composerProvider.notifier)
            .beginEditingMessage(message.id, message.text);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final abstractTools = ref.watch(abstractToolsProvider);
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Builder(
          builder: (bubbleContext) => Material(
            key: ValueKey('message-${message.id}'),
            color: KrithaColors.userBubbleBg,
            borderRadius: BorderRadius.circular(KrithaRadius.xl),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onLongPress: () => _openMenu(bubbleContext, ref, abstractTools),
              onSecondaryTap: () =>
                  _openMenu(bubbleContext, ref, abstractTools),
              mouseCursor: SystemMouseCursors.click,
              splashColor: KrithaColors.contextMenuPressed,
              highlightColor: KrithaColors.contextMenuPressed,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: KrithaSpacing.s20,
                  vertical: KrithaSpacing.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (message.attachments.isNotEmpty)
                      MessageAttachmentList(attachments: message.attachments),
                    if (message.text.trim().isNotEmpty)
                      Text.rich(
                        ToolMentionHelper.buildMentionTextSpan(
                          text: message.text,
                          abstractTools: abstractTools,
                          baseStyle: KrithaText.message,
                          mentionStyle: TextStyle(
                            color: KrithaColors.bubbleMentionText,
                            fontWeight: FontWeight.w600,
                          ),
                          translateIds: true,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _formatMessageTime(DateTime timestamp) {
  final now = DateTime.now();
  final isToday =
      timestamp.year == now.year &&
      timestamp.month == now.month &&
      timestamp.day == now.day;
  final yesterday = now.subtract(Duration(days: 1));
  final isYesterday =
      timestamp.year == yesterday.year &&
      timestamp.month == yesterday.month &&
      timestamp.day == yesterday.day;

  final hour = timestamp.hour % 12 == 0 ? 12 : timestamp.hour % 12;
  final minute = timestamp.minute.toString().padLeft(2, '0');
  final period = timestamp.hour < 12 ? 'am' : 'pm';
  final time = '$hour:$minute $period';

  if (isToday) return 'Today, $time';
  if (isYesterday) return 'Yesterday, $time';

  final months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[timestamp.month - 1]} ${timestamp.day}, $time';
}

class _AssistantMessage extends ConsumerStatefulWidget {
  const _AssistantMessage({required this.message});

  final ChatMessage message;

  @override
  ConsumerState<_AssistantMessage> createState() => _AssistantMessageState();
}

class _AssistantMessageState extends ConsumerState<_AssistantMessage> {
  final Map<String, bool> _expandedOverrides = {};

  Future<void> _speak(BuildContext context) async {
    try {
      await ref
          .read(speechPlaybackProvider.notifier)
          .toggleSpeak(
            messageId: widget.message.id,
            text: widget.message.text,
          );
    } on SpeechPlaybackException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not synthesize speech.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final speaking = ref.watch(
      speechPlaybackProvider.select((s) => s.isPlaying(message.id)),
    );
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: KrithaSpacing.s12,
        horizontal: KrithaSpacing.s2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (message.attachments.isNotEmpty) ...[
            MessageAttachmentList(attachments: message.attachments),
            if (message.text.isNotEmpty || message.segments.isNotEmpty)
              SizedBox(height: KrithaSpacing.s8),
          ],
          if (message.segments.isNotEmpty)
            for (var i = 0; i < message.segments.length; i++) ...[
              if (i > 0 && message.segments[i].kind == ChatSegmentKind.text)
                SizedBox(height: KrithaSpacing.s6),
              if (message.segments[i].kind == ChatSegmentKind.activity &&
                  message.segments[i].activity != null)
                () {
                  final activity = message.segments[i].activity!;
                  final expanded =
                      _expandedOverrides[activity.id] ?? activity.isExpanded;
                  return ActivityCard(
                    activity: activity,
                    isExpanded: expanded,
                    onToggle: () => setState(() {
                      _expandedOverrides[activity.id] = !expanded;
                    }),
                  );
                }()
              else if (message.segments[i].text.isNotEmpty)
                MarkdownView(data: message.segments[i].text),
            ]
          else if (message.text.isNotEmpty)
            MarkdownView(data: message.text),
          if (message.text.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: ResponseActions(
                text: message.text,
                isSpeaking: speaking,
                usage: ref.watch(
                  chatControllerProvider.select(
                    (s) => s.value?.usageByMessageId[message.id],
                  ),
                ),
                onSpeak: () => _speak(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _ImageGeneratingCard extends StatefulWidget {
  const _ImageGeneratingCard();

  @override
  State<_ImageGeneratingCard> createState() => _ImageGeneratingCardState();
}

class _ImageGeneratingCardState extends State<_ImageGeneratingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Container(
          height: 180,
          width: 240,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(KrithaRadius.lg),
            border: Border.all(color: KrithaColors.borderSubtle),
            gradient: LinearGradient(
              begin: Alignment(-1 + t * 0.6, -1),
              end: Alignment(1, 1 - t * 0.6),
              colors: [
                KrithaColors.bgSurface,
                KrithaColors.bgTertiary,
                KrithaColors.bgSurface,
              ],
            ),
          ),
          child: child,
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          KrithaIcon(
            icon: HugeIcons.strokeRoundedImage01,
            size: KrithaIcons.lg,
            color: KrithaColors.accentLightBlue,
          ),
          SizedBox(height: KrithaSpacing.s8),
          Text(
            'Generating image…',
            style: TextStyle(
              fontSize: KrithaText.sizeSm,
              fontWeight: FontWeight.w600,
              color: KrithaColors.accentLightBlue,
            ),
          ),
        ],
      ),
    );
  }
}

class _StreamingTimeline extends StatelessWidget {
  const _StreamingTimeline({
    required this.segments,
    this.onToggleActivity,
  });

  final List<ChatSegment> segments;
  final ValueChanged<String>? onToggleActivity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: KrithaSpacing.s12,
        horizontal: KrithaSpacing.s2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (i > 0 && segments[i].kind == ChatSegmentKind.text)
              SizedBox(height: KrithaSpacing.s6),
            if (segments[i].kind == ChatSegmentKind.activity &&
                segments[i].activity != null)
              ActivityCard(
                activity: segments[i].activity!,
                isExpanded: segments[i].activity!.isExpanded,
                onToggle: () => onToggleActivity?.call(segments[i].activity!.id),
              )
            else if (segments[i].text.isNotEmpty)
              MarkdownView(data: segments[i].text),
          ],
        ],
      ),
    );
  }
}

class _StreamingMessage extends StatelessWidget {
  const _StreamingMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: KrithaSpacing.s12,
        horizontal: KrithaSpacing.s2,
      ),
      child: MarkdownView(data: text),
    );
  }
}

class _ReplyFailureRow extends StatelessWidget {
  const _ReplyFailureRow({required this.failure, required this.onRetry});

  final ChatFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('reply-failure'),
      padding: EdgeInsets.all(KrithaSpacing.s12),
      decoration: BoxDecoration(
        color: KrithaColors.bgSurface,
        borderRadius: BorderRadius.circular(KrithaRadius.md),
        border: Border.all(color: KrithaColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KrithaIcon(
            icon: HugeIcons.strokeRoundedAlert02,
            size: KrithaIcons.md,
            color: KrithaColors.error,
          ),
          SizedBox(width: KrithaSpacing.s10),
          Expanded(
            child: Text(
              failure.message,
              style: TextStyle(
                fontSize: KrithaText.sizeSm,
                height: 1.4,
                color: KrithaColors.textSecondary,
              ),
            ),
          ),
          if (failure.retryable) ...[
            SizedBox(width: KrithaSpacing.s8),
            TextButton(onPressed: onRetry, child: Text('Retry')),
          ],
        ],
      ),
    );
  }
}
