import 'dart:convert';
import 'dart:math' as math;

import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../models/chat_activity.dart';
import 'markdown_view.dart';

const List<String> krithaThinkingLines = [
  'Thinking among the stars',
  'Combobulating the neural spaghetti',
  'Rizzing up the context window',
  'Perambulating through the latent void',
  'Untangling the eldritch logic',
  'Fermenting a galaxy-brain take',
  'Bamboozling the entropy demons',
  'Consulting the silicon oracle',
  'Skibidi-scrying the probabilities',
  'Defenestrating bad hypotheses',
  'Transmuting raw vibes into logic',
  'Polishing the arcane tensors',
  'Speedrunning the multiverse',
  'Cooking with unhinged precision',
  'Calibrating the cosmic braincell',
  'Yeeting noise from the signal',
];

class AnimatedEllipsisBubbles extends StatefulWidget {
  const AnimatedEllipsisBubbles({super.key, this.color, this.dotSize = 6.0});

  final Color? color;
  final double dotSize;

  @override
  State<AnimatedEllipsisBubbles> createState() =>
      _AnimatedEllipsisBubblesState();
}

class _AnimatedEllipsisBubblesState extends State<AnimatedEllipsisBubbles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.color ?? KrithaColors.accentLightBlue;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) SizedBox(width: KrithaSpacing.s4),
              _buildBubble(i, baseColor),
            ],
          ],
        );
      },
    );
  }

  Widget _buildBubble(int index, Color baseColor) {
    final phase = (_controller.value - index * 0.2) % 1.0;
    final wave = math.sin(phase * 2 * math.pi);
    final lift = math.max(0.0, wave);
    final opacity = 0.35 + 0.65 * lift;
    final scale = 0.85 + 0.25 * lift;
    return Transform.translate(
      offset: Offset(0, -3.0 * lift),
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: widget.dotSize,
          height: widget.dotSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: baseColor.withValues(alpha: opacity),
          ),
        ),
      ),
    );
  }
}

