import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../app_state.dart';
import '../models/song.dart';
import '../screens/now_playing_screen.dart';
import '../theme/settings_controller.dart';
import 'art_image.dart';
import 'mini_player.dart';

class _Flight {
  final Rect miniArt, fullArt, miniText, fullText;
  const _Flight(this.miniArt, this.fullArt, this.miniText, this.fullText);
}

/// Hosts the page [body], the mini player (+ optional [navBar]) and the full
/// player. One spring-driven controller (0 = mini, 1 = full) runs everything:
/// the full player follows the finger frame by frame, the art and title fly
/// between their mini and full positions, and the nav bar fades away.
class ExpandablePlayer extends StatefulWidget {
  final Widget body;
  final Widget? navBar;
  const ExpandablePlayer({super.key, required this.body, this.navBar});

  /// True while a full player is open (Shell uses it for the back button).
  static final open = ValueNotifier<bool>(false);

  @override
  State<ExpandablePlayer> createState() => _ExpandablePlayerState();
}

class _ExpandablePlayerState extends State<ExpandablePlayer>
    with SingleTickerProviderStateMixin {
  static final _spring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 380, ratio: 0.85);

  late final AnimationController _c = AnimationController(vsync: this)..addListener(_tick);
  final _hide = ValueNotifier<bool>(false);

  final _hostKey = GlobalKey();
  final _fullRootKey = GlobalKey();
  final _miniArtKey = GlobalKey();
  final _miniTextKey = GlobalKey();
  final _fullArtKey = GlobalKey();
  final _fullTextKey = GlobalKey();

  _Flight? _flight;
  bool _open = false;
  double _dragFrom = 0;

  double get _h => MediaQuery.sizeOf(context).height;

  void _tick() {
    final t = _c.value;
    final h = _flight != null && t > 0.001 && t < 0.999;
    if (_hide.value != h) _hide.value = h;
  }

  void _setOpen(bool v) {
    if (_open != v) setState(() => _open = v);
    if (ExpandablePlayer.open.value != v) ExpandablePlayer.open.value = v;
  }

  Rect? _rect(GlobalKey k, GlobalKey anc) {
    final ro = k.currentContext?.findRenderObject();
    final a = anc.currentContext?.findRenderObject();
    if (ro is! RenderBox || a is! RenderBox) return null;
    if (!ro.attached || !ro.hasSize || !a.hasSize) return null;
    try {
      return MatrixUtils.transformRect(ro.getTransformTo(a), Offset.zero & ro.size);
    } catch (_) {
      return null;
    }
  }

  /// Measures the shared elements (mini: in host space, full: in the
  /// untranslated full-player space, which equals host space when open).
  void _capture() {
    _flight = null;
    if (!settings.animations) return;
    final ma = _rect(_miniArtKey, _hostKey);
    final fa = _rect(_fullArtKey, _fullRootKey);
    final mt = _rect(_miniTextKey, _hostKey);
    final ft = _rect(_fullTextKey, _fullRootKey);
    if (ma == null || fa == null || mt == null || ft == null || fa.width <= 0) return;
    _flight = _Flight(ma, fa, mt, ft);
  }

  void _animateTo(double target, [double velocity = 0]) {
    _setOpen(target == 1);
    if (!settings.animations) {
      _c.value = target;
      return;
    }
    _c.animateWith(SpringSimulation(_spring, _c.value, target, velocity)).then((_) {
      if (mounted) _c.value = target;
    });
  }

  void _expand() {
    if (audio.current == null) return;
    _capture();
    _animateTo(1);
  }

  void _collapse() {
    _capture();
    _animateTo(0);
  }

  void _dragStart() {
    _c.stop();
    _dragFrom = _c.value;
    _capture();
  }

  void _dragUpdate(double dy) {
    if (audio.current == null) return;
    _c.value = (_c.value - dy / _h).clamp(0.0, 1.0);
  }

  void _dragEnd(double vPx) {
    if (audio.current == null && _c.value == 0) return;
    final double target;
    if (vPx.abs() > 700) {
      target = vPx < 0 ? 1 : 0;
    } else if (_dragFrom >= 0.5) {
      target = _c.value < 0.84 ? 0 : 1;
    } else {
      target = _c.value > 0.16 ? 1 : 0;
    }
    _animateTo(target, -vPx / _h);
  }

  @override
  void dispose() {
    if (_open) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ExpandablePlayer.open.value = false);
    }
    _c.dispose();
    _hide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final h = _h;
    final wall = s.bg == BgStyle.wallpaper;

    final full = KeyedSubtree(
      key: _fullRootKey,
      child: NowPlayingScreen(
        onClose: _collapse,
        onDragStart: _dragStart,
        onDragUpdate: _dragUpdate,
        onDragEnd: _dragEnd,
        artKey: _fullArtKey,
        textKey: _fullTextKey,
        hideShared: _hide,
      ),
    );

    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _open) _collapse();
      },
      child: Stack(
        key: _hostKey,
        children: [
          // Pages underneath (hidden once fully covered to save painting).
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              child: widget.body,
              builder: (_, child) {
                final t = _c.value;
                final covered = t >= 0.999;
                return Offstage(
                  offstage: covered,
                  child: TickerMode(
                    enabled: !covered,
                    child: Opacity(
                      opacity: wall ? (1 - t).clamp(0.0, 1.0) : 1,
                      child: child,
                    ),
                  ),
                );
              },
            ),
          ),
          // Mini player + nav bar (same layout as before).
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _c,
                  child: MiniPlayer(
                    onTap: _expand,
                    onDragStart: _dragStart,
                    onDragUpdate: _dragUpdate,
                    onDragEnd: _dragEnd,
                    artKey: _miniArtKey,
                    textKey: _miniTextKey,
                    hideShared: _hide,
                  ),
                  builder: (_, child) {
                    final t = _c.value;
                    return IgnorePointer(
                      ignoring: t > 0.02,
                      child: Opacity(opacity: (1 - t * 3).clamp(0.0, 1.0), child: child),
                    );
                  },
                ),
                if (widget.navBar != null) ...[
                  const SizedBox(height: 10),
                  AnimatedBuilder(
                    animation: _c,
                    child: widget.navBar,
                    builder: (_, child) {
                      final t = _c.value.clamp(0.0, 1.0);
                      return IgnorePointer(
                        ignoring: t > 0.02,
                        child: Opacity(
                          opacity: (1 - t * 1.8).clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, 40 * Curves.easeOut.transform(t)),
                            child: child,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          // Full player, following the controller.
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              child: full,
              builder: (_, child) {
                final t = _c.value;
                final hidden = t <= 0.0005;
                final moving = t < 0.999;
                return Offstage(
                  offstage: hidden,
                  child: TickerMode(
                    enabled: !hidden,
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * h),
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(moving ? 32 : 0)),
                        clipBehavior: moving ? Clip.antiAlias : Clip.none,
                        child: child,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Flying shared elements.
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) {
                  final f = _flight;
                  final t = _c.value;
                  final song = audio.current;
                  if (f == null || song == null || t <= 0.001 || t >= 0.999) {
                    return const SizedBox.shrink();
                  }
                  return _flyer(f, t, song, s);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _flyer(_Flight f, double t, Song song, SettingsController s) {
    final p = s.palette;
    final art = Rect.lerp(f.miniArt, f.fullArt, t)!;
    final txt = Rect.lerp(f.miniText, f.fullText, t)!;
    final d = f.fullArt.width;
    final shapeT = Curves.easeOut.transform(t);

    return Stack(
      children: [
        Positioned.fromRect(
          rect: art,
          child: FittedBox(
            child: SizedBox.square(
              dimension: d,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: shapeT,
                    child: ShapedArt(
                        song: song, size: d, shape: s.shape, spinning: false, glow: p.accent),
                  ),
                  Opacity(
                    opacity: 1 - shapeT,
                    child: ArtImage(song: song, size: d, circle: true),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: txt,
          child: OverflowBox(
            alignment: Alignment.center,
            minWidth: 0,
            maxWidth: txt.width,
            minHeight: 0,
            maxHeight: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: p.textPrimary,
                        fontSize: lerpDouble(15, 23, t),
                        fontWeight: t < 0.5 ? FontWeight.w600 : FontWeight.w700)),
                SizedBox(height: lerpDouble(3, 4, t)),
                Text(song.artistLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textSecondary, fontSize: lerpDouble(12.5, 14, t))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
