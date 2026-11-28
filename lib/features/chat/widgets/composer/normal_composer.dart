import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/responsive.dart';
import '../../../../core/theme.dart';
import '../../../../widgets/glass_surface.dart';
import '../../chat_controller.dart';
import '../../dictation_controller.dart';
import '../../live_talk_controller.dart';
import '../attachment_view.dart';
import 'composer_controller.dart';
import 'composer_controls.dart';

/// Normal text composer; single TextField preserved across layouts.
class NormalComposer extends ConsumerStatefulWidget {
  const NormalComposer({super.key, required this.viewport});

  final KrithaViewport viewport;

  @override
  ConsumerState<NormalComposer> createState() => _NormalComposerState();
}

class _NormalComposerState extends ConsumerState<NormalComposer> {
  late final TextEditingController _textController;
  final FocusNode _focusNode = FocusNode(debugLabel: 'composer-input');

  double? _pendingWidth;
  int? _pendingLines;
  bool? _pendingExpanded;

  @override
  void initState() {
    super.initState();
    // Draft lives in provider to survive Live Talk transitions.
    _textController = TextEditingController(
      text: ref.read(composerProvider).draftText,
    )..addListener(_onTextChanged);
    ref.listenManual<String>(
      composerProvider.select((s) => s.draftText),
      (_, next) {
        if (_textController.text != next) {
          _textController.value = TextEditingValue(
            text: next,
            selection: TextSelection.collapsed(offset: next.length),
          );
          if (!_focusNode.hasFocus) {
            _focusNode.requestFocus();
          }
        }
      },
    );
  }

  @override
  void dispose() {
    _textController
      ..removeListener(_onTextChanged)
      ..dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    ref.read(composerProvider.notifier).setDraftText(_textController.text);
  }

  Future<void> _send() async {
    final state = ref.read(composerProvider);
    final chat = ref.read(chatControllerProvider).value;
    if (chat?.sending ?? false) return;
    if (!state.hasContent) return;

    final text = _textController.text;
    final attachments = state.attachments;
    final editingMessageId = state.editingMessageId;
    final generateImage = state.isImageGenerationMode;
    _textController.clear();
    ref.read(composerProvider.notifier).clearDraft();
    await ref
        .read(chatControllerProvider.notifier)
        .send(
          text,
          attachments: attachments,
          editingMessageId: editingMessageId,
          generateImage: generateImage,
        );
  }

