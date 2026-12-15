import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';
import 'native_bridge.dart';

enum LibState { idle, loading, denied, ready }

class LibraryService extends ChangeNotifier {
  LibState state = LibState.idle;
  List<Song> songs = [];
  Set<int> favorites = {};
  bool permanentlyDenied = false;

  final Map<int, Song> _byId = {};
  final Map<int, Uint8List?> _artDone = {};
  final Map<int, Future<Uint8List?>> _artFut = {};

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    favorites = (p.getStringList('favorites') ?? []).map(int.parse).toSet();
    await load();
  }

  Future<void> reloadFavorites() async {
    final p = await SharedPreferences.getInstance();
    favorites = (p.getStringList('favorites') ?? []).map(int.parse).toSet();
    notifyListeners();
  }

  Future<bool> _askPermission() async {
    final res = await [Permission.audio, Permission.storage].request();
    final ok = res.values.any((s) => s.isGranted || s.isLimited);
    permanentlyDenied = !ok && res.values.any((s) => s.isPermanentlyDenied);
    return ok;
  }

  Future<void> load() async {
    state = LibState.loading;
    notifyListeners();
    if (!await _askPermission()) {
      state = LibState.denied;
      notifyListeners();
      return;
    }
    // Notification permission for the playback notification (Android 13+).
    await Permission.notification.request();

    songs = await NativeBridge.songs();
    _albums = null;
    _artists = null;
    _byId
      ..clear()
      ..addEntries(songs.map((s) => MapEntry(s.id, s)));
    state = LibState.ready;
    notifyListeners();
  }

  Future<void> openSettings() => openAppSettings();

  Song? byId(int? id) => id == null ? null : _byId[id];

  // ---- artwork cache ----
  Uint8List? artNow(int id) => _artDone[id];

  Future<Uint8List?> art(int id) => _artFut.putIfAbsent(id, () async {
        final b = await NativeBridge.art(id);
        _artDone[id] = b;
        return b;
      });

  // ---- favorites ----
  bool isFav(int id) => favorites.contains(id);

  Future<void> toggleFav(int id) async {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    favorites = {...favorites};
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    p.setStringList('favorites', favorites.map((e) => '$e').toList());
  }

  List<Song> get favoriteSongs => songs.where((s) => favorites.contains(s.id)).toList();

  // ---- grouping ----
  Map<String, List<Song>>? _albums;
  Map<String, List<Song>>? _artists;

  Map<String, List<Song>> get albums => _albums ??= _group((s) => s.albumLabel);
  Map<String, List<Song>> get artists => _artists ??= _group((s) => s.artistLabel);

  Map<String, List<Song>> _group(String Function(Song) key) {
    final m = <String, List<Song>>{};
    for (final s in songs) {
      m.putIfAbsent(key(s), () => []).add(s);
    }
    return m;
  }




}
