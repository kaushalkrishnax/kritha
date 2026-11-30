import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/providers.dart';
import '../../../../core/responsive.dart';
import '../../../../core/theme.dart';
import '../../../../data/app_database.dart';
import '../../../../widgets/glass_surface.dart';
import '../../../intelligence/providers/providers.dart';
import '../../chat_controller.dart';
import '../../dictation_controller.dart';
import '../../live_talk_controller.dart';
import '../attachment_view.dart';
import 'composer_controller.dart';
import 'composer_controls.dart';
import 'tool_mention_helper.dart';

class MentionTextEditingController extends TextEditingController {
  MentionTextEditingController({super.text});

  List<ToolRow> abstractTools = const [];

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    return ToolMentionHelper.buildMentionTextSpan(
      text: text,
      abstractTools: abstractTools,
      baseStyle: style,
      mentionStyle: TextStyle(
        color: KrithaColors.mentionText,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Normal text composer; single TextField preserved across layouts.
class NormalComposer extends ConsumerStatefulWidget {
  const NormalComposer({
    super.key,
    required this.viewport,
    this.fromOverlay = false,
  });

  final KrithaViewport viewport;
  final bool fromOverlay;

  @override
  ConsumerState<NormalComposer> createState() => _NormalComposerState();
}

class _NormalComposerState extends ConsumerState<NormalComposer> {
  late final MentionTextEditingController _textController;
  late final FocusNode _focusNode;

  double? _pendingWidth;
  int? _pendingLines;
  bool? _pendingExpanded;

  ActiveToolMention? _activeMention;
  String? _lastMentionQuery;
  bool _dismissedMention = false;
  int _highlightedIndex = 0;
  List<ToolRow> _abstractTools = const [];
  List<String> _recentToolIds = const [];
  bool _syncingFromProvider = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'composer-input',
      onKeyEvent: _handleKeyEvent,
    );
    final initialTools = ref.read(abstractToolsProvider);
    _abstractTools = initialTools;
    _recentToolIds =
        ref.read(recentlyUsedToolIdsProvider).value ?? const <String>[];
    // Draft lives in provider to survive Live Talk transitions.
    _textController = MentionTextEditingController(
      text: ToolMentionHelper.toDisplay(
        ref.read(composerProvider).draftText,
        initialTools,
      ),
    )
      ..abstractTools = initialTools
      ..addListener(_onTextChanged);
    ref.listenManual<String>(
      composerProvider.select((s) => s.draftText),
      (_, next) {
        final currentCanonical = ToolMentionHelper.toCanonical(
          _textController.text,
          _abstractTools,
        );
        if (currentCanonical != next) {
          final display = ToolMentionHelper.toDisplay(next, _abstractTools);
          _syncingFromProvider = true;
          _textController.value = TextEditingValue(
            text: display,
            selection: TextSelection.collapsed(offset: display.length),
          );
          _syncingFromProvider = false;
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

  List<ToolRow> get _filteredMentionTools {
    final mention = _activeMention;
    if (mention == null || _dismissedMention) return const [];
    final ordered = ToolMentionHelper.orderAbstractTools(
      _abstractTools,
      _recentToolIds,
    );
    return ToolMentionHelper.filterAndRank(
      ordered,
      mention.query,
      _recentToolIds,
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final filtered = _filteredMentionTools;
    if (filtered.isEmpty) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _highlightedIndex = (_highlightedIndex + 1) % filtered.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _highlightedIndex =
            (_highlightedIndex - 1 + filtered.length) % filtered.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(() => _dismissedMention = true);
      return KeyEventResult.handled;
    }
    if ((event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
        !HardwareKeyboard.instance.isShiftPressed) {
      final index = _highlightedIndex.clamp(0, filtered.length - 1);
      _selectToolMention(filtered[index]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onTextChanged() {
    final mention = ToolMentionHelper.detectActiveMention(_textController.value);
    final mentionChanged =
        mention?.start != _activeMention?.start ||
        mention?.query != _lastMentionQuery;
    if (mention != _activeMention || mentionChanged) {
      setState(() {
        _activeMention = mention;
        if (mention == null) {
          _dismissedMention = false;
          _lastMentionQuery = null;
          _highlightedIndex = 0;
        } else if (mention.query != _lastMentionQuery ||
            mention.start != _activeMention?.start) {
          _dismissedMention = false;
          _lastMentionQuery = mention.query;
          _highlightedIndex = 0;
        }
      });
    }
    if (_syncingFromProvider) return;
    final canonical = ToolMentionHelper.toCanonical(
      _textController.text,
      _abstractTools,
    );
    if (canonical != ref.read(composerProvider).draftText) {
      ref.read(composerProvider.notifier).setDraftText(canonical);
    }
  }

  void _selectToolMention(ToolRow tool) {
    final mention = _activeMention;
    if (mention == null) return;
    final text = _textController.text;
    final insertion = '@${tool.displayName} ';
    final updated =
        text.substring(0, mention.start) +
        insertion +
        text.substring(mention.end);
    final nextOffset = mention.start + insertion.length;

    setState(() {
      _activeMention = null;
      _lastMentionQuery = null;
      _dismissedMention = false;
      _highlightedIndex = 0;
    });

    _textController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
    if (!_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
    unawaited(
      ref.read(databaseProvider).recordToolUsage(tool.id).then((_) {
        if (mounted) ref.invalidate(recentlyUsedToolIdsProvider);
      }),
    );
  }

  Future<void> _send() async {
    final state = ref.read(composerProvider);
    final chat = ref.read(chatControllerProvider).value;
    if (chat?.sending ?? false) return;
    if (!state.hasContent) return;

    final text = ToolMentionHelper.toCanonical(
      _textController.text,
      _abstractTools,
    );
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
          fromOverlay: widget.fromOverlay,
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
    final abstractTools = ref.watch(abstractToolsProvider);
    final recentIds =
        ref.watch(recentlyUsedToolIdsProvider).value ?? const <String>[];
    _abstractTools = abstractTools;
    _recentToolIds = recentIds;
    _textController.abstractTools = abstractTools;

    final state = ref.watch(composerProvider);
    final chat = ref.watch(chatControllerProvider).value;
    final isBusy = chat?.sending ?? false;
    final hasContent = state.hasContent;
    final hasAttachments = state.hasAttachments;
    final isExpanded = widget.viewport.isWide || state.expandsFromContent;
    final mentionTools = _filteredMentionTools;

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
            text: _textController.text,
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
              if (mentionTools.isNotEmpty) ...[
                _ToolMentionMenu(
                  tools: mentionTools,
                  highlightedIndex: _highlightedIndex.clamp(
                    0,
                    mentionTools.length - 1,
                  ),
                  onSelect: _selectToolMention,
                ),
                SizedBox(height: KrithaSpacing.s8),
              ],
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

class _ToolMentionMenu extends StatelessWidget {
  const _ToolMentionMenu({
    required this.tools,
    required this.highlightedIndex,
    required this.onSelect,
  });

  final List<ToolRow> tools;
  final int highlightedIndex;
  final ValueChanged<ToolRow> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('tool-mention-menu'),
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        color: KrithaColors.bgPrimary,
        borderRadius: BorderRadius.circular(KrithaRadius.md),
        border: Border.all(color: KrithaColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: KrithaColors.menuShadow,
            offset: const Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s4),
        itemCount: tools.length,
        itemBuilder: (context, index) {
          final tool = tools[index];
          final focused = index == highlightedIndex;
          return Material(
            key: ValueKey('tool-mention-item-${tool.id}'),
            color: focused
                ? KrithaColors.accentBlue.withValues(alpha: 0.14)
                : Colors.transparent,
            child: InkWell(
              onTap: () => onSelect(tool),
              mouseCursor: SystemMouseCursors.click,
              splashColor: KrithaColors.contextMenuPressed,
              highlightColor: KrithaColors.contextMenuPressed,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: KrithaSpacing.s14,
                  vertical: KrithaSpacing.s10,
                ),
                child: Row(
                  children: [
                    KrithaIcon(
                      icon: HugeIcons.strokeRoundedWrench01,
                      size: KrithaIcons.sm,
                      color: focused
                          ? KrithaColors.mentionText
                          : KrithaColors.iconMuted,
                    ),
                    SizedBox(width: KrithaSpacing.s10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tool.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: KrithaText.sizeSm,
                              fontWeight: FontWeight.w600,
                              color: focused
                                  ? KrithaColors.mentionText
                                  : KrithaColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: KrithaSpacing.s2),
                          Text(
                            tool.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
              ),
            ),
          );
        },
      ),
    );
  }
}
