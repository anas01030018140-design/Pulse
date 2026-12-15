import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'services/native_bridge.dart';
import 'screens/splash_screen.dart';
import 'theme/app_themes.dart';
import 'theme/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await audio.init(); // MediaSession + playback notification

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
  ));

  await settings.load();
  settings.applyNative();
  runApp(const PulseApp());

  // "Open with Pulse" from file managers / downloads.
  NativeBridge.listen(
    onOpenUri: (uri, title) => audio.playExternal(uri, title),
    onWidgetAction: audio.handleWidgetAction,
  );
  // Keep widgets in the theme's accent color.
  audio.widgetAccent = settings.palette.accent.toARGB32();
  settings.addListener(() => audio.refreshWidget(accent: settings.palette.accent.toARGB32()));
  final opened = await NativeBridge.initialIntent();
  if (opened != null && opened['uri'] != null) {
    audio.playExternal(opened['uri']!, opened['title'] ?? 'Audio');
  }
  await musicLib.init();
  await stats.load();
  await playlists.load();
  await audio.restoreSession(); // last played song in the mini player

  final widgetAction = await NativeBridge.initialWidgetAction();
  if (widgetAction != null) await audio.handleWidgetAction(widgetAction);
}

class PulseApp extends StatelessWidget {
  const PulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Settings(
      controller: settings,
      child: ListenableBuilder(
        listenable: settings,
        builder: (_, __) => MaterialApp(
          title: 'Pulse',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(settings.palette, transparent: settings.bg == BgStyle.wallpaper),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
