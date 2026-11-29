import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

// Honest response helper when a tool integration or plugin is not available.
Map<String, dynamic> unimplementedToolResult(
  String toolName, {
  String? reason,
}) {
  final message =
      reason ??
      'Tool "$toolName" cannot execute: no integration or plugin is configured for this action.';
  return {
    'status': 'error',
    'action': toolName,
    'error': message,
    'tool_response': message,
  };
}

// Executes device, utility, URL, clipboard, and webhook tool actions.
class DeviceToolExecutor {
  static const MethodChannel _channel = MethodChannel('com.kritha/device_tools');
  static final math.Random _random = math.Random();

  static Future<Map<String, dynamic>> executeNative(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    final result = await _executeRaw(toolName, arguments);
    if (!result.containsKey('tool_response')) {
      result['tool_response'] = ToolResponseFormatter.format(
        toolName,
        arguments,
        result,
      );
    }
    return result;
  }

  static Future<Map<String, dynamic>> _executeRaw(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    switch (toolName) {
      case 'get_current_time':
        final now = DateTime.now();
        return {
          'status': 'ok',
          'action': toolName,
          'time':
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}',
          'iso8601': now.toIso8601String(),
        };
      case 'get_current_date':
        final now = DateTime.now();
        return {
          'status': 'ok',
          'action': toolName,
          'date':
              '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
          'weekday': now.weekday,
        };
      case 'flip_coin':
        return {
          'status': 'ok',
          'action': toolName,
          'result': _random.nextBool() ? 'heads' : 'tails',
        };
      case 'generate_random_number':
        final min = (arguments['min'] as num?)?.toInt() ?? 1;
        final max = (arguments['max'] as num?)?.toInt() ?? 100;
        final low = math.min(min, max);
        final high = math.max(min, max);
        final value = low + _random.nextInt(high - low + 1);
        return {
          'status': 'ok',
          'action': toolName,
          'value': value,
          'min': low,
          'max': high,
        };
      case 'open_url':
        var rawUrl = '${arguments['url'] ?? ''}'.trim();
        if (rawUrl.isEmpty) {
          return {
            'status': 'error',
            'action': toolName,
            'error': 'No URL provided.',
            'tool_response': 'Cannot open URL: no URL was provided.',
          };
        }
        if (rawUrl.toLowerCase().startsWith('www.')) {
          rawUrl = 'https://$rawUrl';
        }
        final uri = Uri.tryParse(rawUrl);
        if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
          return {
            'status': 'error',
            'action': toolName,
            'error': 'Invalid HTTP/HTTPS URL: $rawUrl',
            'tool_response': 'Cannot open invalid URL: $rawUrl',
          };
        }
        try {
          final launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) {
            return {
              'status': 'ok',
              'action': toolName,
              'url': rawUrl,
              'tool_response': 'Opened $rawUrl',
            };
          }
        } on MissingPluginException catch (e) {
          return _invokeChannel(toolName, {'url': rawUrl}, fallbackError: e.message);
        } on PlatformException catch (e) {
          return {
            'status': 'error',
            'action': toolName,
            'error': e.message ?? e.code,
            'tool_response': e.message ?? 'Could not open $rawUrl',
          };
        }
        return _invokeChannel(toolName, {'url': rawUrl});
      case 'clipboard_write':
      case 'copy_to_clipboard':
        final text = '${arguments['text'] ?? arguments['content'] ?? ''}';
        try {
          await Clipboard.setData(ClipboardData(text: text));
          return {
            'status': 'ok',
            'action': toolName,
            'copied_chars': text.length,
            'tool_response': 'Copied ${text.length} characters to clipboard.',
          };
        } on MissingPluginException catch (e) {
          return {
            'status': 'error',
            'action': toolName,
            'error': 'MissingPluginException: ${e.message ?? 'clipboard'}',
            'tool_response': 'Missing plugin: clipboard access is not available on this platform.',
          };
        }
      case 'clipboard_read':
      case 'read_clipboard':
        try {
          final data = await Clipboard.getData(Clipboard.kTextPlain);
          final content = data?.text ?? '';
          return {
            'status': 'ok',
            'action': toolName,
            'text': content,
            'tool_response': content.isEmpty ? 'Clipboard is empty.' : content,
          };
        } on MissingPluginException catch (e) {
          return {
            'status': 'error',
            'action': toolName,
            'error': 'MissingPluginException: ${e.message ?? 'clipboard'}',
            'tool_response': 'Missing plugin: clipboard access is not available on this platform.',
          };
        }
      default:
        return _invokeChannel(toolName, arguments);
    }
  }

  static Future<Map<String, dynamic>> executeCustomAction({
    required String toolId,
    required String actionType,
    required Map<String, dynamic> actionConfig,
    required Map<String, dynamic> arguments,
  }) async {
    final target = '${actionConfig['url'] ?? actionConfig['action'] ?? ''}'.trim();
    if (target.isEmpty) {
      return {
        'status': 'error',
        'custom_tool': toolId,
        'error': 'No webhook URL or action target configured.',
        'tool_response':
            'Custom tool "$toolId" has no webhook URL or intent URI configured.',
      };
    }
    if (actionType == 'http_webhook' || target.startsWith('http://') || target.startsWith('https://')) {
      final uri = Uri.tryParse(target);
      if (uri == null) {
        return {
          'status': 'error',
          'custom_tool': toolId,
          'error': 'Invalid webhook URL: $target',
          'tool_response': 'Invalid webhook URL: $target',
        };
      }
      try {
        final response = await http
            .post(
              uri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({'tool': toolId, 'arguments': arguments}),
            )
            .timeout(const Duration(seconds: 30));
        final ok = response.statusCode >= 200 && response.statusCode < 300;
        return {
          'status': ok ? 'ok' : 'error',
          'custom_tool': toolId,
          'status_code': response.statusCode,
          'body': response.body,
          'tool_response': ok
              ? (response.body.trim().isNotEmpty
                    ? response.body.trim()
                    : 'Webhook "$toolId" succeeded (HTTP ${response.statusCode}).')
              : 'Webhook "$toolId" failed with HTTP ${response.statusCode}: ${response.body}',
        };
      } on Object catch (error) {
        return {
          'status': 'error',
          'custom_tool': toolId,
          'error': '$error',
          'tool_response': 'Webhook "$toolId" request failed: $error',
        };
      }
    }

    final uri = Uri.tryParse(target);
    if (uri == null) {
      return {
        'status': 'error',
        'custom_tool': toolId,
        'error': 'Invalid action URI: $target',
        'tool_response': 'Invalid action URI for "$toolId": $target',
      };
    }
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        return {
          'status': 'error',
          'custom_tool': toolId,
          'action': target,
          'error': 'Could not launch $target',
          'tool_response': 'Could not launch "$target" for custom tool "$toolId".',
        };
      }
      return {
        'status': 'ok',
        'custom_tool': toolId,
        'action': target,
        'arguments': arguments,
        'tool_response': 'Launched $target',
      };
    } on MissingPluginException catch (e) {
      return {
        'status': 'error',
        'custom_tool': toolId,
        'error': 'MissingPluginException: ${e.message ?? 'url_launcher'}',
        'tool_response':
            'Missing plugin: cannot launch "$target" on this platform.',
      };
    } on PlatformException catch (e) {
      return {
        'status': 'error',
        'custom_tool': toolId,
        'error': e.message ?? e.code,
        'tool_response': e.message ?? 'Failed to launch $target',
      };
    }
  }

  static Permission? _runtimePermissionForTool(String toolName) {
    return switch (toolName) {
      'take_photo' => Permission.camera,
      'make_phone_call' || 'get_call_logs' => Permission.phone,
      'calendar_manage_events' => Permission.calendarFullAccess,
      'send_sms' => Permission.sms,
      'read_notifications' || 'reply_notification' => Permission.notification,
      _ => null,
    };
  }

  static Future<Map<String, dynamic>> _invokeChannel(
    String toolName,
    Map<String, dynamic> arguments, {
    String? fallbackError,
    bool allowPermissionRetry = true,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        toolName,
        arguments,
      );
      if (result != null) {
        if (allowPermissionRetry && result['status'] == 'permission_denied') {
          final permission = _runtimePermissionForTool(toolName);
          if (permission != null) {
            try {
              final status = await permission.request();
              if (status.isGranted) {
                return await _invokeChannel(
                  toolName,
                  arguments,
                  fallbackError: fallbackError,
                  allowPermissionRetry: false,
                );
              }
            } on MissingPluginException {
              // Non-mobile test/desktop platforms have no runtime permission dialog.
            }
          }
        }
        return result;
      }
      return {
        'status': 'error',
        'action': toolName,
        'error': 'Null response from native channel',
        'tool_response':
            'Native handler for "$toolName" returned an empty response.',
      };
    } on MissingPluginException catch (error) {
      final detail = fallbackError ?? error.message;
      final suffix = detail != null && detail.trim().isNotEmpty
          ? ' ($detail)'
          : '';
      return {
        'status': 'error',
        'action': toolName,
        'error': 'MissingPluginException${detail != null ? ': $detail' : ''}',
        'tool_response':
            'Missing plugin: "$toolName" is not supported on this platform$suffix.',
      };
    } on PlatformException catch (error) {
      return {
        'status': 'error',
        'action': toolName,
        'error': error.message ?? error.code,
        'tool_response': error.message ?? 'Could not execute $toolName (${error.code})',
      };
    }
  }
}

