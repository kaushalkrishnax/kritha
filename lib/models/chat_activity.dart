enum ActivityItemKind { thinking, tool }

/// Single chronological step inside a multi-turn [ChatActivity].
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.kind,
    this.thinkingText = '',
    this.toolId = '',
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
  final String? callId;
  final String runningStatus;
  final String completedStatus;
  final Map<String, dynamic> arguments;
  final Map<String, dynamic>? output;
  final bool isError;
  final bool isCompleted;

  ActivityItem copyWith({
    String? id,
    ActivityItemKind? kind,
    String? thinkingText,
    String? toolId,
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
  });

  final String id;
  final List<ActivityItem> items;
  final bool isCompleted;
  final bool isExpanded;
  final String? spicyLine;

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
    final toolItems = items
        .where((item) => item.kind == ActivityItemKind.tool)
        .toList();
    if (toolItems.isEmpty) return 'Thought';
    if (toolItems.length == 1) {
      final only = toolItems.single;
      return only.completedStatus.isNotEmpty
          ? only.completedStatus
          : 'Called tool: ${only.toolId}';
    }
    return 'Used ${toolItems.length} tools';
  }

  ChatActivity copyWith({
    String? id,
    List<ActivityItem>? items,
    bool? isCompleted,
    bool? isExpanded,
    String? spicyLine,
  }) {
    return ChatActivity(
      id: id ?? this.id,
      items: items ?? this.items,
      isCompleted: isCompleted ?? this.isCompleted,
      isExpanded: isExpanded ?? this.isExpanded,
      spicyLine: spicyLine ?? this.spicyLine,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'items': [for (final item in items) item.toJson()],
    'isCompleted': isCompleted,
    if (spicyLine != null) 'spicyLine': spicyLine,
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
