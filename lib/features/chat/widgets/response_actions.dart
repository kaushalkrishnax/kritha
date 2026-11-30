import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme.dart';

/// Actions under an assistant response (copy, speak, share, usage insights).
class ResponseActions extends StatefulWidget {
  const ResponseActions({
    super.key,
    required this.text,
    required this.onSpeak,
    this.isSpeaking = false,
    this.usage,
  });

  final String text;
  final VoidCallback onSpeak;
  final bool isSpeaking;
  final Map<String, String>? usage;

  @override
  State<ResponseActions> createState() => _ResponseActionsState();
}

class _ResponseActionsState extends State<ResponseActions> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    if (widget.text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _share(BuildContext context) async {
    if (widget.text.isEmpty) return;
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: widget.text,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Couldn't open the share sheet.")));
    }
  }

  void _showUsageInsights(BuildContext context) {
    final usage = widget.usage ?? const <String, String>{};
    final promptTokens = usage['promptTokens'];
    final completionTokens = usage['completionTokens'];
    final totalTokens = usage['totalTokens'];
    final tokensPerSec = usage['tokensPerSec'];
    final latencyMs = int.tryParse(usage['latencyMs'] ?? '');
    final modelId = usage['modelId'];
    final thoughtsTokens = usage['thoughtsTokenCount'];
    final hasTokenStats =
        promptTokens != null ||
        completionTokens != null ||
        totalTokens != null;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.viewPaddingOf(sheetContext).bottom;
        return Container(
          decoration: BoxDecoration(
            color: KrithaColors.bgPrimary,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(KrithaRadius.xl),
            ),
            border: Border(top: BorderSide(color: KrithaColors.borderSubtle)),
          ),
          padding: EdgeInsets.fromLTRB(
            KrithaSpacing.s16,
            KrithaSpacing.s12,
            KrithaSpacing.s16,
            KrithaSpacing.s16 + bottomInset,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: KrithaColors.borderStrong,
                    borderRadius: BorderRadius.circular(KrithaRadius.full),
                  ),
                ),
              ),
              SizedBox(height: KrithaSpacing.s12),
              Row(
                children: [
                  KrithaIcon(
                    icon: HugeIcons.strokeRoundedInformationCircle,
                    size: KrithaIcons.md,
                    color: KrithaColors.accentLightBlue,
                  ),
                  SizedBox(width: KrithaSpacing.s8),
                  Text(
                    'Usage Insights',
                    style: TextStyle(
                      fontSize: KrithaText.sizeMd,
                      fontWeight: FontWeight.w700,
                      color: KrithaColors.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: KrithaSpacing.s12),
              if (!hasTokenStats)
                Container(
                  margin: EdgeInsets.only(bottom: KrithaSpacing.s10),
                  padding: EdgeInsets.all(KrithaSpacing.s10),
                  decoration: BoxDecoration(
                    color: KrithaColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(KrithaRadius.base),
                    border: Border.all(
                      color: KrithaColors.warning.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      KrithaIcon(
                        icon: HugeIcons.strokeRoundedAlert02,
                        size: KrithaIcons.sm,
                        color: KrithaColors.warning,
                      ),
                      SizedBox(width: KrithaSpacing.s8),
                      Expanded(
                        child: Text(
                          'Token usage was not served by the provider for this response.',
                          style: TextStyle(
                            fontSize: KrithaText.sizeXs,
                            color: KrithaColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (modelId != null && modelId.isNotEmpty)
                _InsightRow(label: 'Model', value: modelId),
              if (latencyMs != null)
                _InsightRow(
                  label: 'Latency',
                  value: latencyMs >= 1000
                      ? '${(latencyMs / 1000).toStringAsFixed(2)} s'
                      : '$latencyMs ms',
                ),
              if (tokensPerSec != null)
                _InsightRow(label: 'Speed', value: '$tokensPerSec tok/s'),
              if (promptTokens != null)
                _InsightRow(label: 'Input tokens', value: promptTokens),
              if (completionTokens != null)
                _InsightRow(label: 'Output tokens', value: completionTokens),
              if (thoughtsTokens != null)
                _InsightRow(label: 'Thinking tokens', value: thoughtsTokens),
              if (totalTokens != null)
                _InsightRow(label: 'Total tokens', value: totalTokens),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: KrithaSpacing.s12),
      child: Row(
        children: [
          _ActionIcon(
            icon: _copied
                ? HugeIcons.strokeRoundedCheck
                : HugeIcons.strokeRoundedCopy01,
            color: _copied ? KrithaColors.success : KrithaColors.iconMuted,
            tooltip: _copied ? 'Copied' : 'Copy reply',
            onTap: _copy,
          ),
          SizedBox(width: KrithaSpacing.s2),
          _ActionIcon(
            icon: HugeIcons.strokeRoundedVolume02,
            color: widget.isSpeaking
                ? KrithaColors.accentLightBlue
                : KrithaColors.iconMuted,
            tooltip: widget.isSpeaking ? 'Stop reading' : 'Read aloud',
            onTap: widget.onSpeak,
          ),
          SizedBox(width: KrithaSpacing.s2),
          _ActionIcon(
            icon: HugeIcons.strokeRoundedShare08,
            tooltip: 'Share reply',
            onTap: () => _share(context),
          ),
          SizedBox(width: KrithaSpacing.s2),
          _ActionIcon(
            icon: HugeIcons.strokeRoundedInformationCircle,
            tooltip: 'Usage insights',
            onTap: () => _showUsageInsights(context),
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s4),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: KrithaText.sizeXs,
              color: KrithaColors.textMuted,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: KrithaText.sizeXs,
                fontWeight: FontWeight.w600,
                color: KrithaColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final List<List<dynamic>> icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KrithaRadius.lg),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(KrithaRadius.lg),
            splashColor: KrithaColors.contextMenuPressed,
            highlightColor: KrithaColors.contextMenuPressed,
            focusColor: KrithaColors.contextMenuPressed,
            hoverColor: KrithaColors.contextMenuPressed,
            child: Padding(
              padding: EdgeInsets.all(KrithaSpacing.s8),
              child: KrithaIcon(
                icon: icon,
                size: KrithaIcons.base,
                color: color ?? KrithaColors.iconMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
