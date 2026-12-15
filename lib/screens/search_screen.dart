import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/settings_controller.dart';
import '../widgets/glass.dart';
import '../widgets/song_tile.dart';
import 'shell.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    final q = _q.trim().toLowerCase();
    final results = q.isEmpty
        ? musicLib.songs
        : musicLib.songs
            .where((s) =>
                s.title.toLowerCase().contains(q) ||
                s.artistLabel.toLowerCase().contains(q) ||
                s.albumLabel.toLowerCase().contains(q))
            .toList();

    return PageFrame(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  CircleIconButton(
                      icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassBox(
                      radius: BorderRadius.circular(30),
                      color: p.surfaceHigh,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        autofocus: true,
                        onChanged: (v) => setState(() => _q = v),
                        style: TextStyle(color: p.textPrimary),
                        cursorColor: p.accent,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Songs, artists, albums',
                          hintStyle: TextStyle(color: p.textSecondary),
                          icon: Icon(Icons.search_rounded, color: p.textSecondary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? Center(child: Text('No results', style: TextStyle(color: p.textSecondary)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                      itemCount: results.length,
                      itemBuilder: (_, i) =>
                          SongTile(song: results[i], queue: results, index: i),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
