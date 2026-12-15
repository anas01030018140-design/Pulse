import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../theme/settings_controller.dart';
import '../utils.dart';
import '../widgets/art_image.dart';
import '../widgets/dialogs.dart';
import '../widgets/glass.dart';
import 'shell.dart';

/// Local listening statistics.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  static Route route() => MaterialPageRoute(builder: (_) => const StatsScreen());

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return PageFrame(
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: stats,
          builder: (context, _) {
            final songs = stats.topSongs.take(5).toList();
            Widget head(String t) => Padding(
                  padding: const EdgeInsets.only(top: 22, bottom: 10),
                  child: Text(t,
                      style: TextStyle(
                          color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
                );
            Widget rank(List<MapEntry<String, int>> l) => Column(
                  children: [
                    if (l.isEmpty)
                      Text('No data yet', style: TextStyle(color: p.textSecondary)),
                    for (var i = 0; i < l.length; i++)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Text('${i + 1}',
                            style: TextStyle(color: p.accent, fontWeight: FontWeight.w700)),
                        title: Text(l[i].key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.textPrimary)),
                        trailing: Text('${l[i].value} plays',
                            style: TextStyle(color: p.textSecondary, fontSize: 12)),
                      ),
                  ],
                );
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
              children: [
                Row(
                  children: [
                    CircleIconButton(
                        icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 14),
                    Text('Listening stats',
                        style: TextStyle(
                            color: p.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 18),
                GlassBox(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Icon(Icons.headphones_rounded, color: p.accent, size: 30),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total listening time',
                              style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                          Text(_fmtTotal(stats.totalMs),
                              style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ),
                ),
                head('Most played tracks'),
                if (songs.isEmpty) Text('No data yet', style: TextStyle(color: p.textSecondary)),
                for (final s in songs) _songRow(s, p),
                head('Most played artists'),
                rank(stats.topArtists),
                head('Most played albums'),
                rank(stats.topAlbums),
                head('History'),
                if (stats.recentSongs.isEmpty)
                  Text('No data yet', style: TextStyle(color: p.textSecondary)),
                for (final s in stats.recentSongs) _songRow(s, p, count: false),
                const SizedBox(height: 22),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: p.accent, side: BorderSide(color: p.accent)),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Clear listening history'),
                  onPressed: () async {
                    if (await confirmDialog(context, 'Clear history?',
                        'All counters and history will be erased.',
                        action: 'Clear')) {
                      stats.clear();
                    }
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _songRow(Song s, dynamic p, {bool count = true}) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: ArtImage(song: s, size: 44, radius: 10),
        title: Text(s.title,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textPrimary)),
        subtitle: Text(s.artistLabel,
            maxLines: 1, style: TextStyle(color: p.textSecondary, fontSize: 12)),
        trailing: count
            ? Text('${stats.plays[s.id] ?? 0}×',
                style: TextStyle(color: p.textSecondary, fontSize: 12))
            : null,
        onTap: () => audio.playSongs([s], 0),
      );

  String _fmtTotal(int ms) {
    final m = ms ~/ 60000;
    return m >= 60 ? '${m ~/ 60}h ${m % 60}m' : '${m}m';
  }
}