// Formats concise, user-facing tool responses for deterministic commands and
// read-only previews in ToolsManagementScreen.
class ToolResponseFormatter {
  static const Map<String, String> _previewTemplates = {
    'toggle_flashlight': 'Turned on Torch / Turned off Torch',
    'toggle_wifi': 'Opened Wi-Fi settings',
    'toggle_bluetooth': 'Opened Bluetooth settings',
    'toggle_mobile_data': 'Opened Mobile Data settings',
    'toggle_airplane_mode': 'Opened Airplane Mode settings',
    'toggle_dnd': 'Turned on Do Not Disturb / Turned off Do Not Disturb',
    'toggle_battery_saver': 'Opened Battery Saver settings',
    'toggle_nfc': 'Opened NFC settings',
    'toggle_hotspot': 'Opened Hotspot settings',
    'toggle_location': 'Opened Location settings',
    'toggle_auto_rotate': 'Turned on Auto-Rotate / Turned off Auto-Rotate',
    'toggle_dark_mode': 'Opened Display settings',
    'set_volume': 'Volume set to {level}%',
    'mute_audio': 'Muted audio / Unmuted audio',
    'set_brightness': 'Brightness set to {level}%',
    'set_screen_timeout': 'Screen timeout set to {seconds}s',
    'set_alarm': 'Alarm set for {time}',
    'show_alarms': 'Showing alarms',
    'set_timer': 'Timer set for {seconds}s',
    'control_stopwatch': 'Opened Stopwatch',
    'take_photo': 'Opened Camera',
    'take_screenshot': 'Please allow Accessibility permission',
    'lock_screen': 'Locked screen',
    'power_menu_action': 'Please allow Accessibility permission',
    'get_battery_status': 'Battery is at {percentage}%',
    'get_storage_status': '{free} GB free of {total} GB',
    'launch_app': 'Opening {app}',
    'open_url': 'Opening {url}',
    'control_media_playback': 'Media: {action}',
    'google_play_store': 'Opening Google Play Store',
    'make_phone_call': 'Calling {name}',
  };

