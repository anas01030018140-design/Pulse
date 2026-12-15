import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tactile press: shrinks to [scale] while the finger is down (100ms easeOutCubic)
/// and fires a light haptic on release. Moving the finger (scrolling) cancels it.
class BouncyTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool haptic;

  /// Animate even without callbacks (the child handles the tap itself, e.g. InkWell).
  final bool pressOnly;
  final HitTestBehavior behavior;

  const BouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.94,
    this.haptic = true,
    this.pressOnly = false,
    this.behavior = HitTestBehavior.opaque,
  });

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _down = false;
  Offset _start = Offset.zero;

  bool get _enabled => widget.pressOnly || widget.onTap != null || widget.onLongPress != null;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOutCubic,
      child: widget.child,
    );
    if (widget.onTap != null || widget.onLongPress != null) {
      child = GestureDetector(
        behavior: widget.behavior,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: child,
      );
    }
    if (!_enabled) return child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        _start = e.position;
        _set(true);
      },
      onPointerMove: (e) {
        if (_down && (e.position - _start).distance > kTouchSlop) _set(false);
      },
      onPointerUp: (_) {
        if (_down && widget.haptic) HapticFeedback.lightImpact();
        _set(false);
      },
      onPointerCancel: (_) => _set(false),
      child: child,
    );
  }
}

/// Morphing play ⇄ pause icon (250ms).
class PlayPauseIcon extends StatefulWidget {
  final bool playing;
  final Color? color;
  final double size;
  const PlayPauseIcon({super.key, required this.playing, this.color, this.size = 24});

  @override
  State<PlayPauseIcon> createState() => _PlayPauseIconState();
}

class _PlayPauseIconState extends State<PlayPauseIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    value: widget.playing ? 1 : 0,
  );
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeInOutCubic);

  @override
  void didUpdateWidget(PlayPauseIcon old) {
    super.didUpdateWidget(old);
    if (widget.playing != old.playing) widget.playing ? _c.forward() : _c.reverse();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedIcon(
        icon: AnimatedIcons.play_pause,
        progress: _a,
        color: widget.color,
        size: widget.size,
      );
}
