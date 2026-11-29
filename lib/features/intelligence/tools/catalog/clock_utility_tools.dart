import 'dart:math';

import '../../models/tool_models.dart';
import '../device_tool_executor.dart';
import '../tool_registry.dart';

// Registers deterministic time, alarm, timer, stopwatch, and quick utility tools.
List<RegisteredTool> buildClockUtilityTools() => [
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'set_alarm',
      description:
          'Schedule a one-time or recurring alarm in the device Clock app. Dispatches AlarmClock.ACTION_SET_ALARM with 24-hour time, optional label, and weekday recurrence.',
      parameters: {
        'type': 'object',
        'properties': {
          'hour': {'type': 'integer', 'description': 'hour (range: 0 to 23)'},
          'minute': {
            'type': 'integer',
            'description': 'minute (range: 0 to 59)',
          },
          'label': {'type': 'string', 'description': 'label'},
          'days_of_week': {
            'type': 'array',
            'description': 'days of week',
            'items': {'type': 'integer'},
          },
          'vibrate': {
            'type': 'boolean',
            'description': 'vibrate (default: True)',
          },
        },
        'required': ['hour', 'minute'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^set\s+(?:an\s+)?alarm\s+(?:for|at)\s+(\d{1,2}):(\d{2})(?:\s*(am|pm))?$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          var hour = int.tryParse(m.group(1) ?? '') ?? 7;
          final minute = (int.tryParse(m.group(2) ?? '') ?? 0).clamp(0, 59);
          final period = (m.group(3) ?? '').toLowerCase();
          if (period == 'pm' && hour < 12) hour += 12;
          if (period == 'am' && hour == 12) hour = 0;
          return {'hour': hour.clamp(0, 23), 'minute': minute};
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('set_alarm'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'show_alarms',
      description:
          'Open the Clock alarms list to view configured alarms. Launches AlarmClock.ACTION_SHOW_ALARMS to display all scheduled alarms on the device.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(r'^(?:show|list)\s+(?:my\s+)?alarms$', caseSensitive: false),
      ),
    ],
    execute: (_) => unimplementedToolResult('show_alarms'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'dismiss_or_delete_alarm',
      description:
          'Dismiss, snooze, or delete an existing alarm by time, label, or next scheduled. Uses AlarmClock.ACTION_DISMISS_ALARM or ACTION_SNOOZE_ALARM with conditional target matching.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: dismiss, snooze, delete)',
            'enum': ['dismiss', 'snooze', 'delete'],
          },
          'search_mode': {
            'type': 'string',
            'description':
                'search mode (allowed values: next_alarm, by_time, by_label, all)',
            'enum': ['next_alarm', 'by_time', 'by_label', 'all'],
          },
          'hour': {'type': 'integer', 'description': 'hour (range: 0 to 23)'},
          'minute': {
            'type': 'integer',
            'description': 'minute (range: 0 to 59)',
          },
          'label': {'type': 'string', 'description': 'label'},
        },
        'required': ['action', 'search_mode'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(dismiss|snooze|delete|cancel)\s+(?:the\s+)?(?:next\s+)?alarm$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          final raw = (m.group(1) ?? 'dismiss').toLowerCase();
          return {
            'action': raw == 'cancel' ? 'delete' : raw,
            'search_mode': 'next_alarm',
          };
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('dismiss_or_delete_alarm'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'set_timer',
      description:
          'Start a countdown timer for a specified number of seconds. Dispatches AlarmClock.ACTION_SET_TIMER with duration_seconds and optional label.',
      parameters: {
        'type': 'object',
        'properties': {
          'duration_seconds': {
            'type': 'integer',
            'description': 'duration seconds (range: 1 to )',
          },
          'label': {'type': 'string', 'description': 'label'},
          'skip_ui': {
            'type': 'boolean',
            'description': 'skip ui (default: True)',
          },
        },
        'required': ['duration_seconds'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^set\s+(?:a\s+)?timer\s+for\s+(\d+)\s*(seconds?|secs?|minutes?|mins?|hours?|hrs?)$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          final value = int.tryParse(m.group(1) ?? '') ?? 1;
          final unit = (m.group(2) ?? 'seconds').toLowerCase();
          final multiplier = unit.startsWith('h')
              ? 3600
              : unit.startsWith('m')
              ? 60
              : 1;
          return {'duration_seconds': (value * multiplier).clamp(1, 86400)};
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('set_timer'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'manage_timer',
      description:
          'View, pause, resume, or cancel active countdown timers. Manages running timers in the system Clock app via AlarmClock timer intents.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: show, pause, resume, cancel)',
            'enum': ['show', 'pause', 'resume', 'cancel'],
          },
          'label': {'type': 'string', 'description': 'label'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(show|pause|resume|cancel)\s+(?:the\s+)?timer$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'action': (m.group(1) ?? 'show').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('manage_timer'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'control_stopwatch',
      description:
          'Open, start, stop, lap, or reset the device stopwatch. Controls elapsed-time stopwatch tracking in the Clock application.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: open, start, stop, lap, reset)',
            'enum': ['open', 'start', 'stop', 'lap', 'reset'],
          },
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(open|start|stop|lap|reset)\s+(?:the\s+)?stopwatch$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'action': (m.group(1) ?? 'open').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('control_stopwatch'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'get_current_time',
      description: 'Return the current local device time.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    runningStatus: 'Checking current time',
    completedStatus: 'Checked current time',
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:what\s+time\s+is\s+it|current\s+time|tell\s+me\s+the\s+time)\??$',
          caseSensitive: false,
        ),
      ),
    ],
    execute: (_) {
      final now = DateTime.now();
      return {
        'time':
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
        'iso': now.toIso8601String(),
      };
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'get_current_date',
      description: 'Return the current local calendar date.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    runningStatus: 'Checking current date',
    completedStatus: 'Checked current date',
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:what(?:\s+is|\x27s)\s+(?:today\x27s\s+)?date|current\s+date)\??$',
          caseSensitive: false,
        ),
      ),
    ],
    execute: (_) {
      final now = DateTime.now();
      return {
        'date':
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
        'weekday': now.weekday,
      };
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'flip_coin',
      description: 'Flip a fair two-sided coin and return heads or tails.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    runningStatus: 'Flipping a coin',
    completedStatus: 'Flipped a coin',
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(r'^flip\s+a?\s*coin$', caseSensitive: false),
      ),
    ],
    execute: (_) => {'result': Random().nextBool() ? 'heads' : 'tails'},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'generate_random_number',
      description: 'Generate a random integer between min and max inclusive.',
      parameters: {
        'type': 'object',
        'properties': {
          'min': {'type': 'integer', 'description': 'minimum value'},
          'max': {'type': 'integer', 'description': 'maximum value'},
        },
        'required': ['min', 'max'],
      },
    ),
    tier: ToolTier.deterministic,
    runningStatus: 'Generating random number',
    completedStatus: 'Generated random number',
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:pick|generate)\s+a?\s*random\s+number\s+between\s+(-?\d+)\s+and\s+(-?\d+)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'min': int.tryParse(m.group(1) ?? '') ?? 1,
          'max': int.tryParse(m.group(2) ?? '') ?? 100,
        },
      ),
    ],
    execute: (call) {
      final a = (call.arguments['min'] as num?)?.toInt() ?? 1;
      final b = (call.arguments['max'] as num?)?.toInt() ?? 100;
      final low = min(a, b);
      final high = max(a, b);
      return {'value': low + Random().nextInt(high - low + 1)};
    },
  ),
];
