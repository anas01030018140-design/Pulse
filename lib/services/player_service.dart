import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song.dart';
import '../app_state.dart' show stats;
import 'audio_handler.dart';
import 'library_service.dart';
import 'native_bridge.dart';

class PlayerService extends ChangeNotifier {
  final LibraryService lib;
  PulseAudioHandler? _handler;

  /// Fine-grained notifiers (cheap to listen to from list items).
  final currentId = ValueNotifier<int?>(null);
  final isPlaying = ValueNotifier<bool>(false);

  final Map<int, Song> _external = {};
  Timer? _sleepTimer;
  DateTime? sleepAt;
  bool sleepAfterTrack = false;
  String _sig = '';

  PlayerService(this.lib);

  PulseAudioHandler get handler => _handler!;
  AudioPlayer get player => handler.player;

  Future<void> init() async {
    try {
      _handler = await AudioService.init(
        builder: () => PulseAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.anas.pulse.playback',
          androidNotificationChannelName: 'Playback',
          androidNotificationChannelDescription: 'Pulse music controls',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
          androidNotificationIcon: 'drawable/ic_stat_pulse',
        ),
      );
    } catch (e) {
      debugPrint('AudioService.init failed: $e');
      _handler = PulseAudioHandler(); // plays without notification
    }
    player.sequenceStateStream.listen((_) => _changed());
    player.playingStream.listen((_) => _changed());
    player.loopModeStream.listen((_) => _changed());
    player.shuffleModeEnabledStream.listen((_) => _changed());
    player.speedStream.listen((_) => _changed());

