import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app_state.dart';

/// Picks one accent color per album art (tiny 24px decode, cached per song).
class ArtColors {
  final Map<int, Color?> _done = {};
  final Map<int, Future<Color?>> _fut = {};

  Color? now(int id) => _done[id];

  Future<Color?> get(int id) => _fut.putIfAbsent(id, () async {
        final c = await _extract(id);
        _done[id] = c;
        return c;
      });

  Future<Color?> _extract(int id) async {
    try {
      final bytes = await musicLib.art(id);
      if (bytes == null) return null;
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 24, targetHeight: 24);
      final img = (await codec.getNextFrame()).image;
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      img.dispose();
      if (data == null) return null;
      final px = data.buffer.asUint8List();
      // Weighted hue histogram: saturated, mid-light pixels count most.
      final score = List<double>.filled(12, 0);
      final hsls = List<HSLColor?>.filled(12, null);
      for (var i = 0; i + 3 < px.length; i += 4) {
        if (px[i + 3] < 200) continue;
        final hsl = HSLColor.fromColor(Color.fromARGB(255, px[i], px[i + 1], px[i + 2]));
        if (hsl.saturation < 0.2 || hsl.lightness < 0.12 || hsl.lightness > 0.92) continue;
        final b = (hsl.hue / 30).floor() % 12;
        final w = hsl.saturation * (1 - (hsl.lightness - 0.5).abs());
        if (w > score[b]) hsls[b] = hsl;
        score[b] += w;
      }
      var best = 0;
      for (var i = 1; i < 12; i++) {
        if (score[i] > score[best]) best = i;
      }
      final h = hsls[best];
      if (h == null || score[best] <= 0) return null;
      // Keep readable on dark backgrounds.
      return h
          .withSaturation(h.saturation.clamp(0.55, 0.95))
          .withLightness(h.lightness.clamp(0.55, 0.68))
          .toColor();
    } catch (_) {
      return null;
    }
  }
}

final artColors = ArtColors();
