String formatActivityToolName(String id) {
  final words = id.split('_').where((w) => w.isNotEmpty);
  return words
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

String formatActivityDuration(int ms) {
  final totalSeconds = (ms / 1000).round().clamp(0, 86400);
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '${m}m ${s}s';
}

enum ActivityItemKind { thinking, tool }

/// Single chronological step inside a multi-turn [ChatActivity].
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.kind,
    this.thinkingText = '',
    this.toolId = '',
    this.toolDisplayName = '',
    this.callId,
    this.runningStatus = '',
    this.completedStatus = '',
    this.arguments = const <String, dynamic>{},
    this.output,
    this.isError = false,
    this.isCompleted = false,
  });

  final String id;
  final ActivityItemKind kind;
  final String thinkingText;
  final String toolId;
  final String toolDisplayName;
  final String? callId;
  final String runningStatus;
  final String completedStatus;
  final Map<String, dynamic> arguments;
  final Map<String, dynamic>? output;
  final bool isError;
  final bool isCompleted;

  String get resolvedDisplayName => toolDisplayName.trim().isNotEmpty
      ? toolDisplayName.trim()
      : formatActivityToolName(toolId);

  ActivityItem copyWith({
    String? id,
    ActivityItemKind? kind,
    String? thinkingText,
    String? toolId,
    String? toolDisplayName,
    String? callId,
    String? runningStatus,
    String? completedStatus,
    Map<String, dynamic>? arguments,
    Map<String, dynamic>? output,
    bool? isError,
    bool? isCompleted,
  }) {
    return ActivityItem(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      thinkingText: thinkingText ?? this.thinkingText,
      toolId: toolId ?? this.toolId,
      toolDisplayName: toolDisplayName ?? this.toolDisplayName,
      callId: callId ?? this.callId,
      runningStatus: runningStatus ?? this.runningStatus,
      completedStatus: completedStatus ?? this.completedStatus,
      arguments: arguments ?? this.arguments,
      output: output ?? this.output,
      isError: isError ?? this.isError,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    if (thinkingText.isNotEmpty) 'thinkingText': thinkingText,
    if (toolId.isNotEmpty) 'toolId': toolId,
    if (toolDisplayName.isNotEmpty) 'toolDisplayName': toolDisplayName,
    if (callId != null) 'callId': callId,
    if (runningStatus.isNotEmpty) 'runningStatus': runningStatus,
    if (completedStatus.isNotEmpty) 'completedStatus': completedStatus,
    if (arguments.isNotEmpty) 'arguments': arguments,
    if (output != null) 'output': output,
    if (isError) 'isError': isError,
    'isCompleted': isCompleted,
  };

  factory ActivityItem.fromJson(Map<String, dynamic> json) {
    final rawArgs = json['arguments'];
    final rawOut = json['output'];
    return ActivityItem(
      id: json['id'] as String? ?? '',
      kind: ActivityItemKind.values.firstWhere(
        (v) => v.name == json['kind'],
        orElse: () => ActivityItemKind.thinking,
      ),
      thinkingText: json['thinkingText'] as String? ?? '',
      toolId: json['toolId'] as String? ?? '',
      toolDisplayName: json['toolDisplayName'] as String? ?? '',
      callId: json['callId'] as String?,
      runningStatus: json['runningStatus'] as String? ?? '',
      completedStatus: json['completedStatus'] as String? ?? '',
      arguments: rawArgs is Map
          ? {for (final e in rawArgs.entries) '${e.key}': e.value}
          : const <String, dynamic>{},
      output: rawOut is Map
          ? {for (final e in rawOut.entries) '${e.key}': e.value}
          : null,
      isError: json['isError'] as bool? ?? false,
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }
}

/// Expandable checkpoint holding ordered thinking and tool executions prior to a response.
class ChatActivity {
  const ChatActivity({
    required this.id,
    this.items = const <ActivityItem>[],
    this.isCompleted = false,
    this.isExpanded = false,
    this.spicyLine,
    this.elapsedMs = 0,
    this.startedAtMs,
  });

  final String id;
  final List<ActivityItem> items;
  final bool isCompleted;
  final bool isExpanded;
  final String? spicyLine;
  final int elapsedMs;
  final int? startedAtMs;

  bool get hasThinking =>
      items.any((item) => item.kind == ActivityItemKind.thinking);

  bool get hasTools => items.any((item) => item.kind == ActivityItemKind.tool);

  List<ActivityItem> get toolItems =>
      items.where((item) => item.kind == ActivityItemKind.tool).toList();

  ActivityItem? get activeItem {
    for (var i = items.length - 1; i >= 0; i--) {
      if (!items[i].isCompleted) return items[i];
    }
    return items.isEmpty ? null : items.last;
  }

  String get headerTitle {
    if (!isCompleted) {
      final current = activeItem;
      if (current == null) return 'Working';
      if (current.kind == ActivityItemKind.tool) {
        return current.isCompleted
            ? (current.completedStatus.isNotEmpty
                  ? current.completedStatus
                  : 'Called tool: ${current.toolId}')
            : (current.runningStatus.isNotEmpty
                  ? current.runningStatus
                  : 'Calling tool: ${current.toolId}');
      }
      return spicyLine ?? 'Working';
    }
    final tools = toolItems;
    if (hasThinking && tools.isNotEmpty) {
      return 'Worked for ${formatActivityDuration(elapsedMs)}';
    }
    if (tools.length == 1) {
      return 'Used ${tools.single.resolvedDisplayName}';
    }
    if (tools.length > 1) {
      return 'Used ${tools.length} tools';
    }
    return 'Thought for ${formatActivityDuration(elapsedMs)}';
  }

  ChatActivity copyWith({
    String? id,
    List<ActivityItem>? items,
    bool? isCompleted,
    bool? isExpanded,
    String? spicyLine,
    int? elapsedMs,
    int? startedAtMs,
  }) {
    return ChatActivity(
      id: id ?? this.id,
      items: items ?? this.items,
      isCompleted: isCompleted ?? this.isCompleted,
      isExpanded: isExpanded ?? this.isExpanded,
      spicyLine: spicyLine ?? this.spicyLine,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      startedAtMs: startedAtMs ?? this.startedAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'items': [for (final item in items) item.toJson()],
    'isCompleted': isCompleted,
    if (spicyLine != null) 'spicyLine': spicyLine,
    if (elapsedMs > 0) 'elapsedMs': elapsedMs,
  };

  factory ChatActivity.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return ChatActivity(
      id: json['id'] as String? ?? '',
      items: rawItems is List
          ? [
              for (final item in rawItems)
                if (item is Map)
                  ActivityItem.fromJson({
                    for (final e in item.entries) '${e.key}': e.value,
                  }),
            ]
          : const <ActivityItem>[],
      isCompleted: json['isCompleted'] as bool? ?? true,
      isExpanded: false,
      spicyLine: json['spicyLine'] as String?,
      elapsedMs: (json['elapsedMs'] as num?)?.toInt() ?? 0,
    );
  }
}

enum ChatSegmentKind { activity, text }

/// Ordered block inside an assistant reply (either an activity checkpoint or visible text).
class ChatSegment {
  const ChatSegment.activity(this.activity)
    : kind = ChatSegmentKind.activity,
      text = '';

  const ChatSegment.text(this.text)
    : kind = ChatSegmentKind.text,
      activity = null;

  final ChatSegmentKind kind;
  final ChatActivity? activity;
  final String text;

  Map<String, dynamic> toJson() => switch (kind) {
    ChatSegmentKind.activity => {
      'kind': 'activity',
      'activity': activity?.toJson(),
    },
    ChatSegmentKind.text => {'kind': 'text', 'text': text},
  };

  factory ChatSegment.fromJson(Map<String, dynamic> json) {
    if (json['kind'] == 'activity' && json['activity'] is Map) {
      final raw = json['activity'] as Map;
      return ChatSegment.activity(
        ChatActivity.fromJson({
          for (final e in raw.entries) '${e.key}': e.value,
        }),
      );
    }
    return ChatSegment.text(json['text'] as String? ?? '');
  }
}
