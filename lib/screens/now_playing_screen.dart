import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../app_state.dart';
import '../theme/settings_controller.dart';
import '../utils.dart';
import '../widgets/app_background.dart';
import '../widgets/art_image.dart';
import '../widgets/glass.dart';
import '../widgets/lyrics_view.dart';
import 'lyrics_screen.dart';
import '../widgets/pickers.dart';
import '../widgets/dialogs.dart';
import '../services/art_colors.dart';
import '../widgets/visualizer.dart';

/// Full player. Lives inside [ExpandablePlayer], which drives the expand /
/// collapse spring; drags here are forwarded to it frame by frame.
class NowPlayingScreen extends StatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onDragStart;
  final ValueChanged<double> onDragUpdate;
  final ValueChanged<double> onDragEnd;
  final Key? artKey;
  final Key? textKey;
  final ValueListenable<bool>? hideShared;

  const NowPlayingScreen({
    super.key,
    required this.onClose,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    this.artKey,
    this.textKey,
    this.hideShared,
  });

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _icon = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 250), value: audio.playing ? 1 : 0);
  late final Animation<double> _iconCurve =
      CurvedAnimation(parent: _icon, curve: Curves.easeInOutCubic);
  double? _drag;

  Widget _shared(Widget child) {
    final h = widget.hideShared;
    if (h == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: h,
      child: child,
      builder: (_, hide, c) => Opacity(opacity: hide ? 0 : 1, child: c),
    );
  }

  @override
  void initState() {
    super.initState();
    audio.addListener(_syncIcon);
  }

  void _syncIcon() => audio.playing ? _icon.forward() : _icon.reverse();

  @override
  void dispose() {
    audio.removeListener(_syncIcon);
    _icon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final pBase = s.palette;

    return ListenableBuilder(
      listenable: Listenable.merge([audio, musicLib]),
      builder: (context, _) {
        final song = audio.current;
        if (song == null) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: AppBackground(
              child: Center(
                child: TextButton(
                  onPressed: widget.onClose,
                  child: Text('Nothing playing', style: TextStyle(color: pBase.textSecondary)),
                ),
              ),
            ),
          );
        }

        Color? dyn;
        if (s.dynamicColors) {
          dyn = artColors.now(song.id);
          if (dyn == null) {
            artColors.get(song.id).then((c) {
              if (c != null && mounted) setState(() {});
            });
          }
        }
        final p = dyn == null ? pBase : pBase.withAccent(dyn);
        final baseEnd = s.bg == BgStyle.wallpaper
            ? p.bg.withValues(alpha: min(1, s.dim + 0.35))
            : p.bg;
        final around = s.viz == VizStyle.radial || s.viz == VizStyle.pulse;
        final strip = s.viz == VizStyle.bars || s.viz == VizStyle.mirror || s.viz == VizStyle.wave;
        final fav = musicLib.isFav(song.id);

        return GestureDetector(
          onVerticalDragStart: (_) => widget.onDragStart(),
          onVerticalDragUpdate: (d) => widget.onDragUpdate(d.delta.dy),
          onVerticalDragEnd: (d) => widget.onDragEnd(d.primaryVelocity ?? 0),
          child: Scaffold(
              backgroundColor: Colors.transparent,
              body: AppBackground(
                child: Stack(
                  children: [
                    // Blurred artwork backdrop
                    Positioned.fill(
                     child: RepaintBoundary(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 700),
                        child: KeyedSubtree(
                          key: ValueKey(song.id),
                          child: Opacity(
                            opacity: 0.6,
                            child: ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 45, sigmaY: 45),
                              child: FittedBox(
                                fit: BoxFit.cover,
                                clipBehavior: Clip.hardEdge,
                                child: ArtImage(song: song, size: 160, radius: 0),
                              ),
                            ),
                          ),
                        ),
                      ),
                     ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black.withValues(alpha: 0.1), baseEnd],
                            stops: const [0.15, 0.72],
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),
                            _topBar(context),
                            Expanded(
                              child: LayoutBuilder(builder: (_, c) {
                                final artSize = min(c.maxWidth * 0.74, c.maxHeight * 0.74);
                                final box = around ? min(c.maxWidth, artSize + 100) : artSize;
                                return Center(
                                  child: GestureDetector(
                                    onHorizontalDragEnd: (d) {
                                      final v = d.primaryVelocity ?? 0;
                                      if (v < -300) audio.next();
                                      if (v > 300) audio.previous();
                                    },
                                    onDoubleTap: () => musicLib.toggleFav(song.id),
                                    child: SizedBox.square(
                                      dimension: box,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          if (around)
                                            Positioned.fill(
                                              child: RepaintBoundary(
                                                child: Visualizer(
                                                  style: s.viz,
                                                  playing: audio.playing,
                                                  color: p.accent,
                                                  innerRadius: artSize / 2,
                                                ),
                                              ),
                                            ),
                                          _shared(AnimatedScale(
                                            scale: audio.playing ? 1 : 0.9,
                                            duration: const Duration(milliseconds: 450),
                                            curve: Curves.easeOutBack,
                                            child: KeyedSubtree(
                                             key: widget.artKey,
                                             child: RepaintBoundary(
                                             child: AnimatedSwitcher(
                                              duration: const Duration(milliseconds: 450),
                                              transitionBuilder: (ch, a) => FadeTransition(
                                                opacity: a,
                                                child: ScaleTransition(
                                                  scale: Tween(begin: 0.85, end: 1.0).animate(
                                                      CurvedAnimation(
                                                          parent: a, curve: Curves.easeOutBack)),
                                                  child: ch,
                                                ),
                                              ),
                                              child: ShapedArt(
                                                key: ValueKey(song.id),
                                                song: song,
                                                size: artSize,
                                                shape: s.shape,
                                                spinning: audio.playing && s.rotateArt,
                                                glow: p.accent,
                                              ),
                                             ),
                                             ),
                                            ),
                                          )),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                            // Title + favorite
                            Row(
                              children: [
                                Expanded(
                                  child: _shared(KeyedSubtree(
                                   key: widget.textKey,
                                   child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 350),
                                    child: Column(
                                      key: ValueKey(song.id),
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(song.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                color: p.textPrimary,
                                                fontSize: 23,
                                                fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 4),
                                        Text(song.artistLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: p.textSecondary, fontSize: 14)),
                                      ],
                                    ),
                                   ),
                                  )),
                                ),
                                BouncyTap(
                                 pressOnly: true,
                                 child: IconButton(
                                  onPressed: () => musicLib.toggleFav(song.id),
                                  icon: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 300),
                                    transitionBuilder: (c, a) => ScaleTransition(
                                        scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
                                        child: c),
                                    child: Icon(
                                      fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                      key: ValueKey(fav),
                                      color: fav ? p.accent : p.textPrimary,
                                      size: 28,
                                    ),
                                  ),
                                 ),
                                ),
                              ],
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              child: s.lyrics
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: GestureDetector(
                                        onTap: () =>
                                            Navigator.of(context).push(LyricsScreen.route()),
                                        child: LyricsView(key: ValueKey(song.id), song: song),
                                      ),
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                            SizedBox(
                              height: strip ? 54 : 14,
                              child: strip
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: RepaintBoundary(
                                        child: Visualizer(
                                            style: s.viz, playing: audio.playing, color: p.accent),
                                      ),
                                    )
                                  : null,
                            ),
                            _progress(p),
                            const SizedBox(height: 10),
                            _controls(p),
                            const SizedBox(height: 14),
                            _bottomRow(context, p),
                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        );
      },
    );
  }

  Widget _topBar(BuildContext context) {
    final p = settings.palette;
    return Row(
      children: [
        CircleIconButton(
            icon: Icons.keyboard_arrow_down_rounded, onTap: widget.onClose),
        Expanded(
          child: Column(
            children: [
              Text('NOW PLAYING',
                  style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text('${(audio.currentIndex ?? 0) + 1} of ${audio.queue.length}',
                  style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        CircleIconButton(
            icon: Icons.lyrics_outlined,
            onTap: () => Navigator.of(context).push(LyricsScreen.route())),
        const SizedBox(width: 8),
        CircleIconButton(icon: Icons.tune_rounded, onTap: () => _optionsSheet(context)),
      ],
    );
  }

  Widget _progress(dynamic p) {
    return StreamBuilder<Duration>(
      stream: audio.player.positionStream,
      builder: (_, snap) {
        final dur = audio.duration.inMilliseconds.toDouble();
        final max = dur <= 0 ? 1.0 : dur;
        final pos = (_drag ?? (snap.data?.inMilliseconds.toDouble() ?? 0)).clamp(0.0, max);
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                activeTrackColor: p.accent,
                thumbColor: p.accent,
              ),
              child: Slider(
                value: pos,
                max: max,
                onChanged: (v) => setState(() => _drag = v),
                onChangeEnd: (v) {
                  audio.seek(Duration(milliseconds: v.round()));
                  setState(() => _drag = null);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  Text(fmtDur(Duration(milliseconds: pos.round())),
                      style: TextStyle(color: p.textSecondary, fontSize: 12)),
                  const Spacer(),
                  Text('-${fmtDur(Duration(milliseconds: (max - pos).round()))}',
                      style: TextStyle(color: p.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _playButton(dynamic p) {
    final Color accent = p.accent;
    return Pressable(
      onTap: audio.toggle,
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          color: accent,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 26, offset: const Offset(0, 8)),
          ],
        ),
        child: Center(
          child: AnimatedIcon(
            icon: AnimatedIcons.play_pause,
            progress: _iconCurve,
            color: p.onAccent,
            size: 38,
          ),
        ),
      ),
    );
  }

  Widget _controls(dynamic p) {
    if (settings.controls == ControlStyle.seek) return _seekControls(p);
    final loop = audio.loopMode;
    final Color accent = p.accent;
    final Color text = p.textPrimary;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ToggleIcon(
          icon: Icons.shuffle_rounded,
          active: audio.shuffle,
          color: audio.shuffle ? accent : text,
          onTap: audio.toggleShuffle,
        ),
        CircleIconButton(icon: Icons.skip_previous_rounded, size: 54, onTap: audio.previous),
        _playButton(p),
        CircleIconButton(icon: Icons.skip_next_rounded, size: 54, onTap: audio.next),
        _ToggleIcon(
          icon: loop == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
          active: loop != LoopMode.off,
          color: loop != LoopMode.off ? accent : text,
          onTap: audio.cycleLoop,
        ),
      ],
    );
  }

  /// Layout: speed · -15s · play · +15s · queue
  Widget _seekControls(dynamic p) {
    final Color text = p.textPrimary;
    final Color accent = p.accent;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Pressable(
          onTap: () => _speedSheet(context),
          child: SizedBox(
            width: 48,
            height: 52,
            child: Center(
              child: Text(_speedLabel(),
                  style: TextStyle(
                      color: audio.speed != 1 ? accent : text,
                      fontSize: 19,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        Pressable(
          onTap: () => audio.seekBy(const Duration(seconds: -15)),
          child: _SkipIcon(forward: false, color: text),
        ),
        _playButton(p),
        Pressable(
          onTap: () => audio.seekBy(const Duration(seconds: 15)),
          child: _SkipIcon(forward: true, color: text),
        ),
        Pressable(
          onTap: () => _queueSheet(context),
          child: SizedBox(
            width: 48,
            height: 52,
            child: Icon(Icons.format_list_bulleted_rounded, color: text, size: 28),
          ),
        ),
      ],
    );
  }

  String _speedLabel() {
    final v = audio.speed;
    return v % 1 == 0 ? '${v.toInt()}x' : '${v}x';
  }

  Widget _bottomRow(BuildContext context, dynamic p) {
    final sleepLeft = audio.sleepAt?.difference(DateTime.now());
    final Color accent = p.accent;
    final Color sec = p.textSecondary;
    final loop = audio.loopMode;

    final sleep = _MiniAction(
      icon: Icons.bedtime_outlined,
      label: audio.sleepAfterTrack
          ? 'End'
          : (sleepLeft != null ? '${sleepLeft.inMinutes + 1}m' : 'Sleep'),
      color: (sleepLeft != null || audio.sleepAfterTrack) ? accent : sec,
      onTap: () => _sleepSheet(context),
    );
    final lyrics = _MiniAction(
      icon: Icons.lyrics_outlined,
      label: 'Lyrics',
      color: accent,
      onTap: () => Navigator.of(context).push(LyricsScreen.route()),
    );

    final items = settings.controls == ControlStyle.seek
        ? [
            _MiniAction(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              color: audio.shuffle ? accent : sec,
              onTap: audio.toggleShuffle,
            ),
            sleep,
            lyrics,
            _MiniAction(
              icon: loop == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
              label: loop == LoopMode.off ? 'Repeat' : (loop == LoopMode.one ? 'One' : 'All'),
              color: loop != LoopMode.off ? accent : sec,
              onTap: audio.cycleLoop,
            ),
          ]
        : [
            sleep,
            lyrics,
            _MiniAction(
              icon: Icons.speed_rounded,
              label: _speedLabel(),
              color: audio.speed != 1 ? accent : sec,
              onTap: () => _speedSheet(context),
            ),
            _MiniAction(
              icon: Icons.queue_music_rounded,
              label: 'Queue',
              color: sec,
              onTap: () => _queueSheet(context),
            ),
          ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: items,
    );
  }

  // ---------- sheets ----------

  void _optionsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Settings(
        controller: settings,
        child: Builder(builder: (ctx) {
          final p = Settings.of(ctx).palette;
          final s = Settings.of(ctx);
          Widget h(String t) => Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 10),
                child: Text(t,
                    style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 12,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600)),
              );
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SingleChildScrollView(
               child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  h('ARTWORK SHAPE'),
                  const ShapePicker(),
                  const SizedBox(height: 12),
                  h('VISUALIZER'),
                  const VizPicker(),
                  const SizedBox(height: 12),
                  h('CONTROLS'),
                  const ControlsPicker(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Show lyrics', style: TextStyle(color: p.textPrimary)),
                    subtitle: Text('Embedded or online (LRCLIB)',
                        style: TextStyle(color: p.textSecondary, fontSize: 12)),
                    value: s.lyrics,
                    onChanged: s.setLyrics,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Rotate artwork', style: TextStyle(color: p.textPrimary)),
                    subtitle: Text('Circle & vinyl spin while playing',
                        style: TextStyle(color: p.textSecondary, fontSize: 12)),
                    value: s.rotateArt,
                    onChanged: s.setRotate,
                  ),
                ],
               ),
              ),
            ),
          );
        }),
      ),
    );
  }

  void _sleepSheet(BuildContext context) {
    final p = settings.palette;
    const opts = [0, 10, 15, 30, 45, 60, 90];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Sleep timer',
                style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.skip_next_rounded, color: p.accent),
              title: Text('End of this track', style: TextStyle(color: p.textPrimary)),
              onTap: () {
                audio.setSleepAfterTrack();
                Navigator.pop(ctx);
              },
            ),
            for (final m in opts)
              ListTile(
                leading: Icon(m == 0 ? Icons.timer_off_outlined : Icons.timer_outlined,
                    color: p.accent),
                title: Text(m == 0 ? 'Off' : '$m minutes', style: TextStyle(color: p.textPrimary)),
                onTap: () {
                  audio.setSleep(m == 0 ? null : Duration(minutes: m));
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _speedSheet(BuildContext context) {
    final p = settings.palette;
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Playback speed',
                  style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final v in speeds)
                    ChoiceChip(
                      label: Text('${v}x'),
                      selected: audio.speed == v,
                      selectedColor: p.accent,
                      labelStyle: TextStyle(
                          color: audio.speed == v ? p.onAccent : p.textPrimary,
                          fontWeight: FontWeight.w600),
                      onSelected: (_) {
                        audio.setSpeed(v);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _queueSheet(BuildContext context) {
    final p = settings.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        builder: (_, sc) => ListenableBuilder(
          listenable: audio,
          builder: (_, __) {
            final q = audio.queue;
            final cur = audio.currentIndex;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 8, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Up next  ·  ${q.length}',
                            style: TextStyle(
                                color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'Save as playlist',
                        icon: Icon(Icons.playlist_add_rounded, color: p.accent),
                        onPressed: q.isEmpty ? null : () => saveQueueAsPlaylist(ctx, q),
                      ),
                      IconButton(
                        tooltip: 'Clear queue',
                        icon: Icon(Icons.delete_sweep_rounded, color: p.textSecondary),
                        onPressed: q.isEmpty
                            ? null
                            : () async {
                                final ok = await confirmDialog(
                                    ctx, 'Clear queue?', 'Playback will stop and the queue will be emptied.');
                                if (ok) {
                                  await audio.clearQueue();
                                  if (ctx.mounted) Navigator.pop(ctx);
                                }
                              },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    scrollController: sc,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: q.length,
                    onReorder: (from, to) {
                      if (to > from) to -= 1;
                      if (from != to) audio.moveInQueue(from, to);
                    },
                    itemBuilder: (_, idx) {
                      final song = q[idx];
                      final isCur = idx == cur;
                      return Dismissible(
                        key: ValueKey('q${song.id}_$idx'),
                        direction: isCur ? DismissDirection.none : DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: p.accent.withValues(alpha: 0.25),
                          child: Icon(Icons.delete_rounded, color: p.accent),
                        ),
                        onDismissed: (_) => audio.removeFromQueue(idx),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          leading: ArtImage(song: song, size: 46, radius: 12),
                          title: Text(song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: isCur ? p.accent : p.textPrimary,
                                  fontWeight: isCur ? FontWeight.w700 : FontWeight.w500)),
                          subtitle: Text(song.artistLabel,
                              maxLines: 1, style: TextStyle(color: p.textSecondary, fontSize: 12)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isCur) EqIndicator(playing: audio.playing, color: p.accent),
                              ReorderableDragStartListener(
                                index: idx,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Icon(Icons.drag_handle_rounded, color: p.textSecondary),
                                ),
                              ),
                            ],
                          ),
                          onTap: () => audio.jumpTo(idx),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ToggleIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final Color color;
  final VoidCallback onTap;
  const _ToggleIcon(
      {required this.icon, required this.active, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 52,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => RotationTransition(
                  turns: Tween(begin: 0.75, end: 1.0).animate(a),
                  child: FadeTransition(opacity: a, child: c)),
              child: Icon(icon, key: ValueKey('$icon$active'), color: color, size: 26),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: active ? 5 : 0,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _MiniAction(
      {required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Icon(icon, key: ValueKey('$icon$color'), color: color, size: 22),
            ),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

/// Circular-arrow icon with "15" inside (rewind / forward 15 seconds).
class _SkipIcon extends StatelessWidget {
  final bool forward;
  final Color color;
  const _SkipIcon({required this.forward, required this.color});

  @override
  Widget build(BuildContext context) {
    Widget arrow = Icon(Icons.replay_rounded, color: color, size: 40);
    if (forward) {
      arrow = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(-1, 1, 1),
        child: arrow,
      );
    }
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          arrow,
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('15',
                style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
