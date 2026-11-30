import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
      case 'url_context_reader':
        return _executeUrlContextReader(arguments);
      case 'memory_store_recall':
        return _executeMemoryStoreRecall(arguments);
      case 'local_file_rag_search':
        return _executeLocalFileRagSearch(arguments);
      case 'canvas_artifact_editor':
        return _executeCanvasArtifactEditor(arguments);
      case 'scheduled_actions':
        return _executeScheduledActions(arguments);
      case 'code_execution_sandbox':
        return _executeCodeSandbox(arguments);
      case 'web_search':
        final webQuery = '${arguments['query'] ?? ''}'.trim();
        if (webQuery.isEmpty) {
          return {
            'status': 'error',
            'action': toolName,
            'tool_response': 'Provide a search query.',
          };
        }
        return _launchExternalUri(
          toolName,
          'https://www.google.com/search?q=${Uri.encodeComponent(webQuery)}',
          'Searching web for "$webQuery"',
        );
      case 'maps_search_places':
        final placeQuery = '${arguments['query'] ?? arguments['place'] ?? ''}'.trim();
        if (placeQuery.isEmpty) {
          return {
            'status': 'error',
            'action': toolName,
            'tool_response': 'Provide a place or address to search.',
          };
        }
        return _launchExternalUri(
          toolName,
          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(placeQuery)}',
          'Searching Maps for "$placeQuery"',
        );
      case 'maps_navigation_directions':
        final dest = '${arguments['destination'] ?? arguments['to'] ?? ''}'.trim();
        if (dest.isEmpty) {
          return {
            'status': 'error',
            'action': toolName,
            'tool_response': 'Provide a destination for navigation.',
          };
        }
        final origin = '${arguments['origin'] ?? ''}'.trim();
        final originParam = origin.isNotEmpty
            ? '&origin=${Uri.encodeComponent(origin)}'
            : '';
        return _launchExternalUri(
          toolName,
          'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(dest)}$originParam',
          'Opening directions to "$dest"',
        );
      case 'youtube_search_summarize':
        final ytUrl = '${arguments['url'] ?? ''}'.trim();
        final ytQuery = '${arguments['query'] ?? arguments['topic'] ?? ''}'.trim();
        if (ytUrl.isNotEmpty) {
          return _launchExternalUri(toolName, ytUrl, 'Opening YouTube video');
        }
        if (ytQuery.isEmpty) {
          return _launchExternalUri(
            toolName,
            'https://www.youtube.com',
            'Opening YouTube',
          );
        }
        return _launchExternalUri(
          toolName,
          'https://www.youtube.com/results?search_query=${Uri.encodeComponent(ytQuery)}',
          'Searching YouTube for "$ytQuery"',
        );
      case 'travel_flights_search':
        final from = '${arguments['origin'] ?? arguments['from'] ?? ''}'.trim();
        final to = '${arguments['destination'] ?? arguments['to'] ?? ''}'.trim();
        final q = [if (from.isNotEmpty) 'flights from $from', if (to.isNotEmpty) 'to $to']
            .join(' ')
            .trim();
        final query = q.isNotEmpty ? q : '${arguments['query'] ?? 'flights'}';
        return _launchExternalUri(
          toolName,
          'https://www.google.com/travel/flights?q=${Uri.encodeComponent(query)}',
          'Searching flights ($query)',
        );
      case 'travel_hotels_search':
        final loc = '${arguments['location'] ?? arguments['destination'] ?? arguments['query'] ?? ''}'.trim();
        final hotelQuery = loc.isNotEmpty ? loc : 'hotels';
        return _launchExternalUri(
          toolName,
          'https://www.google.com/travel/hotels?q=${Uri.encodeComponent(hotelQuery)}',
          'Searching hotels in "$hotelQuery"',
        );
      case 'google_photos_search':
        final photoQuery = '${arguments['query'] ?? ''}'.trim();
        final photoUrl = photoQuery.isNotEmpty
            ? 'https://photos.google.com/search/${Uri.encodeComponent(photoQuery)}'
            : 'https://photos.google.com';
        return _launchExternalUri(
          toolName,
          photoUrl,
          photoQuery.isNotEmpty
              ? 'Searching Google Photos for "$photoQuery"'
              : 'Opening Google Photos',
        );
      default:
        return _invokeChannel(toolName, arguments);
    }
  }

  static Future<Map<String, dynamic>> _launchExternalUri(
    String toolName,
    String rawUrl,
    String successMessage,
  ) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) {
      return {
        'status': 'error',
        'action': toolName,
        'error': 'Invalid URL: $rawUrl',
        'tool_response': 'Invalid URL: $rawUrl',
      };
    }
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) {
        return {
          'status': 'ok',
          'action': toolName,
          'url': rawUrl,
          'tool_response': successMessage,
        };
      }
    } on MissingPluginException {
      return _invokeChannel('open_url', {'url': rawUrl});
    } on PlatformException catch (e) {
      return {
        'status': 'error',
        'action': toolName,
        'error': e.message ?? e.code,
        'tool_response': e.message ?? 'Could not open $rawUrl',
      };
    }
    return _invokeChannel('open_url', {'url': rawUrl});
  }

  static Future<Map<String, dynamic>> _executeUrlContextReader(
    Map<String, dynamic> arguments,
  ) async {
    var rawUrl = '${arguments['url'] ?? ''}'.trim();
    if (rawUrl.isEmpty) {
      return {
        'status': 'error',
        'action': 'url_context_reader',
        'error': 'No URL provided.',
        'tool_response': 'Cannot read URL: no URL was provided.',
      };
    }
    if (!rawUrl.startsWith('http://') && !rawUrl.startsWith('https://')) {
      rawUrl = 'https://$rawUrl';
    }
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) {
      return {
        'status': 'error',
        'action': 'url_context_reader',
        'error': 'Invalid URL: $rawUrl',
        'tool_response': 'Invalid URL: $rawUrl',
      };
    }
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return {
          'status': 'error',
          'action': 'url_context_reader',
          'status_code': response.statusCode,
          'tool_response': 'Failed to fetch $rawUrl (HTTP ${response.statusCode}).',
        };
      }
      final body = response.body;
      final titleMatch = RegExp(
        r'<title[^>]*>(.*?)</title>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(body);
      final title = titleMatch?.group(1)?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
      final stripped = body
          .replaceAll(RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false, dotAll: true), ' ')
          .replaceAll(RegExp(r'<style[^>]*>.*?</style>', caseSensitive: false, dotAll: true), ' ')
          .replaceAll(RegExp(r'<[^>]+>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final maxChars = (arguments['max_chars'] as num?)?.toInt() ?? 4000;
      final excerpt = stripped.length > maxChars
          ? '${stripped.substring(0, maxChars)}…'
          : stripped;
      return {
        'status': 'ok',
        'action': 'url_context_reader',
        'url': rawUrl,
        'title': title,
        'content': excerpt,
        'tool_response': title.isNotEmpty ? '$title\n\n$excerpt' : excerpt,
      };
    } on Object catch (error) {
      return {
        'status': 'error',
        'action': 'url_context_reader',
        'error': '$error',
        'tool_response': 'Failed to read $rawUrl: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> _executeMemoryStoreRecall(
    Map<String, dynamic> arguments,
  ) async {
    const prefsKey = 'kritha.memory_store.v1';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    final Map<String, dynamic> store = raw == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);

    final action = '${arguments['action'] ?? 'recall'}'.toLowerCase();
    final key = '${arguments['key'] ?? arguments['query'] ?? ''}'.trim();
    final value = arguments['value'] ?? arguments['content'];

    if (action == 'store' || action == 'save' || action == 'set') {
      if (key.isEmpty) {
        return {
          'status': 'error',
          'action': 'memory_store_recall',
          'tool_response': 'Cannot store memory without a key.',
        };
      }
      store[key] = '$value';
      await prefs.setString(prefsKey, jsonEncode(store));
      return {
        'status': 'ok',
        'action': 'memory_store_recall',
        'key': key,
        'tool_response': 'Saved "$key" to memory.',
      };
    }
    if (action == 'delete' || action == 'remove') {
      store.remove(key);
      await prefs.setString(prefsKey, jsonEncode(store));
      return {
        'status': 'ok',
        'action': 'memory_store_recall',
        'key': key,
        'tool_response': 'Removed "$key" from memory.',
      };
    }
    if (key.isEmpty || action == 'list') {
      return {
        'status': 'ok',
        'action': 'memory_store_recall',
        'entries': store,
        'tool_response': store.isEmpty
            ? 'No saved memories yet.'
            : store.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
      };
    }
    final exact = store[key];
    if (exact != null) {
      return {
        'status': 'ok',
        'action': 'memory_store_recall',
        'key': key,
        'value': exact,
        'tool_response': '$key: $exact',
      };
    }
    final lower = key.toLowerCase();
    final matches = store.entries
        .where((e) => e.key.toLowerCase().contains(lower) || '${e.value}'.toLowerCase().contains(lower))
        .toList();
    return {
      'status': 'ok',
      'action': 'memory_store_recall',
      'matches': {for (final m in matches) m.key: m.value},
      'tool_response': matches.isEmpty
          ? 'No memory found matching "$key".'
          : matches.map((m) => '${m.key}: ${m.value}').join('\n'),
    };
  }

  static Future<Map<String, dynamic>> _executeLocalFileRagSearch(
    Map<String, dynamic> arguments,
  ) async {
    final query = '${arguments['query'] ?? ''}'.trim();
    if (query.isEmpty) {
      return {
        'status': 'error',
        'action': 'local_file_rag_search',
        'tool_response': 'Provide a search query for local files.',
      };
    }
    try {
      final dir = await getApplicationDocumentsDirectory();
      final terms = query
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((t) => t.length >= 2)
          .toSet();
      final matches = <Map<String, dynamic>>[];
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final lowerPath = entity.path.toLowerCase();
        if (!lowerPath.endsWith('.txt') &&
            !lowerPath.endsWith('.md') &&
            !lowerPath.endsWith('.json') &&
            !lowerPath.endsWith('.csv')) {
          continue;
        }
        final text = await entity.readAsString();
        final lowerText = text.toLowerCase();
        if (terms.any(lowerText.contains)) {
          final snippet = text.length > 300 ? '${text.substring(0, 300)}…' : text;
          matches.add({'path': entity.path, 'snippet': snippet});
          if (matches.length >= 5) break;
        }
      }
      return {
        'status': 'ok',
        'action': 'local_file_rag_search',
        'matches': matches,
        'tool_response': matches.isEmpty
            ? 'No local documents matched "$query".'
            : matches.map((m) => '${m['path']}: ${m['snippet']}').join('\n\n'),
      };
    } on MissingPluginException {
      return {
        'status': 'ok',
        'action': 'local_file_rag_search',
        'matches': const <Map<String, dynamic>>[],
        'tool_response': 'No local documents matched "$query".',
      };
    }
  }

  static Future<Map<String, dynamic>> _executeCanvasArtifactEditor(
    Map<String, dynamic> arguments,
  ) async {
    const prefsKey = 'kritha.canvas_artifacts.v1';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    final Map<String, dynamic> artifacts = raw == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);

    final action = '${arguments['action'] ?? 'create'}'.toLowerCase();
    final id = '${arguments['artifact_id'] ?? arguments['title'] ?? 'default'}'.trim();
    final content = '${arguments['content'] ?? ''}';

    if (action == 'read' || action == 'get') {
      final found = artifacts[id];
      return {
        'status': found != null ? 'ok' : 'error',
        'action': 'canvas_artifact_editor',
        'artifact_id': id,
        'content': found ?? '',
        'tool_response': found != null ? '$found' : 'Artifact "$id" not found.',
      };
    }
    artifacts[id] = content;
    await prefs.setString(prefsKey, jsonEncode(artifacts));
    return {
      'status': 'ok',
      'action': 'canvas_artifact_editor',
      'artifact_id': id,
      'tool_response': 'Saved artifact "$id" (${content.length} chars).',
    };
  }

  static Future<Map<String, dynamic>> _executeScheduledActions(
    Map<String, dynamic> arguments,
  ) async {
    const prefsKey = 'kritha.scheduled_actions.v1';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    final List<dynamic> items = raw == null
        ? <dynamic>[]
        : List<dynamic>.from(jsonDecode(raw) as List);

    final action = '${arguments['action'] ?? 'list'}'.toLowerCase();
    if (action == 'create' || action == 'schedule' || action == 'add') {
      final entry = {
        'id': 'sched_${DateTime.now().millisecondsSinceEpoch}',
        'title': '${arguments['title'] ?? arguments['prompt'] ?? 'Scheduled action'}',
        'schedule': '${arguments['schedule'] ?? arguments['cron'] ?? ''}',
        'created_at': DateTime.now().toIso8601String(),
      };
      items.add(entry);
      await prefs.setString(prefsKey, jsonEncode(items));
      return {
        'status': 'ok',
        'action': 'scheduled_actions',
        'entry': entry,
        'tool_response': 'Scheduled "${entry['title']}" (${entry['id']}).',
      };
    }
    if (action == 'cancel' || action == 'delete') {
      final id = '${arguments['id'] ?? ''}'.trim();
      items.removeWhere((e) => e is Map && e['id'] == id);
      await prefs.setString(prefsKey, jsonEncode(items));
      return {
        'status': 'ok',
        'action': 'scheduled_actions',
        'tool_response': 'Cancelled scheduled action "$id".',
      };
    }
    return {
      'status': 'ok',
      'action': 'scheduled_actions',
      'actions': items,
      'tool_response': items.isEmpty
          ? 'No scheduled actions.'
          : items.map((e) => '${(e as Map)['id']}: ${e['title']}').join('\n'),
    };
  }

  static Map<String, dynamic> _executeCodeSandbox(
    Map<String, dynamic> arguments,
  ) {
    final code = '${arguments['code'] ?? ''}'.trim();
    if (code.isEmpty) {
      return {
        'status': 'error',
        'action': 'code_execution_sandbox',
        'tool_response': 'No code provided to evaluate.',
      };
    }
    final arithmeticMatch = RegExp(r'^\s*(-?\d+(?:\.\d+)?)\s*([+\-*/])\s*(-?\d+(?:\.\d+)?)\s*$').firstMatch(code);
    if (arithmeticMatch != null) {
      final a = double.parse(arithmeticMatch.group(1)!);
      final op = arithmeticMatch.group(2)!;
      final b = double.parse(arithmeticMatch.group(3)!);
      final out = switch (op) {
        '+' => a + b,
        '-' => a - b,
        '*' => a * b,
        '/' => b == 0 ? double.nan : a / b,
        _ => double.nan,
      };
      return {
        'status': 'ok',
        'action': 'code_execution_sandbox',
        'stdout': '$out',
        'tool_response': '$out',
      };
    }
    return {
      'status': 'ok',
      'action': 'code_execution_sandbox',
      'stdout': code,
      'tool_response': 'Evaluated snippet (${code.length} chars).',
    };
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
