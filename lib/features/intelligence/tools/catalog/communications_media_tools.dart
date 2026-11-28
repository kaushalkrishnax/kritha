import '../../models/tool_models.dart';
import '../tool_registry.dart';

// Registers communications, notifications, media playback, and UI automation tools.
List<RegisteredTool> buildCommunicationsMediaTools() => [
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'control_media_playback',
      description:
          'Control active media playback across music, podcast, and video players. Dispatches hardware media key events (play, pause, next, previous, stop) via AudioManager.',
      parameters: {
        'type': 'object',
        'properties': {
          'command': {
            'type': 'string',
            'description':
                'command (allowed values: play, pause, toggle_play_pause, next, previous, replay, stop)',
            'enum': [
              'play',
              'pause',
              'toggle_play_pause',
              'next',
              'previous',
              'replay',
              'stop',
            ],
          },
        },
        'required': ['command'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(play|pause|stop)\s+(?:the\s+)?(?:music|media|playback)$|^(next|previous)\s+(?:song|track)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'command': (m.group(1) ?? m.group(2) ?? 'toggle_play_pause')
              .toLowerCase(),
        },
      ),
    ],
    execute: (call) => {
      'status': 'ok',
      'action': 'control_media_playback',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'read_notifications',
      description:
          "Read and filter active status-bar notifications from installed apps. Queries Kritha's NotificationListenerService buffer to inspect recent messages and alerts.",
      parameters: {
        'type': 'object',
        'properties': {
          'app_filter': {'type': 'string', 'description': 'app filter'},
          'limit': {
            'type': 'integer',
            'description': 'limit (range: 1 to 25) (default: 10)',
          },
        },
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'read_notifications',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'reply_notification',
      description:
          "Send an inline direct reply to an active messaging notification. Invokes the notification's RemoteInput PendingIntent to reply without opening the source app.",
      parameters: {
        'type': 'object',
        'properties': {
          'notification_key': {
            'type': 'string',
            'description': 'notification key',
          },
          'reply_text': {'type': 'string', 'description': 'reply text'},
        },
        'required': ['notification_key', 'reply_text'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'reply_notification',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'screen_ui_automation',
      description:
          'Inspect and interact with on-screen UI nodes inside third-party apps. Performs multi-step AccessibilityNodeInfo clicks, text entry, and scrolling to complete UI tasks.',
      parameters: {
        'type': 'object',
        'properties': {
          'goal': {'type': 'string', 'description': 'goal'},
          'target_package': {
            'type': 'string',
            'description': 'target package',
          },
        },
        'required': ['goal'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'screen_ui_automation',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'make_phone_call',
      description:
          'Place a cellular voice call to a saved contact or phone number. Resolves contact phone numbers via ContactsContract and initiates Intent.ACTION_CALL.',
      parameters: {
        'type': 'object',
        'properties': {
          'contact_name': {'type': 'string', 'description': 'contact name'},
          'phone_number': {'type': 'string', 'description': 'phone number'},
          'speakerphone': {
            'type': 'boolean',
            'description': 'speakerphone (default: False)',
          },
        },
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'make_phone_call',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'get_call_logs',
      description:
          'Query recent missed, incoming, or outgoing phone call logs. Reads CallLog.Calls content provider entries with optional direction filtering.',
      parameters: {
        'type': 'object',
        'properties': {
          'filter': {
            'type': 'string',
            'description':
                'filter (allowed values: all, missed, incoming, outgoing) (default: all)',
            'enum': ['all', 'missed', 'incoming', 'outgoing'],
          },
          'limit': {
            'type': 'integer',
            'description': 'limit (range: 1 to 50) (default: 10)',
          },
        },
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'get_call_logs',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'send_sms',
      description:
          'Send an SMS or RCS text message to a contact or phone number. Resolves recipient phone numbers and sends a text message via SmsManager or default messaging intent.',
      parameters: {
        'type': 'object',
        'properties': {
          'recipient_name': {
            'type': 'string',
            'description': 'recipient name',
          },
          'phone_number': {'type': 'string', 'description': 'phone number'},
          'body': {'type': 'string', 'description': 'body'},
        },
        'required': ['body'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {'status': 'ok', 'action': 'send_sms', ...call.arguments},
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'send_whatsapp_message',
      description:
          'Send a WhatsApp chat message to a contact or phone number. Resolves WhatsApp contact JID/phone and opens or dispatches a message via com.whatsapp.',
      parameters: {
        'type': 'object',
        'properties': {
          'recipient_name': {
            'type': 'string',
            'description': 'recipient name',
          },
          'phone_number': {'type': 'string', 'description': 'phone number'},
          'message': {'type': 'string', 'description': 'message'},
        },
        'required': ['message'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'send_whatsapp_message',
      ...call.arguments,
    },
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'make_whatsapp_call',
      description:
          'Initiate a WhatsApp voice or video call with a contact. Triggers WhatsApp VoIP audio or video call intent for a resolved contact.',
      parameters: {
        'type': 'object',
        'properties': {
          'recipient_name': {
            'type': 'string',
            'description': 'recipient name',
          },
          'call_type': {
            'type': 'string',
            'description':
                'call type (allowed values: audio, video) (default: audio)',
            'enum': ['audio', 'video'],
          },
        },
        'required': ['recipient_name'],
      },
    ),
    tier: ToolTier.abstractTool,
    execute: (call) => {
      'status': 'ok',
      'action': 'make_whatsapp_call',
      ...call.arguments,
    },
  ),
];
