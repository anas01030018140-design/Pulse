import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../models/song.dart';

/// Talks to MainActivity.kt (MediaStore scan, artwork, wallpaper blur).
class NativeBridge {
  static const _ch = MethodChannel('pulse/native');

  /// Audio file the app was opened with ("Open with Pulse"), if any.
  static Future<Map<String, String>?> initialIntent() async {
    try {
      final m = await _ch.invokeMapMethod<String, String>('initialIntent');
      return m;
    } catch (_) {
      return null;
    }
  }

  /// Calls coming from Android: "Open with" files and widget buttons.
  static void listen({
    required void Function(String uri, String title) onOpenUri,
    required void Function(String action) onWidgetAction,
  }) {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'openUri' && call.arguments is Map) {
        final m = call.arguments as Map;
        onOpenUri(m['uri'] as String, (m['title'] as String?) ?? 'Audio');
      } else if (call.method == 'widgetAction' && call.arguments is String) {
        onWidgetAction(call.arguments as String);
      }
      return null;
    });
  }

  /// Widget button that launched the app (when it wasn't running).
  static Future<String?> initialWidgetAction() async {
    try {
      return await _ch.invokeMethod<String>('initialWidgetAction');
    } catch (_) {
      return null;
    }
  }

  static Future<void> updateWidget({
    required String title,
    required String artist,
    required bool playing,
    required int accent,
    required bool artChanged,
    Uint8List? art,
  }) async {
    try {
      await _ch.invokeMethod('updateWidget', {
        'title': title,
        'artist': artist,
        'playing': playing,
        'accent': accent,
        'artChanged': artChanged,
        'art': art,
      });
    } catch (_) {}
  }

  static Future<List<Song>> songs() async {
    try {
      final r = await _ch.invokeListMethod<Map>('songs') ?? const [];
      return r.map(Song.fromMap).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Uint8List?> art(int id, {int size = 600}) async {
    try {
      return await _ch.invokeMethod<Uint8List>('art', {'id': id, 'size': size});
    } catch (_) {
      return null;
    }
  }

  /// Embedded lyrics (ID3 USLT) from the audio file, if any.
  static Future<String?> lyrics(int id) async {
    try {
      return await _ch.invokeMethod<String>('lyrics', {'id': id});
    } catch (_) {
      return null;
    }
  }

  static Future<bool> setWallpaperBlur(bool enabled, int radius) async {
    try {
      return await _ch.invokeMethod<bool>(
              'setWallpaperBlur', {'enabled': enabled, 'radius': radius}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> blurSupported() async {
    try {
      return await _ch.invokeMethod<bool>('blurSupported') ?? false;
    } catch (_) {
      return false;
    }
  }
}
