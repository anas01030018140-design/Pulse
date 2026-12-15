import 'dart:ui';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../services/lyrics_service.dart';
import '../theme/settings_controller.dart';
import '../widgets/app_background.dart';
import '../widgets/art_image.dart';
import '../widgets/glass.dart';

/// Full-screen lyrics: auto-scrolls to the current line, tap a line to seek.
class LyricsScreen extends StatelessWidget {
  const LyricsScreen({super.key});

  static Route route() => PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, __, ___) => const LyricsScreen(),
        transitionsBuilder: (_, a, __, c) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween(begin: 0.96, end: 1.0)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: c,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return ValueListenableBuilder<int?>(
      valueListenable: audio.currentId,
      builder: (context, _, __) {
        final song = audio.current;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: AppBackground(
            child: Stack(
              children: [
                if (song != null)
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: Opacity(
                        opacity: 0.45,
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                          child: FittedBox(
                            fit: BoxFit.cover,
                            clipBehavior: Clip.hardEdge,
                            child: ArtImage(song: song, size: 160, radius: 0),
                          ),
                        ),
                      ),
                    ),
                  ),
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Row(
                          children: [
                            CircleIconButton(
                                icon: Icons.keyboard_arrow_down_rounded,
                                onTap: () => Navigator.pop(context)),
                            const SizedBox(width: 12),
                            if (song != null) ...[
                              ArtImage(song: song, size: 44, radius: 10),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            color: p.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15)),
                                    Text(song.artistLabel,
                                        maxLines: 1,
                                        style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                                  ],
                                ),
                              ),
                            ] else
                              const Spacer(),
                            ListenableBuilder(
                              listenable: audio,
                              builder: (_, __) => CircleIconButton(
                                icon: Icons.play_arrow_rounded,
                                onTap: audio.toggle,
                                child: PlayPauseIcon(
                                    playing: audio.playing,
                                    color: settings.palette.textPrimary,
                                    size: 46 * 0.46),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: song == null
                            ? Center(
                                child: Text('Nothing playing',
                                    style: TextStyle(color: p.textSecondary)))
                            : _LyricsBody(key: ValueKey(song.id), song: song),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LyricsBody extends StatefulWidget {
  final Song song;
  const _LyricsBody({super.key, required this.song});

  @override
  State<_LyricsBody> createState() => _LyricsBodyState();
}

class _LyricsBodyState extends State<_LyricsBody> {
  final _keys = <int, GlobalKey>{};
  int _lastIdx = -2;
  bool _userScrolling = false;

  void _follow(int idx) {
    if (idx == _lastIdx || idx < 0 || _userScrolling) return;
    _lastIdx = idx;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[idx]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            alignment: 0.4,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return FutureBuilder<Lyrics?>(
      future: lyricsService.get(widget.song),
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Center(child: CircularProgressIndicator(color: p.accent));
        }
        final lyr = snap.data;
        if (lyr == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lyrics_outlined, size: 52, color: p.textSecondary),
                const SizedBox(height: 12),
                Text('No lyrics found', style: TextStyle(color: p.textPrimary, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Embedded lyrics or LRCLIB results will show here.',
                    style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: () {
                    lyricsService.retry(widget.song);
                    setState(() {});
                  },
                  icon: Icon(Icons.refresh_rounded, color: p.accent),
                  label: Text('Try again', style: TextStyle(color: p.accent)),
                ),
              ],
            ),
          );
        }
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is UserScrollNotification) {
              _userScrolling = true;
              Future.delayed(const Duration(seconds: 3), () {
                if (mounted) {
                  _userScrolling = false;
                  _lastIdx = -2;
                }
              });
            }
            return false;
          },
          child: StreamBuilder<Duration>(
            stream: audio.player.positionStream,
            builder: (_, ps) {
              final idx = lyr.indexAt(ps.data ?? Duration.zero, audio.duration);
              _follow(idx);
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 120, 24, 260),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!lyr.synced)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text('Unsynced lyrics',
                            style: TextStyle(color: p.textSecondary, fontSize: 12)),
                      ),
                    for (var i = 0; i < lyr.lines.length; i++)
                      GestureDetector(
                        key: _keys.putIfAbsent(i, () => GlobalKey()),
                        behavior: HitTestBehavior.opaque,
                        onTap: lyr.lines[i].time == null
                            ? null
                            : () => audio.seek(lyr.lines[i].time!),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 300),
                            style: TextStyle(
                              color: i == idx
                                  ? p.textPrimary
                                  : (i < idx
                                      ? p.textSecondary.withValues(alpha: 0.55)
                                      : p.textSecondary.withValues(alpha: 0.35)),
                              fontSize: i == idx ? 26 : 22,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                            child: Text(lyr.lines[i].text),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
