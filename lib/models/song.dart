class Song {
  final int id;
  final String title;
  final String artist;
  final String album;
  final int albumId;
  final int durationMs;
  final int size;
  final int dateAdded;
  final String uri;
  final String artUri;

  Song.fromMap(Map m)
      : id = (m['id'] as num).toInt(),
        title = (m['title'] as String?) ?? 'Unknown',
        artist = (m['artist'] as String?) ?? '',
        album = (m['album'] as String?) ?? '',
        albumId = (m['albumId'] as num?)?.toInt() ?? 0,
        durationMs = (m['duration'] as num?)?.toInt() ?? 0,
        size = (m['size'] as num?)?.toInt() ?? 0,
        dateAdded = (m['dateAdded'] as num?)?.toInt() ?? 0,
        uri = m['uri'] as String,
        artUri = (m['artUri'] as String?) ?? '';

  Duration get duration => Duration(milliseconds: durationMs);

  String get artistLabel =>
      (artist.isEmpty || artist == '<unknown>') ? 'Unknown artist' : artist;

  String get albumLabel => album.isEmpty ? 'Unknown album' : album;
}
