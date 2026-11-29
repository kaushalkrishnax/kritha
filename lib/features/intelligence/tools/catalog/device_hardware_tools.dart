import '../../models/tool_models.dart';
import '../device_tool_executor.dart';
import '../tool_registry.dart';

// Registers deterministic device hardware, toggle, and system navigation tools.
List<RegisteredTool> buildDeviceHardwareTools() => [
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_flashlight',
      description:
          'Control the rear camera LED flashlight state on the device. Turns the Android device flashlight or torch on, off, or toggles its current state via CameraManager.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, toggle)',
            'enum': ['on', 'off', 'toggle'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:(?:turn|switch)\s+)?(on|off)\s+(?:the\s+)?(?:flashlight|torch)$|^(?:(?:turn|switch)\s+)?(?:the\s+)?(?:flashlight|torch)\s+(on|off)$|^toggle\s+(?:the\s+)?(?:flashlight|torch)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'toggle').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_flashlight'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_wifi',
      description:
          'Enable, disable, or open the system Wi-Fi connectivity panel. Controls Wi-Fi wireless networking state or launches the Android Settings Internet/Wi-Fi quick panel.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+(?:the\s+)?wi-?fi$|^(?:turn\s+)?(?:the\s+)?wi-?fi\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_wifi'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_bluetooth',
      description:
          'Enable, disable, or open the Bluetooth radio settings panel. Controls the Bluetooth wireless adapter for pairing headphones, speakers, and peripherals.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+bluetooth$|^(?:turn\s+)?bluetooth\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_bluetooth'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_mobile_data',
      description:
          'Toggle cellular mobile data or open the mobile network settings panel. Manages 4G/5G cellular data connectivity or opens the Android mobile data quick panel.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+(?:mobile|cellular)\s+data$|^(?:turn\s+)?(?:mobile|cellular)\s+data\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_mobile_data'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_airplane_mode',
      description:
          'Open or toggle Airplane Mode to disable all wireless radios. Navigates to Airplane Mode controls to suspend cellular, Wi-Fi, and Bluetooth transmissions.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+airplane\s+mode$|^(?:turn\s+)?airplane\s+mode\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_airplane_mode'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_dnd',
      description:
          'Enable, disable, or toggle Do Not Disturb interruption filtering. Controls Android Do Not Disturb mode via NotificationManager to silence incoming calls and alerts.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, toggle)',
            'enum': ['on', 'off', 'toggle'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+(?:do\s+not\s+disturb|dnd)$|^(?:turn\s+)?(?:do\s+not\s+disturb|dnd)\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'toggle').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_dnd'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_battery_saver',
      description:
          'Enable, disable, or open Battery Saver low-power settings. Controls Android Battery Saver mode to restrict background activity and extend battery life.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+battery\s+saver$|^(?:turn\s+)?battery\s+saver\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_battery_saver'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_nfc',
      description:
          'Enable, disable, or open NFC contactless communication settings. Controls the Near Field Communication (NFC) radio used for tap-to-pay and NFC tag reading.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+nfc$|^(?:turn\s+)?nfc\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_nfc'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_hotspot',
      description:
          'Enable, disable, or open Wi-Fi hotspot and tethering settings. Manages the device portable Wi-Fi hotspot to share mobile internet with other devices.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+(?:the\s+)?hotspot$|^(?:turn\s+)?(?:the\s+)?hotspot\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_hotspot'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_location',
      description:
          'Enable, disable, or open device GPS and location services settings. Opens Android Location Services settings to toggle GPS positioning and location accuracy.',
      parameters: {
        'type': 'object',
        'properties': {
          'state': {
            'type': 'string',
            'description': 'state (allowed values: on, off, open_panel)',
            'enum': ['on', 'off', 'open_panel'],
          },
        },
        'required': ['state'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off)\s+(?:location|gps)$|^(?:turn\s+)?(?:location|gps)\s+(on|off)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'state': (m.group(1) ?? m.group(2) ?? 'open_panel').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_location'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_auto_rotate',
      description:
          'Enable or lock automatic screen orientation rotation. Sets ACCELEROMETER_ROTATION in Android Settings.System to enable or disable portrait/landscape auto-rotate.',
      parameters: {
        'type': 'object',
        'properties': {
          'enabled': {'type': 'boolean', 'description': 'enabled'},
        },
        'required': ['enabled'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off|enable|disable)\s+auto[- ]?rotate$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          final v = (m.group(1) ?? '').toLowerCase();
          return {'enabled': v == 'on' || v == 'enable'};
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_auto_rotate'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'toggle_dark_mode',
      description:
          'Switch system appearance between dark mode and light theme. Toggles dark theme or opens Android Display dark-mode configuration.',
      parameters: {
        'type': 'object',
        'properties': {
          'enabled': {'type': 'boolean', 'description': 'enabled'},
        },
        'required': ['enabled'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:turn\s+)?(on|off|enable|disable)\s+dark\s+mode$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          final v = (m.group(1) ?? '').toLowerCase();
          return {'enabled': v == 'on' || v == 'enable'};
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('toggle_dark_mode'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'set_volume',
      description:
          'Adjust absolute or relative audio volume on a specific Android audio stream. Sets media, ring, alarm, notification, or call volume either to an exact percentage or by a relative step delta.',
      parameters: {
        'type': 'object',
        'properties': {
          'stream': {
            'type': 'string',
            'description':
                'stream (allowed values: media, ring, alarm, notification, call) (default: media)',
            'enum': ['media', 'ring', 'alarm', 'notification', 'call'],
          },
          'level_percent': {
            'type': 'integer',
            'description': 'level percent (range: 0 to 100)',
          },
          'delta_percent': {
            'type': 'integer',
            'description': 'delta percent (range: -100 to 100)',
          },
        },
        'required': ['stream'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^set\s+(?:(media|ring|alarm|notification|call)\s+)?volume\s+to\s+(\d{1,3})%?$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          final level = (int.tryParse(m.group(2) ?? '') ?? 50).clamp(0, 100);
          return {
            'stream': (m.group(1) ?? 'media').toLowerCase(),
            'level_percent': level,
          };
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('set_volume'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'mute_audio',
      description:
          'Mute, unmute, or switch the device ringer/media audio to vibrate mode. Controls Android AudioManager ringer mode (normal, silent, vibrate) and stream mute flags.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description': 'action (allowed values: mute, unmute, vibrate)',
            'enum': ['mute', 'unmute', 'vibrate'],
          },
          'stream': {
            'type': 'string',
            'description':
                'stream (allowed values: all, media, ring) (default: all)',
            'enum': ['all', 'media', 'ring'],
          },
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(mute|unmute)(?:\s+(?:the\s+)?(?:audio|sound|volume|phone))?$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'action': (m.group(1) ?? 'mute').toLowerCase(),
          'stream': 'all',
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('mute_audio'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'set_brightness',
      description:
          'Set manual display backlight percentage or toggle adaptive auto-brightness. Updates SCREEN_BRIGHTNESS or SCREEN_BRIGHTNESS_MODE in Android Settings.System.',
      parameters: {
        'type': 'object',
        'properties': {
          'level_percent': {
            'type': 'integer',
            'description': 'level percent (range: 0 to 100)',
          },
          'adaptive_auto': {
            'type': 'boolean',
            'description': 'adaptive auto',
          },
        },
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^set\s+(?:screen\s+)?brightness\s+to\s+(\d{1,3})%?$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          final level = (int.tryParse(m.group(1) ?? '') ?? 50).clamp(0, 100);
          return {'level_percent': level};
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('set_brightness'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'set_screen_timeout',
      description:
          'Configure idle screen sleep timeout duration. Updates SCREEN_OFF_TIMEOUT in Android Settings.System to control when the display locks automatically.',
      parameters: {
        'type': 'object',
        'properties': {
          'timeout_seconds': {
            'type': 'integer',
            'description':
                'timeout seconds (allowed values: 15, 30, 60, 120, 300, 600, 1800)',
            'enum': [15, 30, 60, 120, 300, 600, 1800],
          },
        },
        'required': ['timeout_seconds'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:set|change)\s+(?:the\s+)?screen\s+timeout\s+to\s+(\d+)\s*(seconds?|secs?|minutes?|mins?)$',
          caseSensitive: false,
        ),
        extractArguments: (m) {
          final raw = int.tryParse(m.group(1) ?? '') ?? 60;
          final unit = (m.group(2) ?? 'seconds').toLowerCase();
          final seconds = unit.startsWith('m') ? raw * 60 : raw;
          return {'timeout_seconds': seconds.clamp(15, 1800)};
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('set_screen_timeout'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'take_photo',
      description:
          'Capture a still photo or selfie using the front or rear camera. Launches camera capture with optional front/rear facing selection and countdown delay.',
      parameters: {
        'type': 'object',
        'properties': {
          'camera_facing': {
            'type': 'string',
            'description':
                'camera facing (allowed values: rear, front) (default: rear)',
            'enum': ['rear', 'front'],
          },
          'timer_seconds': {
            'type': 'integer',
            'description': 'timer seconds (range: 0 to 30) (default: 0)',
          },
        },
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(r'^take\s+a?\s*(selfie|photo)$', caseSensitive: false),
        extractArguments: (m) {
          final kind = (m.group(1) ?? 'photo').toLowerCase();
          return {'camera_facing': kind == 'selfie' ? 'front' : 'rear'};
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('take_photo'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'take_screenshot',
      description:
          'Capture a screenshot of the current device screen. Triggers AccessibilityService.GLOBAL_ACTION_TAKE_SCREENSHOT to save the visible display.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(r'^take\s+a?\s*screenshot$', caseSensitive: false),
      ),
    ],
    execute: (_) => unimplementedToolResult('take_screenshot'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'lock_screen',
      description:
          'Immediately lock the device screen and put the display to sleep. Triggers AccessibilityService.GLOBAL_ACTION_LOCK_SCREEN.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(r'^lock\s+(?:the\s+)?screen$', caseSensitive: false),
      ),
    ],
    execute: (_) => unimplementedToolResult('lock_screen'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'power_menu_action',
      description:
          'Open the system power dialog to shut down or restart the device. Triggers AccessibilityService.GLOBAL_ACTION_POWER_DIALOG for safe user confirmation of reboot or shutdown.',
      parameters: {
        'type': 'object',
        'properties': {
          'action': {
            'type': 'string',
            'description':
                'action (allowed values: open_power_dialog, restart, power_off)',
            'enum': ['open_power_dialog', 'restart', 'power_off'],
          },
        },
        'required': ['action'],
      },
    ),
    tier: ToolTier.deterministic,
    execute: (_) => unimplementedToolResult('power_menu_action'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'get_battery_status',
      description:
          'Read battery percentage, charging status, power source, and battery temperature. Queries Android BatteryManager sticky intent extras for real-time battery diagnostics.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:what\s+is\s+(?:my\s+)?|check\s+)?battery(?:\s+(?:level|status|percentage))?\??$',
          caseSensitive: false,
        ),
      ),
    ],
    execute: (_) => unimplementedToolResult('get_battery_status'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'get_storage_status',
      description:
          'Inspect internal storage capacity, free space, and usage percentage. Queries Android StatFs on the internal data partition to return total and available bytes.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:check\s+|how\s+much\s+)?(?:free\s+)?storage(?:\s+(?:left|status|space))?\??$',
          caseSensitive: false,
        ),
      ),
    ],
    execute: (_) => unimplementedToolResult('get_storage_status'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'open_settings_page',
      description:
          'Navigate directly to a specific Android system settings screen. Launches the target Settings.ACTION_* screen such as Apps, Security, Accessibility, or Developer Options.',
      parameters: {
        'type': 'object',
        'properties': {
          'section': {
            'type': 'string',
            'description':
                'section (allowed values: main, wifi, bluetooth, display, sound, battery, storage, apps, security, location, accessibility, developer)',
            'enum': [
              'main',
              'wifi',
              'bluetooth',
              'display',
              'sound',
              'battery',
              'storage',
              'apps',
              'security',
              'location',
              'accessibility',
              'developer',
            ],
          },
        },
        'required': ['section'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^open\s+(?:(wifi|bluetooth|display|sound|battery|storage|apps|security|location|accessibility|developer)\s+)?settings$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {
          'section': (m.group(1) ?? 'main').toLowerCase(),
        },
      ),
    ],
    execute: (_) => unimplementedToolResult('open_settings_page'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'launch_app',
      description:
          'Launch an installed application by human-readable app name or Android package ID. Resolves installed launcher activities via PackageManager and starts the main launch intent.',
      parameters: {
        'type': 'object',
        'properties': {
          'app_name': {'type': 'string', 'description': 'app name'},
          'package_name': {'type': 'string', 'description': 'package name'},
        },
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:open|launch|start)\s+(?!settings\b|https?://|www\.)(.+)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {'app_name': (m.group(1) ?? '').trim()},
      ),
    ],
    execute: (_) => unimplementedToolResult('launch_app'),
  ),
  RegisteredTool(
    definition: const ToolDefinition(
      name: 'open_url',
      description:
          'Open a web address in the default browser. Dispatches Intent.ACTION_VIEW for HTTP/HTTPS URLs.',
      parameters: {
        'type': 'object',
        'properties': {
          'url': {'type': 'string', 'description': 'url (format: uri)'},
        },
        'required': ['url'],
      },
    ),
    tier: ToolTier.deterministic,
    patterns: [
      DeterministicToolPattern(
        pattern: RegExp(
          r'^(?:open|visit)\s+((?:https?://|www\.)\S+)$',
          caseSensitive: false,
        ),
        extractArguments: (m) => {'url': m.group(1) ?? ''},
      ),
    ],
    execute: (_) => unimplementedToolResult('open_url'),
  ),
];
