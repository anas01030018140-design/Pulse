import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../services/library_service.dart';
import '../theme/settings_controller.dart';
import '../utils.dart';
import '../widgets/appear.dart';
import '../widgets/art_image.dart';
import '../widgets/dialogs.dart';
import '../widgets/glass.dart';
import '../widgets/song_tile.dart';
import 'search_screen.dart';
import 'song_list_screen.dart';
import 'shell.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onSeeAll;
  const HomeScreen({super.key, required this.onSeeAll});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _cats = ['All', 'Recently added', 'Favorites', 'A–Z', 'Longest'];
  int _cat = 0;

  List<Song> _filtered() {
    final all = musicLib.songs;
    switch (_cat) {
      case 1:
        return all.take(40).toList(); // already sorted by date desc
      case 2:
        return musicLib.favoriteSongs;
      case 3:
        return [...all]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case 4:
        return [...all]..sort((a, b) => b.durationMs.compareTo(a.durationMs));
      default:
        return all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;

    return ListenableBuilder(
      listenable: Listenable.merge([musicLib, stats, playlists]),
      builder: (context, _) {
        final ready = musicLib.state == LibState.ready && musicLib.songs.isNotEmpty;
        final list = ready ? _filtered() : <Song>[];
        final shown = list.take(40).toList();

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, kBottomSpace),
            children: [
              Appear(
                index: 0,
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: p.cardGradient),
                        border: Border.all(color: p.accent, width: 2),
                      ),
                      child: Center(
                        child: Text(settings.displayName[0].toUpperCase(),
                            style: TextStyle(
                                color: p.cardText, fontSize: 20, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const Spacer(),
                    CircleIconButton(
                      icon: Icons.search_rounded,
                      onTap: () => Navigator.of(context).push(_fade(const SearchScreen())),
                    ),
                    const SizedBox(width: 10),
                    CircleIconButton(
                      icon: Icons.shuffle_rounded,
                      onTap: () => audio.playSongs(musicLib.songs, 0, shuffle: true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Appear(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greeting(), style: TextStyle(color: p.textSecondary, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('Hi, ${settings.displayName}',
                        style: TextStyle(
                            color: p.textPrimary, fontSize: 28, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Appear(
                index: 2,
                child: SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _cats.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final sel = i == _cat;
                      return BouncyTap(
                        onTap: () => setState(() => _cat = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOut,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: sel ? p.accent : p.surfaceHigh.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                                color: sel ? p.accent : Colors.white.withValues(alpha: 0.08)),
                          ),
                          child: Text(_cats[i],
                              style: TextStyle(
                                  color: sel ? p.onAccent : p.textSecondary,
                                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (!ready) const LibraryStateView(),
              if (ready) ...[
                const SizedBox(height: 26),
                Appear(
                  index: 3,
                  child: Text('Curated for you',
                      style: TextStyle(
                          color: p.textPrimary, fontSize: 19, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 14),
                Appear(
                  index: 4,
                  child: SizedBox(
                    height: 172,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      children: [
                        _FeaturedCard(
                          title: 'Shuffle all',
                          subtitle: '${musicLib.songs.length} songs, mixed just for you.',
                          song: musicLib.songs.first,
                          icon: Icons.shuffle_rounded,
                          onPlay: () => audio.playSongs(musicLib.songs, 0, shuffle: true),
                        ),
                        const SizedBox(width: 14),
                        _FeaturedCard(
                          title: 'Recently added',
                          subtitle: 'Your newest downloads.',
                          song: musicLib.songs.length > 1 ? musicLib.songs[1] : musicLib.songs.first,
                          icon: Icons.new_releases_rounded,
                          onPlay: () => audio.playSongs(musicLib.songs.take(40).toList(), 0),
                        ),
                        if (musicLib.favoriteSongs.isNotEmpty) ...[
                          const SizedBox(width: 14),
                          _FeaturedCard(
                            title: 'Your favorites',
                            subtitle: '${musicLib.favoriteSongs.length} loved songs.',
                            song: musicLib.favoriteSongs.first,
                            icon: Icons.favorite_rounded,
                            onPlay: () => audio.playSongs(musicLib.favoriteSongs, 0),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (stats.recentSongs.isNotEmpty)
                  _HomeRow(title: 'Recently played', songs: stats.recentSongs),
                if (stats.topSongs.isNotEmpty) _HomeRow(title: 'Most played', songs: stats.topSongs),
                if (playlists.names.any((n) => playlists.songs(n).isNotEmpty)) ...[
                  const SizedBox(height: 26),
                  Text('Playlists',
                      style: TextStyle(
                          color: p.textPrimary, fontSize: 19, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 150,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final n in playlists.names)
                          if (playlists.songs(n).isNotEmpty)
                            _TileCard(
                              title: n,
                              subtitle: '${playlists.songs(n).length} songs',
                              song: playlists.songs(n).first,
                              onTap: () => Navigator.of(context).push(
                                  SongListScreen.route(title: n, songs: playlists.songs(n))),
                              onLongPress: () async {
                                if (await confirmDialog(
                                    context, 'Delete "$n"?', 'Songs stay on your device.',
                                    action: 'Delete')) {
                                  playlists.delete(n);
                                }
                              },
                            ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                Row(
                  children: [
                    Text(_cats[_cat] == 'All' ? 'Your songs' : _cats[_cat],
                        style: TextStyle(
                            color: p.textPrimary, fontSize: 19, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text('${list.length}', style: TextStyle(color: p.accent, fontSize: 15)),
                    const Spacer(),
                    GestureDetector(
                      onTap: widget.onSeeAll,
                      child:
                          Text('See all', style: TextStyle(color: p.textSecondary, fontSize: 13)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 30),
                    child: Center(
                        child: Text('Nothing here yet', style: TextStyle(color: p.textSecondary))),
                  ),
                for (var i = 0; i < shown.length; i++)
                  Appear(
                    key: ValueKey('${_cat}_${shown[i].id}'),
                    index: i + 4,
                    child: SongTile(song: shown[i], queue: list, index: i),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

Route _fade(Widget page) => PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
    );

class _FeaturedCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Song song;
  final IconData icon;
  final VoidCallback onPlay;

  const _FeaturedCard({
    required this.title,
    required this.subtitle,
    required this.song,
    required this.icon,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;
    final w = MediaQuery.sizeOf(context).width * 0.8;
    final text = s.glassCards ? p.textPrimary : p.cardText;

    final inner = Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(color: text, fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(subtitle,
                    maxLines: 2,
                    style: TextStyle(color: text.withValues(alpha: 0.75), fontSize: 12.5)),
                const Spacer(),
                Row(
                  children: [
                    Pressable(
                      onTap: onPlay,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                            color: s.glassCards ? p.accent : const Color(0xFF1A0E1F),
                            shape: BoxShape.circle),
                        child: Icon(Icons.play_arrow_rounded,
                            color: s.glassCards ? p.onAccent : Colors.white, size: 26),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Icon(icon, color: text, size: 21),
                  ],
                ),
              ],
            ),
          ),
          Transform.rotate(
            angle: 0.08,
            child: ArtImage(song: song, size: 100, radius: 24),
          ),
        ],
      ),
    );

    if (s.glassCards) {
      return SizedBox(width: w, child: GlassBox(radius: BorderRadius.circular(26), child: inner));
    }
    return Container(
      width: w,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: p.cardGradient),
        boxShadow: [
          BoxShadow(
              color: p.cardGradient.last.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: inner,
    );
  }
}

class _HomeRow extends StatelessWidget {
  final String title;
  final List<Song> songs;
  const _HomeRow({required this.title, required this.songs});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 26),
        Text(title,
            style: TextStyle(color: p.textPrimary, fontSize: 19, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: songs.length,
            itemBuilder: (_, i) => _TileCard(
              title: songs[i].title,
              subtitle: songs[i].artistLabel,
              song: songs[i],
              onTap: () => audio.playSongs(songs, i),
              onLongPress: () => showSongSheet(context, songs[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _TileCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _TileCard(
      {required this.title,
      required this.subtitle,
      required this.song,
      required this.onTap,
      this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: BouncyTap(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          width: 104,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ArtImage(song: song, size: 104, radius: 18),
              const SizedBox(height: 8),
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.textSecondary, fontSize: 11.5)),
            ],
          ),
        ),
      ),
    );
  }
}
