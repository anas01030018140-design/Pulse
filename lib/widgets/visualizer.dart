import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/settings_controller.dart';

/// Animated music visualizer. Motion follows play/pause state.
/// For [VizStyle.radial] / [VizStyle.pulse], [innerRadius] is the artwork radius.
class Visualizer extends StatefulWidget {
  final VizStyle style;
  final bool playing;
  final Color color;
  final double innerRadius;

  const Visualizer({
    super.key,
    required this.style,
    required this.playing,
    required this.color,
    this.innerRadius = 0,
  });

  @override
  State<Visualizer> createState() => _VisualizerState();
}

class _VizModel extends ChangeNotifier {
  double t = 0;
  double level = 0.15;
  void frame() => notifyListeners();
}

class _VisualizerState extends State<Visualizer> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _m = _VizModel();
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final target = widget.playing ? 1.0 : 0.12;
    _m.t += dt * (0.4 + _m.level);
    _m.level += (target - _m.level) * min(1, dt * 4);
    _m.frame(); // repaint only — no widget rebuild
    if (!widget.playing && (_m.level - target).abs() < 0.01) {
      _ticker.stop();
      _last = Duration.zero;
    }
  }

  @override
  void didUpdateWidget(Visualizer old) {
    super.didUpdateWidget(old);
    if (!_ticker.isActive && (widget.playing || widget.style != old.style)) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _VizPainter(_m, widget.style, widget.color, widget.innerRadius),
        size: Size.infinite,
      ),
    );
  }
}

double _noise(int i, double t) {
  final a = sin(t * 3.1 + i * 0.7) * 0.5 + 0.5;
  final b = sin(t * 5.3 + i * 1.9 + cos(t * 1.3 + i)) * 0.5 + 0.5;
  final c = sin(t * 1.7 + i * 0.31) * 0.5 + 0.5;
  return (a * 0.4 + b * 0.4 + c * 0.2).clamp(0.0, 1.0);
}

class _VizPainter extends CustomPainter {
  final _VizModel m;
  final VizStyle style;
  final Color color;
  final double inner;

  _VizPainter(this.m, this.style, this.color, this.inner) : super(repaint: m);

  double get t => m.t;
  double get level => m.level;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case VizStyle.bars:
        _bars(canvas, size, mirror: false);
      case VizStyle.mirror:
        _bars(canvas, size, mirror: true);
      case VizStyle.wave:
        _wave(canvas, size);
      case VizStyle.spectrum:
        _spectrum(canvas, size);
      case VizStyle.minimal:
        _minimal(canvas, size);
      case VizStyle.radial:
        _radial(canvas, size);
      case VizStyle.pulse:
        _pulse(canvas, size);
      case VizStyle.off:
        break;
    }
  }

  void _bars(Canvas canvas, Size size, {required bool mirror}) {
    const n = 34;
    final gap = size.width / n;
    final w = gap * 0.55;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [color, color.withValues(alpha: 0.35)],
      ).createShader(Offset.zero & size);
    for (var i = 0; i < n; i++) {
      final v = 0.08 + _noise(i, t) * 0.92 * level;
      final h = v * (mirror ? size.height : size.height);
      final x = i * gap + (gap - w) / 2;
      final rect = mirror
          ? Rect.fromCenter(
              center: Offset(x + w / 2, size.height / 2), width: w, height: max(w, h))
          : Rect.fromLTWH(x, size.height - h, w, h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(w)), paint);
    }
  }

  /// Low frequencies on the left (taller, slower), highs on the right.
  void _spectrum(Canvas canvas, Size size) {
    const n = 48;
    final gap = size.width / n;
    final w = gap * 0.7;
    final paint = Paint()..color = color;
    for (var i = 0; i < n; i++) {
      final f = i / n;
      final tilt = 1 - f * 0.65; // spectral roll-off
      final v = (0.05 + _noise(i, t * (0.6 + f)) * tilt) * level;
      final h = max(w, v * size.height);
      paint.color = color.withValues(alpha: 0.45 + 0.55 * tilt);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(i * gap + (gap - w) / 2, size.height - h, w, h), Radius.circular(w / 2)),
        paint,
      );
    }
  }

  /// A few soft dots that breathe with the music.
  void _minimal(Canvas canvas, Size size) {
    const n = 5;
    final gap = size.width / (n + 1);
    final paint = Paint();
    for (var i = 0; i < n; i++) {
      final v = 0.25 + _noise(i * 3, t) * 0.75 * level;
      final r = min(size.height / 2, 3 + v * size.height * 0.28);
      paint.color = color.withValues(alpha: 0.4 + 0.6 * v);
      canvas.drawCircle(Offset(gap * (i + 1), size.height / 2), r, paint);
    }
  }

  void _wave(Canvas canvas, Size size) {
    final mid = size.height / 2;
    for (var k = 0; k < 3; k++) {
      final path = Path()..moveTo(0, mid);
      final amp = size.height * 0.4 * level * (1 - k * 0.25);
      for (double x = 0; x <= size.width; x += 3) {
        final p = x / size.width;
        final env = sin(p * pi); // fade edges
        final y = mid +
            sin(p * pi * (3 + k) + t * (2.2 + k * 0.7)) *
                amp *
                env *
                (0.6 + 0.4 * _noise(k, t));
        path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 - k * 0.7
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.9 - k * 0.28),
      );
    }
  }

  void _radial(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const n = 72;
    final r0 = inner + 10;
    final maxLen = min(size.width, size.height) / 2 - r0 - 4;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    for (var i = 0; i < n; i++) {
      final a = i / n * 2 * pi - pi / 2;
      final v = _noise(i % (n ~/ 2), t); // symmetric-ish
      final len = 3 + v * maxLen * level;
      paint.color = color.withValues(alpha: 0.35 + 0.65 * v);
      final dir = Offset(cos(a), sin(a));
      canvas.drawLine(c + dir * r0, c + dir * (r0 + len), paint);
    }
  }

  void _pulse(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = min(size.width, size.height) / 2;
    for (var k = 0; k < 4; k++) {
      final phase = (t * 0.45 + k / 4) % 1.0;
      final r = inner + (maxR - inner) * phase;
      final alpha = (1 - phase) * 0.55 * level;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 + 3 * (1 - phase)
          ..color = color.withValues(alpha: alpha),
      );
    }
    canvas.drawCircle(
      c,
      inner + 6 + 6 * level * _noise(1, t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color.withValues(alpha: 0.6 * level),
    );
  }

  @override
  bool shouldRepaint(covariant _VizPainter o) =>
      o.m != m || o.style != style || o.color != color || o.inner != inner;
}

/// Tiny 4-bar equalizer used on the current song in lists.
class EqIndicator extends StatefulWidget {
  final bool playing;
  final Color color;
  final double size;
  const EqIndicator({super.key, required this.playing, required this.color, this.size = 18});

  @override
  State<EqIndicator> createState() => _EqIndicatorState();
}

class _EqIndicatorState extends State<EqIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.playing) _c.repeat();
  }

  @override
  void didUpdateWidget(EqIndicator old) {
    super.didUpdateWidget(old);
    widget.playing ? _c.repeat() : _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value * 2 * pi;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final v = widget.playing ? 0.3 + 0.7 * (sin(t * (i + 1) + i * 1.3) * 0.5 + 0.5) : 0.3;
              return Container(
                width: widget.size / 6,
                height: widget.size * v,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
