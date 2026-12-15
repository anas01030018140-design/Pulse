import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';

Future<bool> confirmDialog(BuildContext context, String title, String body,
    {String action = 'Confirm'}) async {
  final p = settings.palette;
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.surfaceHigh,
      title: Text(title, style: TextStyle(color: p.textPrimary)),
      content: Text(body, style: TextStyle(color: p.textSecondary)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary))),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action, style: TextStyle(color: p.accent))),
      ],
    ),
  );
  return r ?? false;
}

/// Asks for a name, then stores [songs] as a playlist.
Future<void> saveQueueAsPlaylist(BuildContext context, List<Song> songs) async {
  final p = settings.palette;
  final ctrl = TextEditingController(text: 'My playlist');
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.surfaceHigh,
      title: Text('Save as playlist', style: TextStyle(color: p.textPrimary)),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        style: TextStyle(color: p.textPrimary),
        decoration: const InputDecoration(hintText: 'Playlist name'),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary))),
        TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text('Save', style: TextStyle(color: p.accent))),
      ],
    ),
  );
  if (name == null) return;
  final saved = await playlists.save(name, songs);
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Saved to "$saved"')));
  }
}

/// Bottom sheet: pick an existing playlist or create a new one for [song].
Future<void> addToPlaylistSheet(BuildContext context, Song song) async {
  final p = settings.palette;
  await showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: Icon(Icons.add_rounded, color: p.accent),
            title: Text('New playlist', style: TextStyle(color: p.textPrimary)),
            onTap: () {
              Navigator.pop(ctx);
              saveQueueAsPlaylist(context, [song]);
            },
          ),
          for (final n in playlists.names)
            ListTile(
              leading: Icon(Icons.queue_music_rounded, color: p.textSecondary),
              title: Text(n, style: TextStyle(color: p.textPrimary)),
              onTap: () {
                playlists.save(n, [song]);
                Navigator.pop(ctx);
              },
            ),
        ],
      ),
    ),
  );
}
