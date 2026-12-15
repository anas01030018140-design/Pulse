import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../services/lyrics_service.dart';
import '../theme/settings_controller.dart';

/// Three-line lyrics: previous (faded), current (bright), next (faded).
class LyricsView extends StatelessWidget {
  final Song song;
  const LyricsView({super.key, required this.song});

  static const double height = 96;

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;

    Widget note(String t, {VoidCallback? onTap}) => GestureDetector(
          onTap: onTap,
          child: Center(
            child: Text(t,
                style: TextStyle(color: p.textSecondary.withValues(alpha: 0.6), fontSize: 13)),
          ),
        );

    return SizedBox(
      height: height,
      child: FutureBuilder<Lyrics?>(
        future: lyricsService.get(song),
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) return note('Loading lyrics…');
          final lyr = snap.data;
          if (lyr == null) return note('No lyrics found');
          return StreamBuilder<Duration>(
            stream: audio.player.positionStream,
            builder: (_, ps) {
              final idx = lyr.indexAt(ps.data ?? Duration.zero, audio.duration);
              return _ThreeLines(lyrics: lyr, index: idx);
            },
          );
        },
      ),
    );
  }
}

class _ThreeLines extends StatelessWidget {
  final Lyrics lyrics;
  final int index;
  const _ThreeLines({required this.lyrics, required this.index});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    final lines = lyrics.lines;
    String at(int i) => (i >= 0 && i < lines.length) ? lines[i].text : '';

    Widget line(String t, bool current) => Text(
          t,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: current ? p.textPrimary : p.textSecondary.withValues(alpha: 0.35),
            fontSize: current ? 17 : 14,
            fontWeight: current ? FontWeight.w600 : FontWeight.w400,
            height: 1.5,
          ),
        );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
          child: c,
        ),
      ),
      layoutBuilder: (cur, prev) => Stack(alignment: Alignment.center, children: [...prev, if (cur != null) cur]),
      child: Column(
        key: ValueKey(index),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          line(at(index - 1), false),
          line(index < 0 ? at(0) : at(index), index >= 0),
          line(index < 0 ? at(1) : at(index + 1), false),
        ],
      ),
    );
  }
}
