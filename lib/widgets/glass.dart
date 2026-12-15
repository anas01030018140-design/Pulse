import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/settings_controller.dart';
import 'bouncy_tap.dart';

export 'bouncy_tap.dart';

/// Solid surface normally, frosted glass when "Glass surfaces" is on.
class GlassBox extends StatelessWidget {
  final Widget child;
  final BorderRadius radius;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Real backdrop blur (expensive) — only for floating bars over scrolling content.
  final bool blurBehind;

  const GlassBox({
    super.key,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.color,
    this.onTap,
    this.onLongPress,
    this.blurBehind = false,
  });

  @override
  Widget build(BuildContext context) {
    final box = _box(context);
    if (onTap == null && onLongPress == null) return box;
    return BouncyTap(pressOnly: true, child: box);
  }

  Widget _box(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;

    final content = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      ),
    );

    if (!s.glassCards) {
      final base = color ?? p.surface;
      final wall = s.bg == BgStyle.wallpaper;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: wall ? base.withValues(alpha: 0.82) : base,
          borderRadius: radius,
        ),
        child: content,
      );
    }

    final frosted = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: blurBehind ? 0.15 : 0.11),
            Colors.white.withValues(alpha: blurBehind ? 0.05 : 0.04),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: content,
    );

    // Wallpaper mode: the system already blurs behind the window, Flutter blur adds nothing.
    if (!blurBehind || s.bg == BgStyle.wallpaper) return frosted;

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: s.cardBlur, sigmaY: s.cardBlur),
        child: frosted,
      ),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color? iconColor;

  /// Custom content instead of [icon] (e.g. a morphing play/pause icon).
  final Widget? child;

  const CircleIconButton(
      {super.key, required this.icon, this.onTap, this.size = 46, this.iconColor, this.child});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return SizedBox(
      width: size,
      height: size,
      child: GlassBox(
        radius: BorderRadius.circular(size),
        color: p.surfaceHigh,
        onTap: onTap,
        child: Center(
          child: child ?? AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(icon,
                key: ValueKey(icon),
                size: size * 0.46,
                color: iconColor ?? p.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// Tappable scale-down effect (now the tactile [BouncyTap]).
class Pressable extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Pressable({super.key, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) => BouncyTap(onTap: onTap, child: child);
}
