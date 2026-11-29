import 'package:material_ui/material_ui.dart';

import '../../../../data/app_database.dart';

class ActiveToolMention {
  const ActiveToolMention({
    required this.start,
    required this.end,
    required this.query,
  });

  final int start;
  final int end;
  final String query;
}

class ToolMentionHelper {
  static final RegExp _whitespace = RegExp(r'\s');
  static final RegExp _rightBoundary = RegExp(r'^(?:\s|[.,!?;:]|$)');

  static ActiveToolMention? detectActiveMention(TextEditingValue value) {
    final selection = value.selection;
    if (!selection.isValid || !selection.isCollapsed) return null;
    final text = value.text;
    final cursor = selection.baseOffset;
    if (cursor <= 0 || cursor > text.length) return null;
    if (cursor < text.length && !_whitespace.hasMatch(text[cursor])) {
      return null;
    }

    var i = cursor - 1;
    while (i >= 0 && !_whitespace.hasMatch(text[i])) {
      i--;
    }
    final start = i + 1;
    if (start >= cursor || text[start] != '@') return null;

    return ActiveToolMention(
      start: start,
      end: cursor,
      query: text.substring(start + 1, cursor),
    );
  }

  static List<ToolRow> orderAbstractTools(
    List<ToolRow> tools,
    List<String> recentIds,
  ) {
    final rank = <String, int>{};
    for (var i = 0; i < recentIds.length; i++) {
      rank.putIfAbsent(recentIds[i], () => i);
    }
    final ordered = [
      for (final tool in tools)
        if (tool.enabled && tool.isAbstract && !tool.isInternal) tool,
    ];
    ordered.sort((a, b) {
      final aRank = rank[a.id];
      final bRank = rank[b.id];
      if (aRank != null && bRank != null) return aRank.compareTo(bRank);
      if (aRank != null) return -1;
      if (bRank != null) return 1;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
    return ordered;
  }

  static List<ToolRow> filterAndRank(
    List<ToolRow> orderedAbstractTools,
    String query,
    List<String> recentIds,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return orderedAbstractTools;

    final rank = <String, int>{};
    for (var i = 0; i < recentIds.length; i++) {
      rank.putIfAbsent(recentIds[i], () => i);
    }

    final scored = <(ToolRow, double)>[];
    for (final tool in orderedAbstractTools) {
      final id = tool.id.toLowerCase();
      final name = tool.displayName.toLowerCase();
      final desc = tool.description.toLowerCase();
      final cmds = tool.commonCommandsJson.toLowerCase();
      final matches =
          id.contains(q) ||
          name.contains(q) ||
          desc.contains(q) ||
          cmds.contains(q);
      if (!matches) continue;

      var score = 0.0;
      if (name == q || id == q) {
        score += 100;
      } else if (name.startsWith(q)) {
        score += 60;
      } else if (id.startsWith(q)) {
        score += 50;
      } else if (name.contains(q)) {
        score += 30;
      } else if (id.contains(q)) {
        score += 20;
      } else {
        score += 5;
      }
      final r = rank[tool.id];
      if (r != null) {
        score += (50 - r).clamp(1, 50) * 0.1;
      }
      scored.add((tool, score));
    }

    scored.sort((a, b) {
      final cmp = b.$2.compareTo(a.$2);
      if (cmp != 0) return cmp;
      return a.$1.displayName.toLowerCase().compareTo(
        b.$1.displayName.toLowerCase(),
      );
    });
    return [for (final item in scored) item.$1];
  }

  static String toCanonical(String displayText, List<ToolRow> abstractTools) {
    if (displayText.isEmpty || !displayText.contains('@')) return displayText;
    final sorted = [...abstractTools]
      ..sort((a, b) => b.displayName.length.compareTo(a.displayName.length));
    final buffer = StringBuffer();
    var i = 0;
    while (i < displayText.length) {
      if (displayText[i] == '@' &&
          (i == 0 || _whitespace.hasMatch(displayText[i - 1]))) {
        ToolRow? matched;
        for (final tool in sorted) {
          final token = '@${tool.displayName}';
          if (displayText.startsWith(token, i)) {
            final after = i + token.length;
            if (after == displayText.length ||
                _rightBoundary.hasMatch(displayText[after])) {
              matched = tool;
              break;
            }
          }
        }
        if (matched != null) {
          buffer.write('@${matched.id}');
          i += matched.displayName.length + 1;
          continue;
        }
      }
      buffer.write(displayText[i]);
      i++;
    }
    return buffer.toString();
  }

  static String toDisplay(String canonicalText, List<ToolRow> abstractTools) {
    if (canonicalText.isEmpty || !canonicalText.contains('@')) {
      return canonicalText;
    }
    final byId = {for (final t in abstractTools) t.id: t};
    final pattern = RegExp(
      r'(^|\s)@([a-z][a-z0-9_]{1,63})(?=\s|$|[.,!?;:])',
    );
    return canonicalText.replaceAllMapped(pattern, (m) {
      final prefix = m.group(1) ?? '';
      final id = m.group(2) ?? '';
      final tool = byId[id];
      if (tool == null) return m.group(0)!;
      return '$prefix@${tool.displayName}';
    });
  }

  static TextSpan buildMentionTextSpan({
    required String text,
    required List<ToolRow> abstractTools,
    required TextStyle? baseStyle,
    required TextStyle mentionStyle,
    bool translateIds = false,
  }) {
    final rendered = translateIds ? toDisplay(text, abstractTools) : text;
    if (rendered.isEmpty || !rendered.contains('@') || abstractTools.isEmpty) {
      return TextSpan(text: rendered, style: baseStyle);
    }

    final sorted = [...abstractTools]
      ..sort((a, b) => b.displayName.length.compareTo(a.displayName.length));
    final spans = <InlineSpan>[];
    var plainStart = 0;
    var i = 0;

    while (i < rendered.length) {
      if (rendered[i] == '@' &&
          (i == 0 || _whitespace.hasMatch(rendered[i - 1]))) {
        ToolRow? matched;
        for (final tool in sorted) {
          final token = '@${tool.displayName}';
          if (rendered.startsWith(token, i)) {
            final after = i + token.length;
            if (after == rendered.length ||
                _rightBoundary.hasMatch(rendered[after])) {
              matched = tool;
              break;
            }
          }
        }
        if (matched != null) {
          if (i > plainStart) {
            spans.add(
              TextSpan(text: rendered.substring(plainStart, i), style: baseStyle),
            );
          }
          final end = i + matched.displayName.length + 1;
          spans.add(
            TextSpan(
              text: rendered.substring(i, end),
              style: (baseStyle ?? const TextStyle()).merge(mentionStyle),
            ),
          );
          i = end;
          plainStart = end;
          continue;
        }
      }
      i++;
    }

    if (plainStart < rendered.length) {
      spans.add(
        TextSpan(text: rendered.substring(plainStart), style: baseStyle),
      );
    }

    return TextSpan(style: baseStyle, children: spans);
  }
}
