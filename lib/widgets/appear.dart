import 'package:flutter/material.dart';

import '../theme/settings_controller.dart';

/// Staggered fade + slide-up entrance.
class Appear extends StatelessWidget {
  final int index;
  final Widget child;
  const Appear({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (index > 14 || !Settings.of(context).animations) return child;
    final delay = (index.clamp(0, 12)) * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delay),
      curve: Interval(delay / (380 + delay), 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}
