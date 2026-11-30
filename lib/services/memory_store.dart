import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryStore {
  static const prefsKey = 'kritha.memory_store.v1';

  // Bumped on every mutation so Settings UI stays in sync with tool calls.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static Future<Map<String, String>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    if (raw == null || raw.trim().isEmpty) return <String, String>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return <String, String>{};
    return <String, String>{
      for (final entry in decoded.entries) '${entry.key}': '${entry.value}',
    };
  }

  static Future<void> save(String key, String value) async {
    final trimmedKey = key.trim();
    if (trimmedKey.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final store = await loadAll();
    store[trimmedKey] = value;
    await prefs.setString(prefsKey, jsonEncode(store));
    revision.value += 1;
  }

  static Future<void> delete(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final store = await loadAll();
    if (!store.containsKey(key)) return;
    store.remove(key);
    await prefs.setString(prefsKey, jsonEncode(store));
    revision.value += 1;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
    revision.value += 1;
  }

  static Future<({String? exact, Map<String, String> matches})> recall(
    String query,
  ) async {
    final store = await loadAll();
    final exact = store[query];
    if (exact != null) {
      return (exact: exact, matches: <String, String>{query: exact});
    }
    final lower = query.toLowerCase();
    final matches = <String, String>{
      for (final entry in store.entries)
        if (entry.key.toLowerCase().contains(lower) ||
            entry.value.toLowerCase().contains(lower))
          entry.key: entry.value,
    };
    return (exact: null, matches: matches);
  }
}
