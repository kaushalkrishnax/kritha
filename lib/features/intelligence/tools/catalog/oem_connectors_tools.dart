import '../../models/tool_models.dart';
import '../tool_registry.dart';

// Registers OEM-specific productivity and device app connectors.
List<RegisteredTool> buildOemConnectorTools() => [
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_samsung_notes',
      description:
          'Create, search, or append notes inside the native Samsung Notes app on Galaxy devices. OEM connector for Samsung Galaxy Notes content provider and action intents.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, search, append)',
            'enum': ['create', 'search', 'append'],
          },
          'title': {'type': 'string', 'description': 'title'},
          'content': {'type': 'string', 'description': 'content'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'oem_samsung_notes', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_samsung_calendar',
      description:
          'Create, list, or delete events inside Samsung Calendar. OEM connector targeting Samsung Galaxy Calendar local and synced schedules.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, list, delete)',
            'enum': ['create', 'list', 'delete'],
          },
          'title': {'type': 'string', 'description': 'title'},
          'start_iso': {'type': 'string', 'description': 'start iso'},
          'end_iso': {'type': 'string', 'description': 'end iso'},
          'event_id': {'type': 'string', 'description': 'event id'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'oem_samsung_calendar',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_samsung_reminder',
      description:
          'Create, list, or complete to-do items in Samsung Reminder. OEM connector for Samsung Galaxy Reminder tasks and time/location alerts.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, list, complete)',
            'enum': ['create', 'list', 'complete'],
          },
          'title': {'type': 'string', 'description': 'title'},
          'due_iso': {'type': 'string', 'description': 'due iso'},
          'reminder_id': {'type': 'string', 'description': 'reminder id'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'oem_samsung_reminder',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_samsung_clock',
      description:
          'Manage alarms and timers directly in Samsung Clock. OEM connector for Samsung One UI Clock alarms, timers, and world clock.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: set_alarm, set_timer, list)',
            'enum': ['set_alarm', 'set_timer', 'list'],
          },
          'value': {'type': 'string', 'description': 'value'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'oem_samsung_clock', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_samsung_gallery',
      description:
          'Search photos, screenshots, and albums in Samsung Gallery. OEM connector for Samsung Gallery semantic tags, albums, and media URIs.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {'type': 'string', 'description': 'query'},
        },
        'required': ['query'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'oem_samsung_gallery',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_oneplus_notes',
      description:
          'Create or search notes in OnePlus OxygenOS Notes. OEM connector for native OnePlus Notes memos and checklists.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, search)',
            'enum': ['create', 'search'],
          },
          'title': {'type': 'string', 'description': 'title'},
          'content': {'type': 'string', 'description': 'content'},
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'oem_oneplus_notes', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_oppo_notes_calendar',
      description:
          'Create or search entries in OPPO ColorOS Notes, Calendar, and Mind Space. OEM connector for OPPO ColorOS productivity apps and Mind Space memory hub.',
      parameters: {
        'type': 'object',
        'properties': {
          'app': {
            'type': 'string',
            'description':
                'app (allowed values: notes, calendar, mind_space)',
            'enum': ['notes', 'calendar', 'mind_space'],
          },
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, search)',
            'enum': ['create', 'search'],
          },
          'payload': {'type': 'string', 'description': 'payload'},
        },
        'required': ['app', 'action', 'payload'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'oem_oppo_notes_calendar',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_xiaomi_notes_calendar',
      description:
          'Create or search notes and events in Xiaomi HyperOS / MIUI Notes and Calendar. OEM connector for Xiaomi, Redmi, and POCO native Notes and Calendar apps.',
      parameters: {
        'type': 'object',
        'properties': {
          'app': {
            'type': 'string',
            'description': 'app (allowed values: notes, calendar)',
            'enum': ['notes', 'calendar'],
          },
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, search)',
            'enum': ['create', 'search'],
          },
          'payload': {'type': 'string', 'description': 'payload'},
        },
        'required': ['app', 'action', 'payload'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'oem_xiaomi_notes_calendar',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_honor_notes_calendar',
      description:
          'Create or search items in HONOR MagicOS Notes and Calendar. OEM connector for HONOR native Notes and Calendar applications.',
      parameters: {
        'type': 'object',
        'properties': {
          'app': {
            'type': 'string',
            'description': 'app (allowed values: notes, calendar)',
            'enum': ['notes', 'calendar'],
          },
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, search)',
            'enum': ['create', 'search'],
          },
          'payload': {'type': 'string', 'description': 'payload'},
        },
        'required': ['app', 'action', 'payload'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'oem_honor_notes_calendar',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'oem_lenovo_tecno_connectors',
      description:
          'Create or search entries in Lenovo Notes or TECNO HiOS Calendar. OEM connector for Lenovo ZUI Notes and TECNO HiOS Calendar apps.',
      parameters: {
        'type': 'object',
        'properties': {
          'app': {
            'type': 'string',
            'description':
                'app (allowed values: lenovo_notes, tecno_calendar)',
            'enum': ['lenovo_notes', 'tecno_calendar'],
          },
          'action': {
            'type': 'string',
            'description': 'action (allowed values: create, search)',
            'enum': ['create', 'search'],
          },
          'payload': {'type': 'string', 'description': 'payload'},
        },
        'required': ['app', 'action', 'payload'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'oem_lenovo_tecno_connectors',
      ...call.arguments,
    },
  ),
];
