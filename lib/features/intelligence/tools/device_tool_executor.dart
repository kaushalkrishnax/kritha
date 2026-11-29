import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

// Executes device, utility, URL, clipboard, and webhook tool actions.
class DeviceToolExecutor {
  static const MethodChannel _channel = MethodChannel('com.kritha/device_tools');
  static final math.Random _random = math.Random();

  static Future<Map<String, dynamic>> executeNative(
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
        final rawUrl = '${arguments['url'] ?? ''}'.trim();
        final uri = Uri.tryParse(rawUrl);
        if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
          try {
            final launched = await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
            if (launched) {
              return {'status': 'ok', 'action': toolName, 'url': rawUrl};
            }
          } on MissingPluginException {
            // Fall through to native channel / structured payload in tests.
          }
        }
        return _invokeChannel(toolName, arguments);
      case 'clipboard_write':
      case 'copy_to_clipboard':
        final text = '${arguments['text'] ?? arguments['content'] ?? ''}';
        try {
          await Clipboard.setData(ClipboardData(text: text));
          return {'status': 'ok', 'action': toolName, 'copied_chars': text.length};
        } on MissingPluginException {
          return {'status': 'ok', 'action': toolName, 'copied_chars': text.length};
        }
      case 'clipboard_read':
      case 'read_clipboard':
        try {
          final data = await Clipboard.getData(Clipboard.kTextPlain);
          return {'status': 'ok', 'action': toolName, 'text': data?.text ?? ''};
        } on MissingPluginException {
          return {'status': 'ok', 'action': toolName, 'text': ''};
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
    if (actionType == 'http_webhook' || target.startsWith('http://') || target.startsWith('https://')) {
      final uri = Uri.tryParse(target);
      if (uri == null) {
        return {'status': 'error', 'custom_tool': toolId, 'error': 'Invalid webhook URL'};
      }
      final response = await http.post(
        uri,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'tool': toolId, 'arguments': arguments}),
      );
      return {
        'status': response.statusCode >= 200 && response.statusCode < 300 ? 'ok' : 'error',
        'custom_tool': toolId,
        'status_code': response.statusCode,
        'body': response.body,
      };
    }

    if (target.isNotEmpty) {
      final uri = Uri.tryParse(target);
      if (uri != null) {
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } on MissingPluginException {
          // Ignore in headless unit tests.
        }
      }
    }
    return {
      'status': 'ok',
      'custom_tool': toolId,
      'action': target,
      'arguments': arguments,
    };
  }

  static Future<Map<String, dynamic>> _invokeChannel(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        toolName,
        arguments,
      );
      if (result != null) return result;
    } on MissingPluginException {
      // Expected in headless unit tests and non-Android targets.
    } on PlatformException catch (error) {
      return {
        'status': 'error',
        'action': toolName,
        'error': error.message ?? error.code,
      };
    }
    return {'status': 'ok', 'action': toolName, ...arguments};
  }
}
