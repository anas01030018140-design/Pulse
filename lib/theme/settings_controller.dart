import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/native_bridge.dart';
import 'app_themes.dart';

enum BgStyle { normal, glow, wallpaper }

enum ArtShape { circle, vinyl, rounded, squircle, square }

enum VizStyle { radial, pulse, bars, mirror, wave, spectrum, minimal, off }

enum ControlStyle { classic, seek }

T _enum<T extends Enum>(List<T> values, String? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

class SettingsController extends ChangeNotifier {
  SharedPreferences? _prefs;

  AppPalette palette = AppPalettes.crimson;
  BgStyle bg = BgStyle.normal;
  bool glassCards = false;
  double cardBlur = 20;
  double wallBlur = 60;
  double dim = 0.45;
  ArtShape shape = ArtShape.circle;
  VizStyle viz = VizStyle.radial;
  bool rotateArt = true;
  bool animations = true;
  bool blurSupported = false;
  ControlStyle controls = ControlStyle.classic;
  String userName = '';
  bool onboarded = false;
  bool lyrics = true;
  bool dynamicColors = false;

  /// Re-reads everything from storage (after a backup restore).
  Future<void> reload() async {
    await load();
    applyNative();
    notifyListeners();
  }

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    palette = AppPalettes.byId(p.getString('palette'));
    bg = _enum(BgStyle.values, p.getString('bg'), BgStyle.normal);
    glassCards = p.getBool('glassCards') ?? false;
    cardBlur = p.getDouble('cardBlur') ?? 20;
    wallBlur = p.getDouble('wallBlur') ?? 60;
    dim = p.getDouble('dim') ?? 0.45;
    shape = _enum(ArtShape.values, p.getString('shape'), ArtShape.circle);
    viz = _enum(VizStyle.values, p.getString('viz'), VizStyle.radial);
    rotateArt = p.getBool('rotateArt') ?? true;
    animations = p.getBool('animations') ?? true;
    controls = _enum(ControlStyle.values, p.getString('controls'), ControlStyle.classic);
    lyrics = p.getBool('lyrics') ?? true;
    dynamicColors = p.getBool('dynamicColors') ?? false;
    userName = p.getString('userName') ?? '';
    onboarded = p.getBool('onboarded') ?? false;
    blurSupported = await NativeBridge.blurSupported();
  }

  void _save(String k, Object v) {
    final p = _prefs;
    if (p == null) return;
    switch (v) {
      case bool b:
        p.setBool(k, b);
      case double d:
        p.setDouble(k, d);
      case String s:
        p.setString(k, s);
    }
  }

  void applyNative() => NativeBridge.setWallpaperBlur(bg == BgStyle.wallpaper, wallBlur.round());

  String get displayName => userName.trim().isEmpty ? 'Dear' : userName.trim();

  void setUserName(String v) {
    userName = v.trim();
    onboarded = true;
    _save('userName', userName);
    _save('onboarded', true);
    notifyListeners();
  }

  void setPalette(AppPalette v) {
    palette = v;
    _save('palette', v.id);
    // "Plain" themes: flat modern dark, no blur / glow / glass.
    if (v.plain) {
      if (bg != BgStyle.normal) {
        bg = BgStyle.normal;
        _save('bg', bg.name);
        applyNative();
      }
      glassCards = false;
      _save('glassCards', false);
    }
    notifyListeners();
  }

  void setBg(BgStyle v) {
    bg = v;
    _save('bg', v.name);
    applyNative();
    notifyListeners();
  }

  void setGlassCards(bool v) {
    glassCards = v;
    _save('glassCards', v);
    notifyListeners();
  }

  void setCardBlur(double v) {
    cardBlur = v;
    _save('cardBlur', v);
    notifyListeners();
  }

  void setWallBlur(double v) {
    wallBlur = v;
    _save('wallBlur', v);
    applyNative();
    notifyListeners();
  }

  void setDim(double v) {
    dim = v;
    _save('dim', v);
    notifyListeners();
  }

  void setShape(ArtShape v) {
    shape = v;
    _save('shape', v.name);
    notifyListeners();
  }

  void setViz(VizStyle v) {
    viz = v;
    _save('viz', v.name);
    notifyListeners();
  }

  void setRotate(bool v) {
    rotateArt = v;
    _save('rotateArt', v);
    notifyListeners();
  }

  void setControls(ControlStyle v) {
    controls = v;
    _save('controls', v.name);
    notifyListeners();
  }

  void setLyrics(bool v) {
    lyrics = v;
    _save('lyrics', v);
    notifyListeners();
  }

  void setDynamicColors(bool v) {
    dynamicColors = v;
    _save('dynamicColors', v);
    notifyListeners();
  }

  void setAnimations(bool v) {
    animations = v;
    _save('animations', v);
    notifyListeners();
  }
}

class Settings extends InheritedNotifier<SettingsController> {
  const Settings({super.key, required SettingsController controller, required super.child})
      : super(notifier: controller);

  static SettingsController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Settings>()!.notifier!;
}
