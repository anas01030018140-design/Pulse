import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';
import 'library_service.dart';

/// Local listening statistics. Only song ids, counters and times are stored.
/// Writes are debounced (a few seconds) to avoid constant disk access.
class StatsService extends ChangeNotifier {
  final LibraryService lib;
  StatsService(this.lib);

  final Map<int, int> plays = {};
  final Map<int, int> listenedMs = {};
  final List<int> recent = []; // newest first
  int totalMs = 0;

  Timer? _saveTimer;
  int? _cur;
  int _curMs = 0;
  bool _counted = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    plays.clear();
    listenedMs.clear();
    recent.clear();
    totalMs = 0;
    final raw = p.getString('stats');
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      (m['plays'] as Map? ?? {}).forEach((k, v) => plays[int.parse(k)] = (v as num).toInt());
      (m['ms'] as Map? ?? {}).forEach((k, v) => listenedMs[int.parse(k)] = (v as num).toInt());
      recent.addAll((m['recent'] as List? ?? []).map((e) => (e as num).toInt()));
      totalMs = (m['total'] as num?)?.toInt() ?? 0;
    } catch (e) {
      debugPrint('stats load failed: $e');
    }
  }

  /// Called when the playing song changes.
  void onSong(int? id) {
    if (id == _cur) return;
    _cur = id;
    _curMs = 0;
    _counted = false;
    if (id == null || id < 0) return;
    recent.remove(id);
    recent.insert(0, id);
    if (recent.length > 100) recent.removeRange(100, recent.length);
    _scheduleSave();
    notifyListeners();
  }

  /// Called periodically while audio is actually playing.
  void tick(int ms) {
    final id = _cur;
    if (id == null || id < 0) return;
    totalMs += ms;
    listenedMs[id] = (listenedMs[id] ?? 0) + ms;
    _curMs += ms;
    if (!_counted && _curMs >= 20000) {
      _counted = true;
      plays[id] = (plays[id] ?? 0) + 1;
      notifyListeners();
    }
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer ??= Timer(const Duration(seconds: 10), flush);
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'stats',
        jsonEncode({
          'plays': plays.map((k, v) => MapEntry('$k', v)),
          'ms': listenedMs.map((k, v) => MapEntry('$k', v)),
          'recent': recent,
          'total': totalMs,
        }));
  }

  Future<void> clear() async {
    plays.clear();
    listenedMs.clear();
    recent.clear();
    totalMs = 0;
    _curMs = 0;
    _counted = false;
    await flush();
    notifyListeners();
  }

  // ---- queries (deleted files are skipped automatically) ----
  List<Song> get recentSongs => recent.map(lib.byId).whereType<Song>().take(20).toList();

  List<Song> get topSongs {
    final ids = plays.keys.where((k) => lib.byId(k) != null).toList()
      ..sort((a, b) => plays[b]!.compareTo(plays[a]!));
    return ids.take(20).map((e) => lib.byId(e)!).toList();
  }

  /// name -> total plays, sorted desc.
  List<MapEntry<String, int>> _top(String Function(Song) key) {
    final m = <String, int>{};
    plays.forEach((id, c) {
      final s = lib.byId(id);
      if (s != null) m[key(s)] = (m[key(s)] ?? 0) + c;
    });
    return (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(5).toList();
  }

  List<MapEntry<String, int>> get topArtists => _top((s) => s.artistLabel);
  List<MapEntry<String, int>> get topAlbums => _top((s) => s.albumLabel);
}
