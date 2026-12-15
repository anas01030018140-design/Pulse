import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';
import 'library_service.dart';

/// User playlists (name -> song ids), stored locally.
class PlaylistService extends ChangeNotifier {
  final LibraryService lib;
  PlaylistService(this.lib);

  final Map<String, List<int>> _lists = {};

  List<String> get names => _lists.keys.toList();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _lists.clear();
    final raw = p.getString('playlists');
    if (raw == null) {
      notifyListeners();
      return;
    }
    try {
      (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) {
        _lists[k] = (v as List).map((e) => (e as num).toInt()).toList();
      });
    } catch (e) {
      debugPrint('playlists load failed: $e');
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('playlists', jsonEncode(_lists));
    notifyListeners();
  }

  /// Songs that still exist on the device.
  List<Song> songs(String name) =>
      (_lists[name] ?? const <int>[]).map(lib.byId).whereType<Song>().toList();

  /// Creates (or appends to) a playlist. Returns the final name.
  Future<String> save(String name, List<Song> songs) async {
    name = name.trim().isEmpty ? 'Playlist' : name.trim();
    final ids = songs.where((s) => s.id >= 0).map((s) => s.id).toList();
    final list = _lists.putIfAbsent(name, () => []);
    for (final id in ids) {
      if (!list.contains(id)) list.add(id);
    }
    await _save();
    return name;
  }

  Future<void> delete(String name) async {
    _lists.remove(name);
    await _save();
  }
}
