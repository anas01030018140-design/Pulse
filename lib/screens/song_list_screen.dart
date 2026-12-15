import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../theme/settings_controller.dart';
import '../utils.dart';
import '../widgets/appear.dart';
import '../widgets/art_image.dart';
import '../widgets/glass.dart';
import '../widgets/song_tile.dart';
import 'shell.dart';

/// Album / artist detail page.
class SongListScreen extends StatelessWidget {
  final String title;
  final List<Song> songs;
  const SongListScreen({super.key, required this.title, required this.songs});

  static Route route({required String title, required List<Song> songs}) => PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => SongListScreen(title: title, songs: songs),
        transitionsBuilder: (_, a, __, c) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0.06, 0), end: Offset.zero)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: c,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    final total = songs.fold<int>(0, (s, e) => s + e.durationMs);
    return PageFrame(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CircleIconButton(
                  icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
            ),
            const SizedBox(height: 16),
            Center(child: ArtImage(song: songs.first, size: 180, radius: 28)),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textPrimary, fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${songs.length} songs · ${fmtDur(Duration(milliseconds: total))}',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textSecondary, fontSize: 13)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: () => audio.playSongs(songs, 0),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: p.textPrimary,
                        side: BorderSide(color: p.textSecondary.withValues(alpha: 0.4)),
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: () => audio.playSongs(songs, 0, shuffle: true),
                    icon: const Icon(Icons.shuffle_rounded),
                    label: const Text('Shuffle'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < songs.length; i++)
              Appear(index: i, child: SongTile(song: songs[i], queue: songs, index: i)),
          ],
        ),
      ),
    );
  }
}