  Future<void> _startDictation() async {
    try {
      await ref.read(dictationProvider.notifier).start();
    } on DictationException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _handleAction(bool isBusy, bool hasContent) {
    if (isBusy) {
      unawaited(ref.read(chatControllerProvider.notifier).cancelReply());
      return;
    }
    if (hasContent) {
      unawaited(_send());
      return;
    }
    unawaited(_startLiveTalk());
  }

  Future<void> _startLiveTalk() async {
    await ref.read(liveTalkProvider.notifier).start();
    if (!mounted) return;
    final err = ref.read(liveTalkProvider).errorMessage;
    if (err != null && err.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  /// Measures wrapped lines against compact width to prevent layout feedback loops.
  void _scheduleMeasurement({
    required String text,
    required double compactWidth,
    required double expandedWidth,
    required bool effectiveExpanded,
  }) {
    final compactLines = _countLines(text, compactWidth);
    final wantsExpanded = compactLines > 1;
    final lines = effectiveExpanded
        ? _countLines(text, expandedWidth)
        : compactLines;

    final current = ref.read(composerProvider);
    if (current.isExpanded == wantsExpanded && current.measuredLines == lines) {
      return;
    }
    if (_pendingLines == lines &&
        _pendingExpanded == wantsExpanded &&
        _pendingWidth == expandedWidth) {
      return;
    }

    _pendingLines = lines;
    _pendingExpanded = wantsExpanded;
    _pendingWidth = expandedWidth;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pendingLines = null;
      _pendingExpanded = null;
      _pendingWidth = null;
      ref
          .read(composerProvider.notifier)
          .setMeasurement(lines: lines, expanded: wantsExpanded);
    });
  }

  static int _countLines(String text, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: KrithaText.composerInput),
      textDirection: TextDirection.ltr,
      maxLines: KrithaDimensions.composerMaxLines + 1,
    )..layout(maxWidth: math.max(40, maxWidth));
    final wrapped = painter.computeLineMetrics().length;
    // Trailing newline must occupy a line even if text painter reports no glyphs.
    final explicit = '\n'.allMatches(text).length + 1;
    return math
        .max(wrapped, explicit)
        .clamp(1, KrithaDimensions.composerMaxLines + 1);
  }

  @override
  Widget build(BuildContext context) {
    // Mirror external draft updates and focus.
    ref.listen(composerProvider.select((state) => state.draftText), (
      previous,
      next,
    ) {
      if (next == _textController.text) return;
      _textController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      _focusNode.requestFocus();
    });

    final state = ref.watch(composerProvider);
    final chat = ref.watch(chatControllerProvider).value;
    final isBusy = chat?.sending ?? false;
    final hasContent = state.hasContent;
    final hasAttachments = state.hasAttachments;
    final isExpanded = widget.viewport.isWide || state.expandsFromContent;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom > 0
        ? 0.0
        : MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        KrithaSpacing.s12,
        KrithaSpacing.s6,
        KrithaSpacing.s12,
        KrithaSpacing.s12 + bottomInset,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // Measure at compact width to avoid widen/collapse layout jitter.
          final compactTextWidth = width - 140;
          final expandedTextWidth = width - 32;
          _scheduleMeasurement(
            text: state.draftText,
            compactWidth: compactTextWidth,
            expandedWidth: expandedTextWidth,
            effectiveExpanded: isExpanded,
          );

          final attachmentHeight = hasAttachments
              ? KrithaDimensions.attachmentPreviewHeight + KrithaSpacing.s8
              : 0.0;
          final availableHeight = MediaQuery.sizeOf(context).height;
          final maxInputHeight = math.min(
            24.0 * KrithaDimensions.composerMaxLines,
            math.max(48.0, availableHeight * 0.55 - 68 - attachmentHeight),
          );
          final inputAreaHeight = isExpanded
              ? (state.measuredLines * KrithaDimensions.composerLineHeight)
                    .clamp(KrithaDimensions.composerLineHeight, maxInputHeight)
              : 46.0;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.isEditing) ...[
                _EditingWarning(
                  onClose: () =>
                      ref.read(composerProvider.notifier).clearDraft(),
                ),
                SizedBox(height: KrithaSpacing.s12),
              ],
              KrithaGlassSurface(
                borderRadius: isExpanded ? KrithaRadius.xl : KrithaRadius.xl2,
                padding: isExpanded
                    ? EdgeInsets.fromLTRB(
                        KrithaSpacing.s10,
                        KrithaSpacing.s12,
                        KrithaSpacing.s10,
                        KrithaSpacing.s8,
                      )
                    : EdgeInsets.symmetric(
                        horizontal: KrithaSpacing.s8,
                        vertical: KrithaSpacing.s6,
                      ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasAttachments) ...[
                      ComposerAttachmentStrip(
                        attachments: state.attachments,
                        onRemove: (attachment) => ref
                            .read(composerProvider.notifier)
                            .removeAttachment(attachment.id),
                      ),
                      SizedBox(height: KrithaSpacing.s8),
                    ],
                    SizedBox(
                      height: inputAreaHeight,
                      child: Row(
                        crossAxisAlignment: isExpanded
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.center,
                        children: [
                          if (!isExpanded)
                            KeyedSubtree(
                              key: ValueKey('composer-plus'),
                              child: Builder(
                                builder: (buttonContext) => PlusButton(
                                  onTap: () =>
                                      showAttachmentMenu(buttonContext, ref),
                                ),
                              ),
                            ),
                          Expanded(
                            key: ValueKey('composer-input'),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: isExpanded ? KrithaSpacing.s6 : 0,
                              ),
                              child: TextField(
                                controller: _textController,
                                focusNode: _focusNode,
                                // Multiline to preserve line breaks; parent SizedBox bounds visible height.
                                minLines: 1,
                                maxLines: null,
                                keyboardType: TextInputType.multiline,
                                textInputAction: TextInputAction.newline,
                                textAlignVertical: isExpanded
                                    ? TextAlignVertical.top
                                    : TextAlignVertical.center,
                                style: KrithaText.composerInput,
                                cursorColor: KrithaColors.accentLightBlue,
                                decoration: InputDecoration(
                                  hintText: state.isImageGenerationMode
                                      ? 'Describe an image to generate…'
                                      : 'Ask Kritha...',
                                  hintStyle: TextStyle(
                                    color: KrithaColors.textMuted,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ),
                          if (!isExpanded) ...[
                            VoiceModeButton(onTap: _startDictation),
                            SizedBox(width: KrithaSpacing.s8),
                            ComposerActionButton(
                              isBusy: isBusy,
                              hasContent: hasContent,
                              compact: true,
                              onTap: () => _handleAction(isBusy, hasContent),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isExpanded) ...[
                      SizedBox(height: KrithaSpacing.s4),
                      SizedBox(
                        key: ValueKey('composer-bottom-row'),
                        height: KrithaDimensions.composerBottomRowHeight,
                        child: Row(
                          children: [
                            Builder(
                              builder: (buttonContext) => PlusButton(
                                onTap: () =>
                                    showAttachmentMenu(buttonContext, ref),
                              ),
                            ),
                            Spacer(),
                            VoiceModeButton(onTap: _startDictation),
                            SizedBox(width: KrithaSpacing.s8),
                            ComposerActionButton(
                              isBusy: isBusy,
                              hasContent: hasContent,
                              compact: false,
                              onTap: () => _handleAction(isBusy, hasContent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EditingWarning extends StatelessWidget {
  const _EditingWarning({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('editing-warning'),
      padding: EdgeInsets.symmetric(
        horizontal: KrithaSpacing.s16,
        vertical: KrithaSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: KrithaColors.bgSecondary,
        borderRadius: BorderRadius.circular(KrithaRadius.md),
        border: Border.all(color: KrithaColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: KrithaColors.composerShadow,
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          KrithaIcon(
            icon: HugeIcons.strokeRoundedInfo,
            size: KrithaIcons.sm,
            color: KrithaColors.textPrimary,
          ),
          SizedBox(width: KrithaSpacing.s8),
          Expanded(
            child: Text(
              'Editing this message will restart the conversation from here.',
              style: TextStyle(
                fontSize: KrithaText.sizeSm,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: KrithaSpacing.s8),
          Tooltip(
            message: 'Cancel editing',
            child: InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(KrithaRadius.full),
              child: Padding(
                padding: EdgeInsets.all(KrithaSpacing.s4),
                child: KrithaIcon(
                  icon: HugeIcons.strokeRoundedX,
                  size: KrithaIcons.sm,
                  color: KrithaColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