  static String previewForTool(String toolId) {
    return _previewTemplates[toolId] ?? 'Executed $toolId';
  }

  static String format(
    String toolName,
    Map<String, dynamic> arguments,
    Map<String, dynamic> result,
  ) {
    final existing = result['tool_response'];
    if (existing is String && existing.trim().isNotEmpty) {
      return existing.trim();
    }
    final error = result['error'];
    if (error is String && error.trim().isNotEmpty) {
      return error.trim();
    }
    if (result['status'] == 'error') {
      return 'Tool "$toolName" failed.';
    }
    switch (toolName) {
      case 'toggle_flashlight':
        final state = '${result['state'] ?? arguments['state'] ?? 'toggle'}';
        if (state == 'off') return 'Turned off Torch';
        return 'Turned on Torch';
      case 'make_phone_call':
        final name = '${arguments['contact_name'] ?? arguments['name'] ?? arguments['phone_number'] ?? 'contact'}'.trim();
        return 'Calling ${name.isEmpty ? 'contact' : name}';
      case 'set_volume':
        final level = arguments['level_percent'] ?? arguments['level'];
        if (level != null) return 'Volume set to $level%';
        return 'Updated volume';
      case 'mute_audio':
        final action = '${arguments['action'] ?? ''}';
        if (action == 'unmute') return 'Unmuted audio';
        if (action == 'vibrate') return 'Switched ringer to vibrate';
        final mute = arguments['mute'] as bool? ?? true;
        return mute ? 'Muted audio' : 'Unmuted audio';
      case 'set_brightness':
        if (arguments['adaptive_auto'] == true) {
          return 'Enabled adaptive brightness';
        }
        return 'Brightness set to ${arguments['level_percent'] ?? arguments['level'] ?? 50}%';
      case 'set_screen_timeout':
        return 'Screen timeout set to ${arguments['timeout_seconds'] ?? arguments['seconds'] ?? 60}s';
      case 'set_alarm':
        final h = arguments['hour'];
        final m = arguments['minute'] ?? 0;
        if (h != null) {
          return 'Alarm set for ${'$h'.padLeft(2, '0')}:${'$m'.padLeft(2, '0')}';
        }
        return 'Alarm set';
      case 'set_timer':
        return 'Timer set for ${arguments['duration_seconds'] ?? 60}s';
      case 'launch_app':
        final app = '${arguments['app_name'] ?? arguments['package_name'] ?? 'app'}';
        return 'Opening $app';
      case 'open_url':
        return 'Opening ${arguments['url'] ?? 'URL'}';
      case 'control_media_playback':
        return 'Media: ${arguments['command'] ?? arguments['action'] ?? 'play_pause'}';
      case 'get_current_time':
        return 'Current time is ${result['time'] ?? ''}';
      case 'get_current_date':
        return 'Today is ${result['date'] ?? ''}';
      case 'flip_coin':
        return 'Coin landed on ${result['result'] ?? 'heads'}';
      case 'generate_random_number':
        return 'Random number: ${result['value'] ?? ''}';
      default:
        return jsonEncode(result);
    }
  }
}