class WorkingIndicatorRow extends StatelessWidget {
  const WorkingIndicatorRow({super.key, this.label = 'Working'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('working-indicator-row'),
      padding: EdgeInsets.symmetric(
        vertical: KrithaSpacing.s6,
        horizontal: KrithaSpacing.s4,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AnimatedEllipsisBubbles(),
          SizedBox(width: KrithaSpacing.s10),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: KrithaText.sizeSm,
                fontWeight: FontWeight.w600,
                color: KrithaColors.accentLightBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.isExpanded,
    required this.onToggle,
  });

  final ChatActivity activity;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final active = !activity.isCompleted;
    return Container(
      key: ValueKey('activity-${activity.id}'),
      margin: EdgeInsets.only(
        top: KrithaSpacing.s6,
        bottom: KrithaSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: KrithaColors.bgSurface,
        borderRadius: BorderRadius.circular(KrithaRadius.md),
        border: Border.all(
          color: active ? KrithaColors.thinkingBorder : KrithaColors.borderSubtle,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey('activity-toggle-${activity.id}'),
              onTap: onToggle,
              mouseCursor: SystemMouseCursors.click,
              splashColor: KrithaColors.contextMenuPressed,
              highlightColor: KrithaColors.contextMenuPressed,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: KrithaSpacing.s12,
                  vertical: KrithaSpacing.s10,
                ),
                child: Row(
                  children: [
                    if (active)
                      const AnimatedEllipsisBubbles()
                    else
                      KrithaIcon(
                        icon: _completedIcon(activity),
                        size: KrithaIcons.sm,
                        color: KrithaColors.iconMuted,
                      ),
                    SizedBox(width: KrithaSpacing.s10),
                    Expanded(child: _buildHeaderTitle(activity, active)),
                    SizedBox(width: KrithaSpacing.s8),
                    AnimatedRotation(
                      turns: isExpanded ? 0.25 : 0.0,
                      duration: KrithaMotion.fast,
                      child: Icon(
                        Icons.keyboard_arrow_right_rounded,
                        size: 20,
                        color: KrithaColors.iconMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isExpanded && activity.items.isNotEmpty) ...[
            Divider(height: 1, color: KrithaColors.borderFaint),
            Padding(
              padding: EdgeInsets.all(KrithaSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < activity.items.length; i++) ...[
                    if (i > 0) SizedBox(height: KrithaSpacing.s10),
                    _ActivityItemView(item: activity.items[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static dynamic _completedIcon(ChatActivity activity) {
    final hasThinking = activity.hasThinking;
    final hasTools = activity.hasTools;
    if (hasThinking && hasTools) return HugeIcons.strokeRoundedWorkflow;
    if (hasTools) return HugeIcons.strokeRoundedToolCase;
    return HugeIcons.strokeRoundedAiBrain02;
  }

  static Widget _buildHeaderTitle(ChatActivity activity, bool active) {
    final baseStyle = TextStyle(
      fontSize: KrithaText.sizeSm,
      fontWeight: FontWeight.w500,
      color: active ? KrithaColors.accentLightBlue : KrithaColors.textSecondary,
    );
    if (!active && !activity.hasThinking) {
      final tools = activity.toolItems;
      if (tools.length == 1) {
        return Text.rich(
          TextSpan(
            style: baseStyle,
            children: [
              const TextSpan(text: 'Used '),
              TextSpan(
                text: tools.single.resolvedDisplayName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
      if (tools.length > 1) {
        return Text.rich(
          TextSpan(
            style: baseStyle,
            children: [
              const TextSpan(text: 'Used '),
              TextSpan(
                text: '${tools.length} tools',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
    }
    return Text(
      activity.headerTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: baseStyle.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _ActivityItemView extends StatelessWidget {
  const _ActivityItemView({required this.item});

  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    return switch (item.kind) {
      ActivityItemKind.thinking => _ThinkingBlock(text: item.thinkingText),
      ActivityItemKind.tool => _ToolExecutionBlock(
        key: ValueKey('tool-exec-${item.id}'),
        item: item,
      ),
    };
  }
}

class _ThinkingBlock extends StatelessWidget {
  const _ThinkingBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Thought process',
            style: TextStyle(
              fontSize: KrithaText.sizeXs,
              fontWeight: FontWeight.w600,
              color: KrithaColors.textPrimary,
            ),
          ),
          SizedBox(height: KrithaSpacing.s4),
          DefaultTextStyle.merge(
            style: TextStyle(
              color: KrithaColors.textMuted,
              fontSize: KrithaText.sizeXs,
            ),
            child: MarkdownView(data: text),
          ),
        ],
      ),
    );
  }
}

class _ToolExecutionBlock extends StatefulWidget {
  const _ToolExecutionBlock({super.key, required this.item});

  final ActivityItem item;

  @override
  State<_ToolExecutionBlock> createState() => _ToolExecutionBlockState();
}

class _ToolExecutionBlockState extends State<_ToolExecutionBlock> {
  // Inner tool input/output sections start collapsed so nested cards stay compact.
  bool _inputExpanded = false;
  bool _outputExpanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final runningTitle = item.runningStatus.isNotEmpty
        ? item.runningStatus
        : 'Calling tool: ${item.toolId}';
    final completedTitle = item.completedStatus.isNotEmpty
        ? item.completedStatus
        : 'Called tool: ${item.toolId}';

    return Container(
      decoration: BoxDecoration(
        color: KrithaColors.bgPrimary,
        borderRadius: BorderRadius.circular(KrithaRadius.base),
        border: Border.all(color: KrithaColors.borderFaint),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CollapsibleSectionHeader(
            key: ValueKey('tool-input-toggle-${item.id}'),
            title: runningTitle,
            leadingIcon: HugeIcons.strokeRoundedWrench01,
            iconColor: item.isCompleted
                ? KrithaColors.iconMuted
                : KrithaColors.accentLightBlue,
            expanded: _inputExpanded,
            onTap: () => setState(() => _inputExpanded = !_inputExpanded),
          ),
          if (_inputExpanded)
            Padding(
              padding: EdgeInsets.fromLTRB(
                KrithaSpacing.s12,
                0,
                KrithaSpacing.s12,
                KrithaSpacing.s10,
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: KrithaText.sizeXs,
                  color: KrithaColors.textMuted,
                ),
                child: MarkdownView(data: _formatInputMarkdown(item.arguments)),
              ),
            ),
          if (item.isCompleted) ...[
            Divider(height: 1, color: KrithaColors.borderFaint),
            _CollapsibleSectionHeader(
              key: ValueKey('tool-output-toggle-${item.id}'),
              title: completedTitle,
              leadingIcon: item.isError
                  ? HugeIcons.strokeRoundedAlert02
                  : HugeIcons.strokeRoundedCheckmarkCircle02,
              iconColor: item.isError
                  ? KrithaColors.error
                  : KrithaColors.success,
              expanded: _outputExpanded,
              onTap: () => setState(() => _outputExpanded = !_outputExpanded),
            ),
            if (_outputExpanded)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  KrithaSpacing.s12,
                  0,
                  KrithaSpacing.s12,
                  KrithaSpacing.s10,
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: KrithaText.sizeXs,
                    color: KrithaColors.textMuted,
                  ),
                  child: MarkdownView(data: _formatOutputMarkdown(item.output)),
                ),
              ),
          ],
        ],
      ),
    );
  }

  static String _formatInputMarkdown(Map<String, dynamic> arguments) {
    if (arguments.isEmpty) {
      return '_No input parameters_';
    }
    const encoder = JsonEncoder.withIndent('  ');
    return '```json\n${encoder.convert(arguments)}\n```';
  }

  static String _formatOutputMarkdown(Map<String, dynamic>? output) {
    if (output == null || output.isEmpty) {
      return '_No output returned_';
    }
    final buffer = StringBuffer();
    final toolResponse = output['tool_response'];
    if (toolResponse is String && toolResponse.trim().isNotEmpty) {
      buffer.writeln(toolResponse.trim());
    }
    final remaining = <String, dynamic>{
      for (final entry in output.entries)
        if (entry.key != 'tool_response') entry.key: entry.value,
    };
    if (remaining.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      const encoder = JsonEncoder.withIndent('  ');
      buffer.write('```json\n${encoder.convert(remaining)}\n```');
    }
    return buffer.toString().trim();
  }
}

class _CollapsibleSectionHeader extends StatelessWidget {
  const _CollapsibleSectionHeader({
    super.key,
    required this.title,
    required this.leadingIcon,
    required this.iconColor,
    required this.expanded,
    required this.onTap,
  });

  final String title;
  final dynamic leadingIcon;
  final Color iconColor;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        mouseCursor: SystemMouseCursors.click,
        splashColor: KrithaColors.contextMenuPressed,
        highlightColor: KrithaColors.contextMenuPressed,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: KrithaSpacing.s12,
            vertical: KrithaSpacing.s8,
          ),
          child: Row(
            children: [
              KrithaIcon(icon: leadingIcon, size: 15, color: iconColor),
              SizedBox(width: KrithaSpacing.s8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: KrithaText.sizeXs,
                    fontWeight: FontWeight.w600,
                    color: KrithaColors.textSecondary,
                  ),
                ),
              ),
              AnimatedRotation(
                turns: expanded ? 0.25 : 0.0,
                duration: KrithaMotion.fast,
                child: Icon(
                  Icons.keyboard_arrow_right_rounded,
                  size: 18,
                  color: KrithaColors.iconMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
