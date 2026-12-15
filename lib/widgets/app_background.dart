import 'package:flutter/material.dart';

import '../theme/settings_controller.dart';

/// Page background:
///  normal    -> flat color
///  glow      -> colorful blurred blobs
///  wallpaper -> transparent (phone wallpaper blurred natively) + dim layer
class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;
    final size = MediaQuery.sizeOf(context);

    Widget blob(Color c, double d, double a) => Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [c.withValues(alpha: a), c.withValues(alpha: 0)]),
          ),
        );

    final Color base = switch (s.bg) {
      BgStyle.wallpaper => p.bg.withValues(alpha: s.dim),
      _ => p.bg,
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      color: base,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (s.bg == BgStyle.glow)
            RepaintBoundary(
              child: Stack(children: [
            Positioned(
              top: -size.width * 0.35,
              left: -size.width * 0.3,
              child: blob(p.glows[0], size.width * 1.1, 0.75),
            ),
            Positioned(
              top: size.height * 0.3,
              right: -size.width * 0.4,
              child: blob(p.glows[1], size.width * 1.1, 0.6),
            ),
            Positioned(
              bottom: -size.width * 0.3,
              left: -size.width * 0.2,
              child: blob(p.glows[2], size.width, 0.55),
            ),
              ]),
            ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
