import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/settings_controller.dart';
import '../widgets/app_background.dart';
import '../widgets/appear.dart';
import '../widgets/glass.dart';
import 'shell.dart';

/// First launch: ask for the user's name.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _ctrl = TextEditingController();

  void _finish(String name) {
    FocusScope.of(context).unfocus();
    settings.setUserName(name);
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => const Shell(),
      transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
    ));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Appear(
                    index: 0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Image.asset('assets/logo.png', width: 96, height: 96),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Appear(
                    index: 1,
                    child: Text('Welcome to Pulse',
                        style: TextStyle(
                            color: p.textPrimary, fontSize: 26, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 8),
                  Appear(
                    index: 2,
                    child: Text('What should we call you?',
                        style: TextStyle(color: p.textSecondary, fontSize: 15)),
                  ),
                  const SizedBox(height: 28),
                  Appear(
                    index: 3,
                    child: GlassBox(
                      radius: BorderRadius.circular(20),
                      color: p.surfaceHigh,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                      child: TextField(
                        controller: _ctrl,
                        autofocus: true,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        maxLength: 24,
                        onSubmitted: _finish,
                        style: TextStyle(color: p.textPrimary, fontSize: 17),
                        cursorColor: p.accent,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          counterText: '',
                          hintText: 'Your name',
                          hintStyle: TextStyle(color: p.textSecondary),
                          icon: Icon(Icons.person_outline_rounded, color: p.accent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Appear(
                    index: 4,
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: () => _finish(_ctrl.text),
                        child: const Text('Continue',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _finish(''),
                    child: Text('Skip', style: TextStyle(color: p.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
