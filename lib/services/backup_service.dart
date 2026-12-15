import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../app_state.dart';

/// Local backup of settings, theme, favorites, playlists, stats and last queue.
/// Format: one JSON document, copied to / read from the clipboard.
class BackupService {
  static const _magic = 'pulse-backup';

  static Future<String> export() async {
    await stats.flush();
    final p = await SharedPreferences.getInstance();
    final data = <String, dynamic>{};
    for (final k in p.getKeys()) {
      final v = p.get(k);
      if (v is String || v is int || v is double || v is bool) {
        data[k] = v;
      } else if (v is List) {
        data[k] = v.map((e) => '$e').toList();
      }
    }
    return jsonEncode({'app': _magic, 'version': 1, 'data': data});
  }

  /// Returns null if [text] is a valid backup, otherwise a short error message.
  static String? validate(String text) {
    try {
      final m = jsonDecode(text);
      if (m is! Map || m['app'] != _magic || m['data'] is! Map) {
        return 'This is not a Pulse backup.';
      }
      for (final e in (m['data'] as Map).entries) {
        final v = e.value;
        final ok = v is String ||
            v is int ||
            v is double ||
            v is bool ||
            (v is List && v.every((x) => x is String));
        if (e.key is! String || !ok) return 'The backup is corrupted.';
      }
      return null;
    } catch (_) {
      return 'The clipboard does not contain a valid backup.';
    }
  }

  /// Applies a validated backup and reloads the in-memory state.
  static Future<void> restore(String text) async {
    final data = (jsonDecode(text) as Map)['data'] as Map;
    final p = await SharedPreferences.getInstance();
    for (final e in data.entries) {
      final k = e.key as String, v = e.value;
      if (v is bool) {
        await p.setBool(k, v);
      } else if (v is int) {
        await p.setInt(k, v);
      } else if (v is double) {
        await p.setDouble(k, v);
      } else if (v is String) {
        await p.setString(k, v);
      } else if (v is List) {
        await p.setStringList(k, v.cast<String>());
      }
    }
    await settings.reload();
    await musicLib.reloadFavorites();
    await stats.load();
    await playlists.load();
  }
}
