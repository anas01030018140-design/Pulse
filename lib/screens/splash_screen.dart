import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/settings_controller.dart';
import '../widgets/app_background.dart';
import 'shell.dart';
import 'welcome_screen.dart';

/// Animated logo intro, then fades into the app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) =>
            settings.onboarded ? const Shell() : const WelcomeScreen(),
        transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
      ));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    final logoScale = CurvedAnimation(parent: _c, curve: const Interval(0, 0.6, curve: Curves.elasticOut));
    final logoFade = CurvedAnimation(parent: _c, curve: const Interval(0, 0.25));
    final textAnim = CurvedAnimation(parent: _c, curve: const Interval(0.35, 0.75, curve: Curves.easeOutCubic));
    final glow = CurvedAnimation(parent: _c, curve: const Interval(0.2, 1, curve: Curves.easeOut));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: logoFade.value,
                  child: Transform.scale(
                    scale: 0.5 + 0.5 * logoScale.value,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: p.accent.withValues(alpha: 0.5 * glow.value),
                            blurRadius: 60 * glow.value,
                            spreadRadius: 6 * glow.value,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: Image.asset('assets/logo.png', width: 128, height: 128),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Opacity(
                  opacity: textAnim.value,
                  child: Transform.translate(
                    offset: Offset(0, 16 * (1 - textAnim.value)),
                    child: Text('Pulse',
                        style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6 * textAnim.value + 1)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
