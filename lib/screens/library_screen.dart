import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../services/library_service.dart';
import '../theme/settings_controller.dart';
import '../widgets/appear.dart';
import '../widgets/art_image.dart';
import '../widgets/glass.dart';
import '../widgets/song_tile.dart';
import 'shell.dart';
import 'song_list_screen.dart';

enum _Sort { recent, title, artist, duration }

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _view = 0; // songs, albums, artists
  _Sort _sort = _Sort.recent;

  List<Song> _sorted() {
    final l = [...musicLib.songs];
    switch (_sort) {
      case _Sort.recent:
        break;
      case _Sort.title:
        l.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case _Sort.artist:
        l.sort((a, b) => a.artistLabel.toLowerCase().compareTo(b.artistLabel.toLowerCase()));
      case _Sort.duration:
        l.sort((a, b) => b.durationMs.compareTo(a.durationMs));
    }
    return l;
  }

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return ListenableBuilder(
      listenable: musicLib,
      builder: (context, _) {
        final ready = musicLib.state == LibState.ready && musicLib.songs.isNotEmpty;
        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                child: Row(
                  children: [
                    Text('Library',
                        style: TextStyle(
                            color: p.textPrimary, fontSize: 28, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    if (ready && _view == 0)
                      PopupMenuButton<_Sort>(
                        icon: Icon(Icons.sort_rounded, color: p.textPrimary),
                        initialValue: _sort,
                        onSelected: (v) => setState(() => _sort = v),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: _Sort.recent, child: Text('Recently added')),
                          PopupMenuItem(value: _Sort.title, child: Text('Title')),
                          PopupMenuItem(value: _Sort.artist, child: Text('Artist')),
                          PopupMenuItem(value: _Sort.duration, child: Text('Duration')),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _Segmented(
                  labels: const ['Songs', 'Albums', 'Artists'],
                  index: _view,
                  onChanged: (i) => setState(() => _view = i),
                ),
              ),
              const SizedBox(height: 14),
              if (ready)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: ['Downloaded', 'Albums', 'Artists'][_view],
                        style: TextStyle(color: p.accent, fontSize: 16)),
                    TextSpan(
                        text: '  ${[
                          musicLib.songs.length,
                          musicLib.albums.length,
                          musicLib.artists.length
                        ][_view]}',
                        style: TextStyle(color: p.textSecondary, fontSize: 15)),
                  ])),
                ),
              const SizedBox(height: 10),
              Expanded(
                child: !ready
                    ? ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: const [LibraryStateView()])
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: KeyedSubtree(
                          key: ValueKey('$_view$_sort'),
                          child: switch (_view) {
                            0 => _songs(),
                            1 => _albums(context),
                            _ => _artists(context),
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _songs() {
    final list = _sorted();
    return RefreshIndicator(
      onRefresh: musicLib.load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, kBottomSpace),
        itemCount: list.length,
        itemBuilder: (_, i) => Appear(
          index: i,
          child: SongTile(song: list[i], queue: list, index: i),
        ),
      ),
    );
  }

  Widget _albums(BuildContext context) {
    final p = settings.palette;
    final entries = musicLib.albums.entries.toList();
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, kBottomSpace),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: 0.74),
      itemCount: entries.length,
      itemBuilder: (_, i) {
        final e = entries[i];
        return Appear(
          index: i,
          child: GlassBox(
            onTap: () => Navigator.of(context)
                .push(SongListScreen.route(title: e.key, songs: e.value)),
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (_, c) =>
                      ArtImage(song: e.value.first, size: c.maxWidth, radius: 16),
                ),
                const SizedBox(height: 10),
                Text(e.key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                Text('${e.value.length} songs',
                    style: TextStyle(color: p.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _artists(BuildContext context) {
    final p = settings.palette;
    final entries = musicLib.artists.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, kBottomSpace),
      itemCount: entries.length,
      itemBuilder: (_, i) {
        final e = entries[i];
        return Appear(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassBox(
              onTap: () => Navigator.of(context)
                  .push(SongListScreen.route(title: e.key, songs: e.value)),
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  ArtImage(song: e.value.first, size: 54, circle: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: p.textPrimary, fontWeight: FontWeight.w600, fontSize: 15)),
                        Text('${e.value.length} songs',
                            style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textSecondary),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Segmented extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const _Segmented({required this.labels, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return GlassBox(
      radius: BorderRadius.circular(30),
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth / labels.length;
        return SizedBox(
          height: 40,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutQuint,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: BouncyTap(
                        onTap: () => onChanged(i),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 250),
                            style: TextStyle(
                              color: i == index ? p.onAccent : p.textSecondary,
                              fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                            ),
                            child: Text(labels[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}