    // Persist last session (song, queue, position, modes).
    player.currentIndexStream.listen((_) => _saveSession());
    player.playingStream.listen((p) {
      if (!p) _saveSession();
    });
    player.loopModeStream.listen((_) => _saveSession());
    player.shuffleModeEnabledStream.listen((_) => _saveSession());
    _posTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (player.playing) {
        _savePosition();
        stats.tick(5000);
      }
    });
    // Listening history + "stop after this track" sleep mode.
    int? lastIdx;
    player.currentIndexStream.listen((i) {
      stats.onSong(current?.id);
      if (sleepAfterTrack && lastIdx != null && i != lastIdx && player.playing) {
        sleepAfterTrack = false;
        player.pause();
        player.seek(Duration.zero);
        notifyListeners();
      }
      lastIdx = i;
    });
    player.processingStateStream.listen((st) {
      if (st == ProcessingState.completed && sleepAfterTrack) {
        sleepAfterTrack = false;
        notifyListeners();
      }
    });
  }

  // ---------------- last session ----------------
  Timer? _posTimer;
  bool _restoring = false;

  Future<void> _savePosition() async {
    final p = await SharedPreferences.getInstance();
    p.setInt('lastPos', player.position.inMilliseconds);
  }

  Future<void> _saveSession() async {
    if (_restoring) return;
    final c = current;
    if (c == null || c.id < 0) return; // skip files opened from other apps
    final ids = queue.where((s) => s.id >= 0).map((s) => '${s.id}').toList();
    final p = await SharedPreferences.getInstance();
    await p.setStringList('lastQueue', ids);
    await p.setInt('lastId', c.id);
    await p.setInt('lastPos', player.position.inMilliseconds);
    await p.setString('lastLoop', player.loopMode.name);
    await p.setBool('lastShuffle', player.shuffleModeEnabled);
  }

  /// Loads the last played song (paused) so it shows in the mini player on launch.
  Future<void> restoreSession() async {
    if (current != null) return;
    final p = await SharedPreferences.getInstance();
    final ids = p.getStringList('lastQueue');
    final lastId = p.getInt('lastId');
    if (ids == null || ids.isEmpty || lastId == null) return;
    final songs = ids.map((e) => lib.byId(int.tryParse(e))).whereType<Song>().toList();
    var index = songs.indexWhere((s) => s.id == lastId);
    if (index < 0) return;
    final pos = Duration(milliseconds: p.getInt('lastPos') ?? 0);
    _restoring = true;
    try {
      await handler.loadQueue(songs.map(_item).toList(), index,
          shuffle: p.getBool('lastShuffle') ?? false,
          autoPlay: false,
          position: pos < songs[index].duration ? pos : Duration.zero);
      final loop = LoopMode.values.firstWhere((m) => m.name == p.getString('lastLoop'),
          orElse: () => LoopMode.off);
      await player.setLoopMode(loop);
    } catch (e) {
      debugPrint('restoreSession error: $e');
    } finally {
      _restoring = false;
      _changed();
    }
  }

  /// Only notify when something visible actually changed (avoids rebuild storms).
  void _changed() {
    final c = current;
    currentId.value = c?.id;
    isPlaying.value = player.playing;
    final sig = '${c?.id}|${player.playing}|${player.loopMode}|${player.shuffleModeEnabled}|'
        '${player.speed}|${player.sequenceState?.sequence.length}|${player.currentIndex}';
    if (sig != _sig) {
      _sig = sig;
      notifyListeners();
      _syncWidget();
    }
  }

  // ---------------- home-screen widget ----------------
  int widgetAccent = 0xFFFF3B47;
  int? _wId;
  bool? _wPlaying;
  int? _wAccent;

  Future<void> _syncWidget({bool force = false}) async {
    final c = current;
    if (c == null) return;
    final playing = player.playing;
    final songChanged = c.id != _wId;
    if (!force && !songChanged && playing == _wPlaying && widgetAccent == _wAccent) return;
    _wId = c.id;
    _wPlaying = playing;
    _wAccent = widgetAccent;
    final art = songChanged || force ? (c.id >= 0 ? await lib.art(c.id) : null) : null;
    await NativeBridge.updateWidget(
      title: c.title,
      artist: c.artistLabel,
      playing: playing,
      accent: widgetAccent,
      artChanged: songChanged || force,
      art: art,
    );
  }

  /// Re-push widget state (e.g. after a theme change).
  void refreshWidget({required int accent}) {
    widgetAccent = accent;
    _syncWidget();
  }

  /// Widget buttons.
  Future<void> handleWidgetAction(String action) async {
    if (current == null) await restoreSession();
    switch (action) {
      case 'toggle':
        toggle();
      case 'next':
        await next();
      case 'previous':
        await previous();
    }
  }

  Song? _songOf(IndexedAudioSource? src) {
    final tag = src?.tag;
    if (tag is MediaItem) {
      final id = int.tryParse(tag.id);
      return lib.byId(id) ?? _external[id];
    }
    return null;
  }

  Song? get current => _handler == null ? null : _songOf(player.sequenceState?.currentSource);
  bool get playing => _handler != null && player.playing;
  LoopMode get loopMode => player.loopMode;
  bool get shuffle => player.shuffleModeEnabled;
  double get speed => player.speed;
  int? get currentIndex => player.currentIndex;

  List<Song> get queue {
    final seq = player.sequenceState?.sequence ?? const <IndexedAudioSource>[];
    return seq.map(_songOf).whereType<Song>().toList();
  }

  Duration get duration => player.duration ?? current?.duration ?? Duration.zero;

  MediaItem _item(Song s) => MediaItem(
        id: '${s.id}',
        title: s.title,
        artist: s.artistLabel,
        album: s.albumLabel,
        duration: s.duration,
        artUri: s.artUri.isEmpty ? null : Uri.parse(s.artUri),
        extras: {'uri': s.uri},
      );

  Future<void> playSongs(List<Song> songs, int index, {bool shuffle = false}) async {
    if (songs.isEmpty) return;
    if (shuffle) index = Random().nextInt(songs.length);
    try {
      await handler.loadQueue(songs.map(_item).toList(), index, shuffle: shuffle);
    } catch (e) {
      debugPrint('playSongs error: $e');
    }
  }

  /// Play a file opened from another app ("Open with Pulse").
  Future<void> playExternal(String uri, String title) async {
    final id = -(uri.hashCode.abs() + 1);
    final s = Song.fromMap({
      'id': id,
      'title': title,
      'artist': '',
      'album': '',
      'uri': uri,
    });
    _external[id] = s;
    await playSongs([s], 0);
  }

  Future<void> playNext(Song s) => handler.insertNext(_item(s));

  void toggle() => playing ? handler.pause() : handler.play();
  Future<void> next() => handler.skipToNext();
  Future<void> previous() => handler.skipToPrevious();
  Future<void> seek(Duration d) => handler.seek(d);

  Future<void> seekBy(Duration d) async {
    var t = player.position + d;
    if (t < Duration.zero) t = Duration.zero;
    if (t > duration) t = duration;
    await handler.seek(t);
  }

  Future<void> jumpTo(int index) => handler.skipToQueueItem(index);
  Future<void> cycleLoop() => handler.cycleRepeat();
  Future<void> toggleShuffle() => handler.toggleShuffle();
  Future<void> setSpeed(double v) => handler.setSpeed(v);

  // ---- queue management ----
  Future<void> removeFromQueue(int index) => handler.removeAt(index);
  Future<void> moveInQueue(int from, int to) => handler.moveItem(from, to);
  Future<void> addToQueue(Song s) => handler.append(_item(s));
  Future<void> clearQueue() => handler.clearQueue();

  void setSleepAfterTrack() {
    _sleepTimer?.cancel();
    sleepAt = null;
    sleepAfterTrack = true;
    notifyListeners();
  }

  void setSleep(Duration? d) {
    _sleepTimer?.cancel();
    sleepAt = null;
    sleepAfterTrack = false;
    if (d != null) {
      sleepAt = DateTime.now().add(d);
      _sleepTimer = Timer(d, () {
        handler.pause();
        sleepAt = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }
}
