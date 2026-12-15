import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Bridges just_audio <-> Android MediaSession (notification, lock screen,
/// Bluetooth buttons, quick-settings media controls).
class PulseAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer player = AudioPlayer();

  PulseAudioHandler() {
    player.playbackEventStream.listen(_broadcast, onError: (_, __) {});
    player.playingStream.listen((_) => _broadcast());
    player.loopModeStream.listen((_) => _broadcast());
    player.shuffleModeEnabledStream.listen((_) => _broadcast());
    player.currentIndexStream.listen((i) {
      final q = queue.value;
      if (i != null && i < q.length) mediaItem.add(q[i]);
    });
    player.durationStream.listen((d) {
      final i = player.currentIndex;
      final q = queue.value;
      if (i != null && d != null && i < q.length && q[i].duration != d) {
        final m = q[i].copyWith(duration: d);
        final nq = [...q]..[i] = m;
        queue.add(nq);
        mediaItem.add(m);
      }
    });
  }

  AudioSource _src(MediaItem m) =>
      AudioSource.uri(Uri.parse(m.extras!['uri'] as String), tag: m);

  Future<void> loadQueue(List<MediaItem> items, int index,
      {bool shuffle = false, bool autoPlay = true, Duration position = Duration.zero}) async {
    queue.add(items);
    // ignore: deprecated_member_use
    final src = ConcatenatingAudioSource(children: items.map(_src).toList());
    await player.setShuffleModeEnabled(shuffle);
    await player.setAudioSource(src, initialIndex: index, initialPosition: position);
    if (shuffle) await player.shuffle();
    mediaItem.add(items[index]);
    if (autoPlay) player.play();
  }

  Future<void> insertNext(MediaItem m) async {
    final src = player.audioSource;
    final i = player.currentIndex;
    // ignore: deprecated_member_use
    if (src is ConcatenatingAudioSource && i != null) {
      // ignore: deprecated_member_use
      await src.insert(i + 1, _src(m));
      queue.add([...queue.value]..insert(i + 1, m));
    } else {
      await loadQueue([m], 0);
    }
  }

  Future<void> removeAt(int index) async {
    final src = player.audioSource;
    // ignore: deprecated_member_use
    if (src is! ConcatenatingAudioSource || index < 0 || index >= queue.value.length) return;
    // ignore: deprecated_member_use
    await src.removeAt(index);
    queue.add([...queue.value]..removeAt(index));
  }

  Future<void> moveItem(int from, int to) async {
    final src = player.audioSource;
    final n = queue.value.length;
    // ignore: deprecated_member_use
    if (src is! ConcatenatingAudioSource || from < 0 || to < 0 || from >= n || to >= n) return;
    // ignore: deprecated_member_use
    await src.move(from, to);
    final q = [...queue.value];
    q.insert(to, q.removeAt(from));
    queue.add(q);
  }

  Future<void> append(MediaItem m) async {
    final src = player.audioSource;
    // ignore: deprecated_member_use
    if (src is ConcatenatingAudioSource) {
      // ignore: deprecated_member_use
      await src.add(_src(m));
      queue.add([...queue.value, m]);
    } else {
      await loadQueue([m], 0);
    }
  }

  Future<void> clearQueue() async {
    await player.stop();
    final src = player.audioSource;
    // ignore: deprecated_member_use
    if (src is ConcatenatingAudioSource) await src.clear();
    queue.add(const []);
    mediaItem.add(null);
  }

  // ---- MediaSession callbacks ----
  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (player.hasNext) await player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    if (player.position > const Duration(seconds: 3) || !player.hasPrevious) {
      await player.seek(Duration.zero);
    } else {
      await player.seekToPrevious();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    await player.seek(Duration.zero, index: index);
    player.play();
  }

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) => player.setLoopMode(
        switch (repeatMode) {
          AudioServiceRepeatMode.none => LoopMode.off,
          AudioServiceRepeatMode.one => LoopMode.one,
          _ => LoopMode.all,
        },
      );

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enable = shuffleMode != AudioServiceShuffleMode.none;
    if (enable) await player.shuffle();
    await player.setShuffleModeEnabled(enable);
  }

  Future<void> cycleRepeat() async {
    const order = [LoopMode.off, LoopMode.all, LoopMode.one];
    await player.setLoopMode(order[(order.indexOf(player.loopMode) + 1) % order.length]);
  }

  Future<void> toggleShuffle() => setShuffleMode(
      player.shuffleModeEnabled ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all);

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'repeat') await cycleRepeat();
    if (name == 'shuffle') await toggleShuffle();
  }

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  void _broadcast([PlaybackEvent? _]) {
    final playing = player.playing;
    final loop = player.loopMode;
    final shuf = player.shuffleModeEnabled;
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.custom(
          androidIcon: switch (loop) {
            LoopMode.off => 'drawable/ic_repeat_off',
            LoopMode.all => 'drawable/ic_repeat_all',
            LoopMode.one => 'drawable/ic_repeat_one',
          },
          label: 'Repeat',
          name: 'repeat',
        ),
        MediaControl.custom(
          androidIcon: shuf ? 'drawable/ic_shuffle_on' : 'drawable/ic_shuffle_off',
          label: 'Shuffle',
          name: 'shuffle',
        ),
      ],
      systemActions: const {
        MediaAction.play,
        MediaAction.pause,
        MediaAction.skipToNext,
        MediaAction.skipToPrevious,
        MediaAction.seek,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: switch (player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: player.currentIndex,
      repeatMode: switch (loop) {
        LoopMode.off => AudioServiceRepeatMode.none,
        LoopMode.one => AudioServiceRepeatMode.one,
        LoopMode.all => AudioServiceRepeatMode.all,
      },
      shuffleMode: shuf ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    ));
  }
}
