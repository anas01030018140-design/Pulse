import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../theme/settings_controller.dart';
import '../utils.dart';
import 'art_image.dart';
import 'dialogs.dart';
import 'glass.dart';
import 'visualizer.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final List<Song> queue;
  final int index;

  const SongTile({super.key, required this.song, required this.queue, required this.index});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    // Rebuild only when the current song changes (not on every player event).
    return ValueListenableBuilder<int?>(
      valueListenable: audio.currentId,
      builder: (context, curId, _) {
        final isCurrent = curId == song.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AnimatedScale(
            scale: isCurrent ? 1.0 : 0.985,
            duration: const Duration(milliseconds: 250),
            child: GlassBox(
              onTap: () => isCurrent ? audio.toggle() : audio.playSongs(queue, index),
              onLongPress: () => showSongSheet(context, song),
              radius: BorderRadius.circular(18),
              color: isCurrent ? p.surfaceHigh : null,
              padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      ArtImage(song: song, size: 54),
                      AnimatedOpacity(
                        opacity: isCurrent ? 1 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: Container(
                          width: 54,
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: isCurrent
                              ? ValueListenableBuilder<bool>(
                                  valueListenable: audio.isPlaying,
                                  builder: (_, playing, __) =>
                                      EqIndicator(playing: playing, color: p.accent),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: isCurrent ? p.accent : p.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15)),
                        const SizedBox(height: 3),
                        Text(song.artistLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                        const SizedBox(height: 2),
                        Text('${fmtDur(song.duration)}  ·  ${fmtSize(song.size)}',
                            style: TextStyle(
                                color: p.textSecondary.withValues(alpha: 0.7), fontSize: 11.5)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => showSongSheet(context, song),
                    icon: Icon(Icons.more_vert_rounded, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

void showSongSheet(BuildContext context, Song song) {
  final p = settings.palette;
  showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                ArtImage(song: song, size: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(song.title,
                          maxLines: 2,
                          style: TextStyle(
                              color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('${song.artistLabel} · ${song.albumLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _sheetItem(ctx, Icons.play_arrow_rounded, 'Play', () => audio.playSongs([song], 0)),
            _sheetItem(ctx, Icons.queue_play_next_rounded, 'Play next', () => audio.playNext(song)),
            _sheetItem(ctx, Icons.add_to_queue_rounded, 'Add to queue', () => audio.addToQueue(song)),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.playlist_add_rounded, color: p.accent),
              title: Text('Add to playlist', style: TextStyle(color: p.textPrimary)),
              onTap: () {
                Navigator.pop(ctx);
                addToPlaylistSheet(context, song);
              },
            ),
            _sheetItem(
              ctx,
              musicLib.isFav(song.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              musicLib.isFav(song.id) ? 'Remove from favorites' : 'Add to favorites',
              () => musicLib.toggleFav(song.id),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${fmtDur(song.duration)} · ${fmtSize(song.size)} · added ${timeAgo(song.dateAdded)}',
                style: TextStyle(color: p.textSecondary, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _sheetItem(BuildContext ctx, IconData icon, String label, VoidCallback onTap) {
  final p = settings.palette;
  return ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: p.accent),
    title: Text(label, style: TextStyle(color: p.textPrimary)),
    onTap: () {
      Navigator.pop(ctx);
      onTap();
    },
  );
}
