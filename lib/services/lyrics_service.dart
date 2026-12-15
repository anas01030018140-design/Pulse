import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';
import 'native_bridge.dart';

class LyricLine {
  final Duration? time;
  final String text;
  const LyricLine(this.time, this.text);
}

class Lyrics {
  final List<LyricLine> lines;
  final bool synced;
  const Lyrics(this.lines, this.synced);

  /// Index of the line to highlight at [pos].
  int indexAt(Duration pos, Duration total) {
    if (lines.isEmpty) return -1;
    if (!synced) {
      if (total.inMilliseconds <= 0) return 0;
      return (pos.inMilliseconds / total.inMilliseconds * lines.length)
          .floor()
          .clamp(0, lines.length - 1);
    }
    final p = pos + const Duration(milliseconds: 250);
    var idx = -1;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].time! <= p) {
        idx = i;
      } else {
        break;
      }
    }
    return idx;
  }
}

final _stamp = RegExp(r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]');
final _meta = RegExp(r'^\s*\[[a-zA-Z]+:.*\]\s*$');

/// Parses LRC ([mm:ss.xx] text) or plain text lyrics.
Lyrics? parseLyrics(String raw) {
  final out = <LyricLine>[];
  var synced = false;
  for (final line in raw.split(RegExp(r'\r?\n'))) {
    final stamps = _stamp.allMatches(line).toList();
    final text = line.replaceAll(_stamp, '').trim();
    if (stamps.isEmpty) {
      if (_meta.hasMatch(line)) continue;
      if (text.isNotEmpty) out.add(LyricLine(null, text));
      continue;
    }
    synced = true;
    for (final m in stamps) {
      final frac = m[3];
      final ms = frac == null ? 0 : int.parse(frac.padRight(3, '0').substring(0, 3));
      out.add(LyricLine(
        Duration(minutes: int.parse(m[1]!), seconds: int.parse(m[2]!), milliseconds: ms),
        text.isEmpty ? '♪' : text,
      ));
    }
  }
  if (synced) {
    out.removeWhere((l) => l.time == null);
    out.sort((a, b) => a.time!.compareTo(b.time!));
  }
  if (out.isEmpty) return null;
  return Lyrics(out, synced);
}

/// Lyrics lookup: cache -> embedded (ID3 USLT) -> LRCLIB online.
class LyricsService {
  final Map<int, Future<Lyrics?>> _cache = {};

  Future<Lyrics?> get(Song s) {
    final f = _cache.putIfAbsent(s.id, () => _load(s));
    // Don't remember failures: a slow network shouldn't mean "no lyrics" forever.
    f.then((l) {
      if (l == null) _cache.remove(s.id);
    });
    return f;
  }

  void retry(Song s) => _cache.remove(s.id);

  Future<Lyrics?> _load(Song s) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'lyr_${s.id}';
    final cached = prefs.getString(key);
    if (cached != null && cached.isNotEmpty) return parseLyrics(cached);

    final embedded = await NativeBridge.lyrics(s.id);
    if (embedded != null && embedded.trim().isNotEmpty) {
      final l = parseLyrics(embedded);
      if (l != null) return l;
    }

