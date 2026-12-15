import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/library_service.dart';
import '../theme/settings_controller.dart';
import '../widgets/app_background.dart';
import '../widgets/glass.dart';
import '../widgets/expandable_player.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'settings_screen.dart';

/// Bottom padding pages must leave for the mini player + nav bar.
const kBottomSpace = 200.0;

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  static const _icons = [
    Icons.home_rounded,
    Icons.library_music_rounded,
    Icons.favorite_rounded,
    Icons.settings_rounded,
  ];

  void _go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;

    final pages = [
      HomeScreen(onSeeAll: () => _go(1)),
      const LibraryScreen(),
      const FavoritesScreen(),
      const SettingsScreen(),
    ];

    return ValueListenableBuilder<bool>(
      valueListenable: ExpandablePlayer.open,
      builder: (context, open, _) => PopScope(
        canPop: _tab == 0 && !open,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !open) _go(0);
        },
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: ExpandablePlayer(
            body: AppBackground(
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: s.animations ? 350 : 0),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.97, end: 1.0).animate(a),
                    child: c,
                  ),
                ),
                child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
              ),
            ),
            navBar: _navBar(p),
          ),
        ),
      ),
    );
  }

  static const _navDur = Duration(milliseconds: 420);

  /// Nav bar: one accent pill slides between the items (easeOutQuint).
  Widget _navBar(dynamic p) {
    final Color accent = p.accent;
    return GlassBox(
      blurBehind: true,
      radius: BorderRadius.circular(40),
      color: p.surfaceHigh,
      padding: const EdgeInsets.all(7),
      child: LayoutBuilder(builder: (_, c) {
        const sel = 64.0, idle = 52.0;
        final w = c.maxWidth;
        final n = _icons.length;
        // Same geometry as Row(spaceAround) with one 64px item and the rest 52px.
        final gap = max(0.0, w - sel - idle * (n - 1)) / n;
        final left = gap / 2 + _tab * (idle + gap);
        return SizedBox(
          width: w,
          height: 52,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: _navDur,
                curve: Curves.easeOutQuint,
                left: left,
                top: 0,
                width: sel,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    color: accent,
                    boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.4), blurRadius: 14)],
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < n; i++)
                    BouncyTap(
                      onTap: () => _go(i),
                      child: AnimatedContainer(
                        duration: _navDur,
                        curve: Curves.easeOutQuint,
                        width: i == _tab ? sel : idle,
                        height: 52,
                        alignment: Alignment.center,
                        child: AnimatedScale(
                          scale: i == _tab ? 1.1 : 1,
                          duration: const Duration(milliseconds: 250),
                          child: TweenAnimationBuilder<Color?>(
                            tween: ColorTween(end: i == _tab ? p.onAccent : p.textSecondary),
                            duration: const Duration(milliseconds: 250),
                            builder: (_, col, __) => Icon(_icons[i], color: col),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// Wrapper for pushed pages: background + floating mini player.
class PageFrame extends StatelessWidget {
  final Widget child;
  const PageFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ExpandablePlayer(body: AppBackground(child: child)),
    );
  }
}

/// Shared state widget for library permission / loading / empty states.
class LibraryStateView extends StatelessWidget {
  const LibraryStateView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    final st = musicLib.state;
    if (st == LibState.loading || st == LibState.idle) {
      return Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Center(child: CircularProgressIndicator(color: p.accent)),
      );
    }
    final denied = st == LibState.denied;
    return Padding(
      padding: const EdgeInsets.only(top: 30),
      child: GlassBox(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(denied ? Icons.lock_outline_rounded : Icons.music_off_rounded,
                color: p.accent, size: 44),
            const SizedBox(height: 12),
            Text(denied ? 'Allow access to your music' : 'No music found on this device',
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              denied
                  ? 'Pulse needs permission to read audio files on your phone.'
                  : 'Add songs to your phone (Music / Download folders) then rescan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: p.accent, foregroundColor: p.onAccent),
              onPressed: () => denied && musicLib.permanentlyDenied
                  ? musicLib.openSettings()
                  : musicLib.load(),
              icon: Icon(denied ? Icons.key_rounded : Icons.refresh_rounded),
              label: Text(denied
                  ? (musicLib.permanentlyDenied ? 'Open settings' : 'Allow')
                  : 'Rescan'),
            ),
          ],
        ),
      ),
    );
  }
}
