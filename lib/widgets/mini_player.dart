import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../screens/lyrics_screen.dart';
import '../theme/settings_controller.dart';
import 'art_image.dart';
import 'glass.dart';

/// Floating mini player: spinning art with progress ring, title, play, next.
/// Tap / drag up -> expands into Now Playing (driven by [ExpandablePlayer]).
/// Swipe left/right -> next/previous.
class MiniPlayer extends StatelessWidget {
  final VoidCallback? onTap;
  final VoidCallback? onDragStart;
  final ValueChanged<double>? onDragUpdate;
  final ValueChanged<double>? onDragEnd;

  /// Shared-element anchors for the expand animation.
  final Key? artKey;
  final Key? textKey;

  /// True while the flying art/title overlay is drawn instead of ours.
  final ValueListenable<bool>? hideShared;

  const MiniPlayer({
    super.key,
    this.onTap,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.artKey,
    this.textKey,
    this.hideShared,
  });

  Widget _shared(Widget child) {
    final h = hideShared;
    if (h == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: h,
      child: child,
      builder: (_, hide, c) => Opacity(opacity: hide ? 0 : 1, child: c),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final song = audio.current;
        final visible = song != null;
        return AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 1.6),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: !visible
                ? const SizedBox(height: 72)
                : GestureDetector(
                    onTap: onTap,
                    onLongPress: () => Navigator.of(context).push(LyricsScreen.route()),
                    onVerticalDragStart: (_) => onDragStart?.call(),
                    onVerticalDragUpdate: (d) => onDragUpdate?.call(d.delta.dy),
                    onVerticalDragEnd: (d) => onDragEnd?.call(d.primaryVelocity ?? 0),
                    onHorizontalDragEnd: (d) {
                      final v = d.primaryVelocity ?? 0;
                      if (v < -300) audio.next();
                      if (v > 300) audio.previous();
                    },
                    child: BouncyTap(
                     pressOnly: true,
                     haptic: false,
                     scale: 0.97,
                     child: GlassBox(
                      blurBehind: true,
                      radius: BorderRadius.circular(40),
                      color: Color.alphaBlend(p.accent.withValues(alpha: 0.18), p.surfaceHigh),
                      padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 58,
                            height: 58,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                RepaintBoundary(
                                 child: StreamBuilder<Duration>(
                                  stream: audio.player.positionStream,
                                  builder: (_, snap) {
                                    final pos = snap.data ?? Duration.zero;
                                    final dur = audio.duration.inMilliseconds;
                                    final v = dur == 0 ? 0.0 : pos.inMilliseconds / dur;
                                    return SizedBox.expand(
                                      child: CircularProgressIndicator(
                                        value: v.clamp(0.0, 1.0),
                                        strokeWidth: 3,
                                        strokeCap: StrokeCap.round,
                                        color: p.accent,
                                        backgroundColor: p.accent.withValues(alpha: 0.18),
                                      ),
                                    );
                                  },
                                 ),
                                ),
                                _shared(RepaintBoundary(
                                  key: artKey,
                                  child: SpinningArt(
                                      song: song,
                                      size: 46,
                                      spinning: audio.playing && settings.animations),
                                )),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _shared(KeyedSubtree(
                             key: textKey,
                             child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              transitionBuilder: (c, a) => FadeTransition(
                                opacity: a,
                                child: SlideTransition(
                                  position: Tween(begin: const Offset(0.15, 0), end: Offset.zero)
                                      .animate(a),
                                  child: c,
                                ),
                              ),
                              child: Column(
                                key: ValueKey(song.id),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(song.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: p.textPrimary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 3),
                                  Text(song.artistLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                                ],
                              ),
                             ),
                            )),
                          ),
                          Pressable(
                            onTap: audio.toggle,
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: p.accent,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: p.accent.withValues(alpha: 0.4), blurRadius: 16),
                                ],
                              ),
                              child: Center(
                                child: PlayPauseIcon(
                                  playing: audio.playing,
                                  color: p.onAccent,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                          BouncyTap(
                            pressOnly: true,
                            child: IconButton(
                              onPressed: audio.next,
                              icon: Icon(Icons.skip_next_rounded, color: p.textPrimary, size: 28),
                            ),
                          ),
                        ],
                      ),
                     ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
