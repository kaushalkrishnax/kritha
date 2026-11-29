import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

// Google-style floating-label form input matching the Flexiyo AuthTextField
// animation, grey label/border palette, 14px radius, and padding.
class KrithaFormField extends StatefulWidget {
  const KrithaFormField({
    super.key,
    required this.label,
    required this.controller,
    this.leading,
    this.trailing,
    this.height,
    this.borderRadius,
    this.obscureText = false,
    this.textInputAction = TextInputAction.next,
    this.keyboardType = TextInputType.text,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.errorText,
    this.onSubmitted,
    this.onChanged,
    this.focusNode,
  });

  final String label;
  final TextEditingController controller;
  final Widget? leading;
  final Widget? trailing;
  final double? height;
  final BorderRadius? borderRadius;
  final bool obscureText;
  final TextInputAction textInputAction;
  final TextInputType keyboardType;
  final bool autofocus;
  final bool enabled;
  final bool readOnly;
  final int maxLines;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  @override
  State<KrithaFormField> createState() => _KrithaFormFieldState();
}

class _KrithaFormFieldState extends State<KrithaFormField> {
  late FocusNode _focusNode;
  bool _ownsFocusNode = false;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _ownsFocusNode = true;
    }
    _focusNode.addListener(_handleStateChange);
    widget.controller.addListener(_handleStateChange);
  }

  @override
  void didUpdateWidget(covariant KrithaFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleStateChange);
      widget.controller.addListener(_handleStateChange);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      if (_ownsFocusNode) {
        _focusNode.removeListener(_handleStateChange);
        _focusNode.dispose();
      } else {
        oldWidget.focusNode?.removeListener(_handleStateChange);
      }
      if (widget.focusNode != null) {
        _focusNode = widget.focusNode!;
        _ownsFocusNode = false;
      } else {
        _focusNode = FocusNode();
        _ownsFocusNode = true;
      }
      _focusNode.addListener(_handleStateChange);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleStateChange);
    _focusNode.removeListener(_handleStateChange);
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _handleStateChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final isFloating = _focusNode.hasFocus || widget.controller.text.isNotEmpty;
    final isFocused = _focusNode.hasFocus && widget.enabled;

    final Color effectiveBorderColor;
    if (hasError) {
      effectiveBorderColor = const Color(0xFFED4956);
    } else if (!widget.enabled) {
      effectiveBorderColor =
          isDark ? KrithaColors.borderSubtle : const Color(0xFFE4E4E7);
    } else if (isFocused) {
      effectiveBorderColor = isDark
          ? Colors.white.withValues(alpha: 0.38)
          : Colors.black.withValues(alpha: 0.38);
    } else {
      effectiveBorderColor =
          isDark ? KrithaColors.borderStrong : const Color(0xFFDBDBDB);
    }

    final effectiveBoxColor = !widget.enabled
        ? (isDark ? KrithaColors.bgPrimary : const Color(0xFFF4F4F5))
        : (isDark ? KrithaColors.bgSurface : const Color(0xFFFAFAFA));
    final effectiveRadius = widget.borderRadius ?? BorderRadius.circular(14);
    final textColor = !widget.enabled
        ? KrithaColors.textMuted
        : (isDark ? Colors.white : const Color(0xFF18181B));
    final labelColor = hasError
        ? const Color(0xFFED4956)
        : (isDark ? const Color(0xFFA1A1AA) : const Color(0xFF71717A));

    final isMultiline = widget.maxLines > 1;
    final effectiveHeight = widget.height ?? (isMultiline ? null : 58.0);
    final double leftOffset = widget.leading != null ? 42.0 : 16.0;
    final double rightOffset = widget.trailing != null ? 46.0 : 16.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (widget.enabled && !_focusNode.hasFocus) {
              _focusNode.requestFocus();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: effectiveHeight,
            constraints: isMultiline
                ? const BoxConstraints(minHeight: 88.0)
                : null,
            decoration: BoxDecoration(
              color: effectiveBoxColor,
              borderRadius: effectiveRadius,
              border: Border.all(color: effectiveBorderColor, width: 1.0),
            ),
            child: Stack(
              children: [
                if (widget.leading != null)
                  Positioned(
                    left: 12,
                    top: 0,
                    bottom: 0,
                    child: Center(child: widget.leading!),
                  ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutCubic,
                  left: leftOffset,
                  top: isFloating ? 8 : 18.5,
                  right: rightOffset,
                  child: IgnorePointer(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        fontSize: isFloating ? 11.0 : 15.0,
                        fontWeight: FontWeight.w400,
                        letterSpacing: isFloating ? 0.1 : 0.0,
                        color: labelColor,
                        height: 1.2,
                      ),
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: leftOffset,
                    right: rightOffset,
                    top: isFloating ? 24 : 17,
                    bottom: isMultiline ? 12 : 8,
                  ),
                  child: Opacity(
                    opacity: isFloating ? 1.0 : 0.0,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      readOnly: widget.readOnly,
                      obscureText: widget.obscureText,
                      textInputAction: widget.textInputAction,
                      keyboardType: widget.keyboardType,
                      autofocus: widget.autofocus,
                      maxLines: widget.maxLines,
                      onSubmitted: widget.onSubmitted,
                      onChanged: widget.onChanged,
                      cursorColor: KrithaColors.accentBlue,
                      cursorWidth: 1.5,
                      cursorHeight: 18,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                        letterSpacing: -0.1,
                        height: 1.25,
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        filled: false,
                        fillColor: Colors.transparent,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                if (widget.trailing != null)
                  Positioned(
                    right: 10,
                    top: 0,
                    bottom: 0,
                    child: Center(child: widget.trailing!),
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              widget.errorText!,
              style: TextStyle(
                fontSize: KrithaText.size2xs,
                color: const Color(0xFFED4956),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