    final online = await _online(s);
    if (online != null) {
      prefs.setString(key, online);
      return parseLyrics(online);
    }
    return null;
  }

  Future<String?> _http(Uri u) async {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await c.getUrl(u);
      req.headers.set('User-Agent', 'Pulse/2.1 (Flutter music player)');
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  String? _pick(Map m) {
    final synced = m['syncedLyrics'];
    if (synced is String && synced.trim().isNotEmpty) return synced;
    final plain = m['plainLyrics'];
    if (plain is String && plain.trim().isNotEmpty) return plain;
    return null;
  }

  /// Step-by-step connection test; returns a readable report.
  Future<String> diagnose(Song? s) async {
    final out = StringBuffer();
    Future<void> step(String name, Future<String> Function() f) async {
      final sw = Stopwatch()..start();
      try {
        out.writeln('✔ $name: ${await f()} (${sw.elapsedMilliseconds} ms)');
      } catch (e) {
        out.writeln('✘ $name: ${e.runtimeType} ${e.toString().split('\n').first}');
      }
    }

    await step('DNS lrclib.net', () async {
      final r = await InternetAddress.lookup('lrclib.net').timeout(const Duration(seconds: 10));
      return r.map((a) => a.address).take(2).join(', ');
    });
    await step('HTTPS lrclib.net', () async {
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      try {
        final req = await c.getUrl(Uri.https('lrclib.net', '/api/search', {'q': 'imagine dragons believer'}));
        req.headers.set('User-Agent', 'Pulse/2.1 (Flutter music player)');
        final res = await req.close().timeout(const Duration(seconds: 20));
        final body = await res.transform(utf8.decoder).join();
        return 'HTTP ${res.statusCode}, ${body.length} bytes';
      } finally {
        c.close();
      }
    });
    if (s != null) {
      out.writeln('');
      out.writeln('Song: "${s.title}" / "${s.artistLabel}" / ${s.duration.inSeconds}s');
      out.writeln('Cleaned title: "${_clean(s.title)}"');
      await step('Embedded lyrics', () async {
        final e = await NativeBridge.lyrics(s.id);
        return (e == null || e.trim().isEmpty) ? 'none' : '${e.length} chars';
      });
      await step('Online lookup', () async {
        final r = await _online(s);
        return r == null ? 'no match' : '${r.length} chars';
      });
    }
    return out.toString();
  }

  /// Strips file extensions, "(Official Video)", "ft. X", brackets, etc.
  String _clean(String t) {
    var r = t
        .replaceAll(RegExp(r'\.(mp3|m4a|flac|wav|ogg|opus|aac)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\(\[][^\)\]]*[\)\]]'), ' ')
        .replaceAll(RegExp(r'\b(official|video|audio|lyrics?|lyric video|hd|hq|remix)\b',
            caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\b(ft|feat)\.?.*$', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'[_|]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return r.isEmpty ? t : r;
  }

  Future<String?> _online(Song s) async {
    final secs = s.duration.inSeconds;
    final hasArtist = s.artistLabel != 'Unknown artist';
    final title = _clean(s.title);

    if (hasArtist) {
      for (final name in {s.title, title}) {
        final body = await _http(Uri.https('lrclib.net', '/api/get', {
          'track_name': name,
          'artist_name': s.artistLabel,
          'duration': '$secs',
        }));
        if (body == null) continue;
        try {
          final m = jsonDecode(body);
          if (m is Map) {
            final r = _pick(m);
            if (r != null) return r;
          }
        } catch (_) {}
      }
    }

    // Long YouTube-style titles: "NAME - ARTISTS | الاسم - الفنانين". Try each part.
    final parts = s.title
        .split(RegExp(r'\s[-–—|]\s|\|'))
        .map(_clean)
        .where((e) => e.length > 1)
        .toList();
    final artist1 = hasArtist ? s.artistLabel.split(RegExp(r'[,&]')).first.trim() : '';
    final queries = <String>{
      if (hasArtist) '$title ${s.artistLabel}',
      for (final part in parts.take(4)) ...[
        part,
        if (artist1.isNotEmpty) '$part $artist1',
      ],
      title,
      if (hasArtist) '${s.title} ${s.artistLabel}',
    }.take(9);
    for (final q in queries) {
      final body = await _http(Uri.https('lrclib.net', '/api/search', {'q': q}));
      if (body == null) continue;
      try {
        final list = jsonDecode(body);
        if (list is! List) continue;
        // Prefer a close duration; accept up to 10s difference, synced first.
        final items = list.whereType<Map>().take(15).where((m) {
          final d = (m['duration'] as num?)?.toInt() ?? 0;
          return secs <= 0 || (d - secs).abs() <= 10;
        }).toList()
          ..sort((a, b) {
            final sa = (a['syncedLyrics'] is String && (a['syncedLyrics'] as String).isNotEmpty) ? 0 : 1;
            final sb = (b['syncedLyrics'] is String && (b['syncedLyrics'] as String).isNotEmpty) ? 0 : 1;
            return sa.compareTo(sb);
          });
        for (final item in items) {
          final r = _pick(item);
          if (r != null) return r;
        }
      } catch (_) {}
    }
    return null;
  }
}
