import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../theme/settings_controller.dart';
import '../utils.dart';

/// Album art from the file's embedded picture, with a gradient fallback.
class ArtImage extends StatelessWidget {
  final Song? song;
  final double size;
  final double radius;
  final bool circle;

  const ArtImage({super.key, this.song, this.size = 52, this.radius = 14, this.circle = false});

  @override
  Widget build(BuildContext context) {
    final id = song?.id ?? 0;
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fallbackColors(id),
        ),
      ),
      child: Icon(Icons.music_note_rounded,
          color: Colors.white.withValues(alpha: 0.9), size: size * 0.42),
    );

    Widget img;
    if (song == null) {
      img = fallback;
    } else {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      img = FutureBuilder<Uint8List?>(
        future: musicLib.art(id),
        initialData: musicLib.artNow(id),
        builder: (_, snap) {
          final b = snap.data;
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: b == null
                ? KeyedSubtree(key: const ValueKey('f'), child: fallback)
                : Image.memory(
                    b,
                    key: ValueKey(id),
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    cacheWidth: (size * dpr).round(),
                    errorBuilder: (_, __, ___) => fallback,
                  ),
          );
        },
      );
    }

    img = SizedBox(width: size, height: size, child: img);
    if (circle) return ClipOval(child: img);
    if (radius <= 0) return img;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

/// Circular art that spins while [spinning] is true (mini player).
class SpinningArt extends StatefulWidget {
  final Song? song;
  final double size;
  final bool spinning;
  const SpinningArt({super.key, this.song, required this.size, required this.spinning});

  @override
  State<SpinningArt> createState() => _SpinningArtState();
}

class _SpinningArtState extends State<SpinningArt> with SingleTickerProviderStateMixin {
  static const _period = Duration(seconds: 12);
  late final AnimationController _c = AnimationController.unbounded(vsync: this);

  @override
  void initState() {
    super.initState();
    if (widget.spinning) spinStart(_c, _period);
  }

  @override
  void didUpdateWidget(SpinningArt old) {
    super.didUpdateWidget(old);
    if (widget.spinning != old.spinning) {
      widget.spinning ? spinStart(_c, _period) : spinCoast(_c, _period);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
        turns: _c,
        child: RepaintBoundary(
          child: ArtImage(song: widget.song, size: widget.size, circle: true),
        ),
      );
}

/// Starts (or resumes) an endless spin on an unbounded controller.
void spinStart(AnimationController c, Duration period) {
  c.stop();
  c.value = c.value % 1;
  c.repeat(min: 0, max: 1, period: period);
}

/// Instead of an abrupt stop, glide to rest in 400ms (easeOutCubic), starting at
/// the current spin speed so there's no visible jerk.
void spinCoast(AnimationController c, Duration period) {
  c.stop();
  const ms = 400;
  final speed = 1 / (period.inMilliseconds / 1000); // turns per second
  final delta = speed * (ms / 1000) / 3; // easeOutCubic starts at 3x the average speed
  c.animateTo(c.value + delta,
      duration: const Duration(milliseconds: ms), curve: Curves.easeOutCubic);
}

/// Big Now-Playing artwork with selectable, animated shape.
class ShapedArt extends StatefulWidget {
  final Song song;
  final double size;
  final ArtShape shape;
  final bool spinning;
  final Color glow;

  const ShapedArt({
    super.key,
    required this.song,
    required this.size,
    required this.shape,
    required this.spinning,
    required this.glow,
  });

  @override
  State<ShapedArt> createState() => _ShapedArtState();
}

class _ShapedArtState extends State<ShapedArt> with SingleTickerProviderStateMixin {
  static const _period = Duration(seconds: 18);
  late final AnimationController _spin = AnimationController.unbounded(vsync: this);
  bool _rotating = false;

  bool get _round => widget.shape == ArtShape.circle || widget.shape == ArtShape.vinyl;

  void _sync() {
    final rotate = widget.spinning && _round;
    if (rotate && !_rotating) {
      _rotating = true;
      spinStart(_spin, _period);
    } else if (!rotate && _rotating) {
      _rotating = false;
      if (_round) {
        spinCoast(_spin, _period);
      } else {
        _settleUpright();
      }
    } else if (!rotate && !_round && !_spin.isAnimating && _spin.value % 1 != 0) {
      _settleUpright();
    }
  }

  /// Non-round shapes must end upright: glide to the nearest whole turn.
  void _settleUpright() {
    _spin.stop();
    final base = _spin.value.floorToDouble();
    final target = (_spin.value - base) > 0.5 ? base + 1 : base;
    _spin.animateTo(target,
        duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ShapedArt old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final frac = switch (widget.shape) {
      ArtShape.circle || ArtShape.vinyl => 0.5,
      ArtShape.rounded => 0.13,
      ArtShape.squircle => 0.32,
      ArtShape.square => 0.025,
    };
    final continuous = widget.shape == ArtShape.squircle;

    final art = widget.shape == ArtShape.vinyl
        ? _Vinyl(song: widget.song, size: size)
        : ArtImage(song: widget.song, size: size, radius: 0);

    return TweenAnimationBuilder<double>(
      tween: Tween(end: frac),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (_, f, child) {
        final ShapeBorder border = continuous
            ? ContinuousRectangleBorder(borderRadius: BorderRadius.circular(size * f * 2.2))
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(size * f));
        return Container(
          width: size,
          height: size,
          decoration: ShapeDecoration(
            shape: border,
            shadows: [
              BoxShadow(
                  color: widget.glow.withValues(alpha: 0.45), blurRadius: 50, spreadRadius: 2),
            ],
          ),
          child: ClipPath(clipper: ShapeBorderClipper(shape: border), child: child),
        );
      },
      child: RotationTransition(turns: _spin, child: RepaintBoundary(child: art)),
    );
  }
}

class _Vinyl extends StatelessWidget {
  final Song song;
  final double size;
  const _Vinyl({required this.song, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0xFF262626), Color(0xFF060606)]),
              ),
              child: CustomPaint(painter: _GroovesPainter()),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.08),
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.08),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          ArtImage(song: song, size: size * 0.42, circle: true),
          Container(
            width: size * 0.05,
            height: size * 0.05,
            decoration: BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroovesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = min(size.width, size.height) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.white.withValues(alpha: 0.06);
    for (var r = maxR * 0.25; r < maxR * 0.97; r += 3.2) {
      canvas.drawCircle(c, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
