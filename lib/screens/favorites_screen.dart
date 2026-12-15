import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/settings_controller.dart';
import '../widgets/appear.dart';
import '../widgets/song_tile.dart';
import 'shell.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return ListenableBuilder(
      listenable: musicLib,
      builder: (context, _) {
        final favs = musicLib.favoriteSongs;
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, kBottomSpace),
            children: [
              Row(
                children: [
                  Text('Favorites',
                      style: TextStyle(
                          color: p.textPrimary, fontSize: 28, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  if (favs.isNotEmpty)
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: p.accent),
                      onPressed: () => audio.playSongs(favs, 0, shuffle: true),
                      icon: Icon(Icons.shuffle_rounded, color: p.onAccent),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (favs.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Column(
                    children: [
                      Icon(Icons.favorite_border_rounded, size: 56, color: p.textSecondary),
                      const SizedBox(height: 12),
                      Text('No favorites yet',
                          style: TextStyle(color: p.textPrimary, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('Tap ♥ in the player or long-press a song.',
                          style: TextStyle(color: p.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              for (var i = 0; i < favs.length; i++)
                Appear(
                  key: ValueKey(favs[i].id),
                  index: i,
                  child: SongTile(song: favs[i], queue: favs, index: i),
                ),
            ],
          ),
        );
      },
    );
  }
}
