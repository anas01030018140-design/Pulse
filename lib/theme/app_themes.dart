import 'package:flutter/material.dart';

/// A single color palette. Add a new one to [AppPalettes.all] and it shows
/// up automatically in Settings.
class AppPalette {
  final String id;
  final String name;
  final Color accent;
  final Color onAccent;
  final Color bg;
  final Color surface;
  final Color surfaceHigh;
  final Color textPrimary;
  final Color textSecondary;

  /// Gradient for the big "Discover weekly" card.
  final List<Color> cardGradient;
  final Color cardText;

  /// Soft glow blobs used behind everything (stronger in glass mode).
  final List<Color> glows;

  /// Plain theme: forces flat background, no blur/glass.
  final bool plain;

  const AppPalette({
    required this.id,
    required this.name,
    required this.accent,
    required this.onAccent,
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.textPrimary,
    required this.textSecondary,
    required this.cardGradient,
    required this.cardText,
    required this.glows,
    this.plain = false,
  });

  /// Same palette with another accent (dynamic artwork colors).
  AppPalette withAccent(Color c) => AppPalette(
        id: id,
        name: name,
        accent: c,
        onAccent: ThemeData.estimateBrightnessForColor(c) == Brightness.dark
            ? Colors.white
            : const Color(0xFF111111),
        bg: bg,
        surface: surface,
        surfaceHigh: surfaceHigh,
        textPrimary: textPrimary,
        textSecondary: textSecondary,
        cardGradient: cardGradient,
        cardText: cardText,
        glows: glows,
        plain: plain,
      );
}

class AppPalettes {
  static const crimson = AppPalette(
    id: 'crimson',
    name: 'Crimson',
    accent: Color(0xFFFF3B47),
    onAccent: Colors.white,
    bg: Color(0xFF0A0A0D),
    surface: Color(0xFF16161B),
    surfaceHigh: Color(0xFF23232A),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFF9A9AA5),
    cardGradient: [Color(0xFFFF5964), Color(0xFFB3122A)],
    cardText: Colors.white,
    glows: [Color(0xFFE5202E), Color(0xFF6A0DAD), Color(0xFFFF7A3D)],
  );

  static const lime = AppPalette(
    id: 'lime',
    name: 'Lime Night',
    accent: Color(0xFFD4F25A),
    onAccent: Color(0xFF111111),
    bg: Color(0xFF0B0A10),
    surface: Color(0xFF17161D),
    surfaceHigh: Color(0xFF24232B),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFF9C9AA8),
    cardGradient: [Color(0xFFDDB0F7), Color(0xFFB27BE6)],
    cardText: Color(0xFF1A1020),
    glows: [Color(0xFF9B2FD1), Color(0xFFFF4FA0), Color(0xFF5B2BE0)],
  );

  static const violet = AppPalette(
    id: 'violet',
    name: 'Violet',
    accent: Color(0xFFA66CFF),
    onAccent: Colors.white,
    bg: Color(0xFF0C0A14),
    surface: Color(0xFF18152A),
    surfaceHigh: Color(0xFF241F3A),
    textPrimary: Color(0xFFF4F1FF),
    textSecondary: Color(0xFF9D96B8),
    cardGradient: [Color(0xFF9F6BFF), Color(0xFF5A2BD6)],
    cardText: Colors.white,
    glows: [Color(0xFF7B3FF2), Color(0xFFE040FB), Color(0xFF3D5AFE)],
  );

  static const ocean = AppPalette(
    id: 'ocean',
    name: 'Ocean',
    accent: Color(0xFF2EC5FF),
    onAccent: Color(0xFF04121A),
    bg: Color(0xFF070C12),
    surface: Color(0xFF111A23),
    surfaceHigh: Color(0xFF1B2733),
    textPrimary: Color(0xFFEFF7FF),
    textSecondary: Color(0xFF8FA3B5),
    cardGradient: [Color(0xFF39D0FF), Color(0xFF1565C0)],
    cardText: Colors.white,
    glows: [Color(0xFF0091EA), Color(0xFF00BFA5), Color(0xFF304FFE)],
  );

  static const amber = AppPalette(
    id: 'amber',
    name: 'Sunset',
    accent: Color(0xFFFFA62B),
    onAccent: Color(0xFF1A0F00),
    bg: Color(0xFF0D0A08),
    surface: Color(0xFF1A1510),
    surfaceHigh: Color(0xFF282018),
    textPrimary: Color(0xFFFFF6EC),
    textSecondary: Color(0xFFAD9E8E),
    cardGradient: [Color(0xFFFFB347), Color(0xFFE5532D)],
    cardText: Color(0xFF1F0E00),
    glows: [Color(0xFFFF6F00), Color(0xFFD50000), Color(0xFFFFC400)],
  );

  static const mono = AppPalette(
    id: 'mono',
    name: 'AMOLED',
    accent: Color(0xFFFFFFFF),
    onAccent: Color(0xFF000000),
    bg: Color(0xFF000000),
    surface: Color(0xFF111111),
    surfaceHigh: Color(0xFF1E1E1E),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFF8A8A8A),
    cardGradient: [Color(0xFF3A3A3A), Color(0xFF141414)],
    cardText: Colors.white,
    glows: [Color(0xFF444444), Color(0xFF222222), Color(0xFF555555)],
    plain: true,
  );

  // Plain modern dark: neutral greys, flat, no blur.
  static const plainDark = AppPalette(
    id: 'plain',
    name: 'Plain Dark',
    accent: Color(0xFFE8E8EA),
    onAccent: Color(0xFF0E0E10),
    bg: Color(0xFF0E0E10),
    surface: Color(0xFF18181B),
    surfaceHigh: Color(0xFF242428),
    textPrimary: Color(0xFFF4F4F5),
    textSecondary: Color(0xFF8E8E96),
    cardGradient: [Color(0xFF2A2A2F), Color(0xFF1A1A1E)],
    cardText: Color(0xFFF4F4F5),
    glows: [Color(0xFF333333), Color(0xFF222222), Color(0xFF2A2A2A)],
    plain: true,
  );

  // Plain dark with red accent.
  static const plainRed = AppPalette(
    id: 'plain_red',
    name: 'Plain Red',
    accent: Color(0xFFFF3B47),
    onAccent: Colors.white,
    bg: Color(0xFF0B0B0D),
    surface: Color(0xFF161618),
    surfaceHigh: Color(0xFF222225),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFF8E8E96),
    cardGradient: [Color(0xFF26262A), Color(0xFF17171A)],
    cardText: Color(0xFFF5F5F7),
    glows: [Color(0xFF331015), Color(0xFF1A1A1A), Color(0xFF220A0D)],
    plain: true,
  );

  static const rose = AppPalette(
    id: 'rose',
    name: 'Rose',
    accent: Color(0xFFFF6FA5),
    onAccent: Color(0xFF22050F),
    bg: Color(0xFF0E0A0C),
    surface: Color(0xFF1B1418),
    surfaceHigh: Color(0xFF281D23),
    textPrimary: Color(0xFFFFF0F5),
    textSecondary: Color(0xFFB0959F),
    cardGradient: [Color(0xFFFF8DB8), Color(0xFFC2185B)],
    cardText: Colors.white,
    glows: [Color(0xFFFF4081), Color(0xFF8E24AA), Color(0xFFFF8A80)],
  );

  static const emerald = AppPalette(
    id: 'emerald',
    name: 'Emerald',
    accent: Color(0xFF2EE59D),
    onAccent: Color(0xFF02150D),
    bg: Color(0xFF070D0A),
    surface: Color(0xFF111B16),
    surfaceHigh: Color(0xFF1B2821),
    textPrimary: Color(0xFFEDFFF6),
    textSecondary: Color(0xFF8DAA9B),
    cardGradient: [Color(0xFF3CF0A8), Color(0xFF00796B)],
    cardText: Color(0xFF02150D),
    glows: [Color(0xFF00C853), Color(0xFF00897B), Color(0xFF64DD17)],
  );

  static const midnight = AppPalette(
    id: 'midnight',
    name: 'Midnight',
    accent: Color(0xFF6C8CFF),
    onAccent: Colors.white,
    bg: Color(0xFF080A14),
    surface: Color(0xFF121626),
    surfaceHigh: Color(0xFF1C2236),
    textPrimary: Color(0xFFEEF1FF),
    textSecondary: Color(0xFF8E96B5),
    cardGradient: [Color(0xFF7C9BFF), Color(0xFF283593)],
    cardText: Colors.white,
    glows: [Color(0xFF3D5AFE), Color(0xFF6200EA), Color(0xFF00B0FF)],
  );

  static const coffee = AppPalette(
    id: 'coffee',
    name: 'Coffee',
    accent: Color(0xFFD4A373),
    onAccent: Color(0xFF1C1209),
    bg: Color(0xFF0E0B09),
    surface: Color(0xFF1A1511),
    surfaceHigh: Color(0xFF261F19),
    textPrimary: Color(0xFFFBF3EA),
    textSecondary: Color(0xFFA8998A),
    cardGradient: [Color(0xFFE0B88A), Color(0xFF7F5539)],
    cardText: Color(0xFF1C1209),
    glows: [Color(0xFF8D6E63), Color(0xFFBF8040), Color(0xFF5D4037)],
  );

  static const neon = AppPalette(
    id: 'neon',
    name: 'Neon',
    accent: Color(0xFF00F0FF),
    onAccent: Color(0xFF001316),
    bg: Color(0xFF07060D),
    surface: Color(0xFF13111F),
    surfaceHigh: Color(0xFF1E1B30),
    textPrimary: Color(0xFFF2F0FF),
    textSecondary: Color(0xFF9A95B8),
    cardGradient: [Color(0xFFFF2BD6), Color(0xFF5B21FF)],
    cardText: Colors.white,
    glows: [Color(0xFFFF00E5), Color(0xFF00E5FF), Color(0xFF7C4DFF)],
  );


  // ---- Plain muted themes: flat, low-contrast, eye-friendly ----
  static const mSlate = AppPalette(
    id: 'slate',
    name: 'Slate',
    accent: Color(0xFF8FA3B8),
    onAccent: Color(0xFF111316),
    bg: Color(0xFF111316),
    surface: Color(0xFF1A1D21),
    surfaceHigh: Color(0xFF24282E),
    textPrimary: Color(0xFFE4E7EB),
    textSecondary: Color(0xFF8A919B),
    cardGradient: [Color(0xFF424A55), Color(0xFF1A1D21)],
    cardText: Color(0xFFE4E7EB),
    glows: [Color(0xFF30373E), Color(0xFF24282E), Color(0xFF24292E)],
    plain: true,
  );

  static const mSage = AppPalette(
    id: 'sage',
    name: 'Sage',
    accent: Color(0xFF8FAF94),
    onAccent: Color(0xFF101311),
    bg: Color(0xFF101311),
    surface: Color(0xFF181C19),
    surfaceHigh: Color(0xFF222823),
    textPrimary: Color(0xFFE3E8E3),
    textSecondary: Color(0xFF89938A),
    cardGradient: [Color(0xFF414E43), Color(0xFF181C19)],
    cardText: Color(0xFFE3E8E3),
    glows: [Color(0xFF303A32), Color(0xFF222823), Color(0xFF232A25)],
    plain: true,
  );

  static const mDusk = AppPalette(
    id: 'dusk',
    name: 'Dusk',
    accent: Color(0xFFA694B8),
    onAccent: Color(0xFF121015),
    bg: Color(0xFF121015),
    surface: Color(0xFF1A171E),
    surfaceHigh: Color(0xFF242029),
    textPrimary: Color(0xFFE7E3EC),
    textSecondary: Color(0xFF918A99),
    cardGradient: [Color(0xFF484051), Color(0xFF1A171E)],
    cardText: Color(0xFFE7E3EC),
    glows: [Color(0xFF37313E), Color(0xFF242029), Color(0xFF28242D)],
    plain: true,
  );

  static const mSand = AppPalette(
    id: 'sand',
    name: 'Sand',
    accent: Color(0xFFC2AE8E),
    onAccent: Color(0xFF13110E),
    bg: Color(0xFF13110E),
    surface: Color(0xFF1C1915),
    surfaceHigh: Color(0xFF26221D),
    textPrimary: Color(0xFFEAE4DA),
    textSecondary: Color(0xFF9A9286),
    cardGradient: [Color(0xFF52493D), Color(0xFF1C1915)],
    cardText: Color(0xFFEAE4DA),
    glows: [Color(0xFF3F382E), Color(0xFF26221D), Color(0xFF2D2921)],
    plain: true,
  );

  static const mInk = AppPalette(
    id: 'ink',
    name: 'Ink',
    accent: Color(0xFF7F95C2),
    onAccent: Color(0xFF0C0E14),
    bg: Color(0xFF0C0E14),
    surface: Color(0xFF14171F),
    surfaceHigh: Color(0xFF1D212B),
    textPrimary: Color(0xFFE0E4EE),
    textSecondary: Color(0xFF868DA0),
    cardGradient: [Color(0xFF384155), Color(0xFF14171F)],
    cardText: Color(0xFFE0E4EE),
    glows: [Color(0xFF293040), Color(0xFF1D212B), Color(0xFF1D222E)],
    plain: true,
  );

  static const mClay = AppPalette(
    id: 'clay',
    name: 'Clay',
    accent: Color(0xFFBF8A78),
    onAccent: Color(0xFF131010),
    bg: Color(0xFF131010),
    surface: Color(0xFF1C1817),
    surfaceHigh: Color(0xFF262120),
    textPrimary: Color(0xFFEAE3E0),
    textSecondary: Color(0xFF9A8F8B),
    cardGradient: [Color(0xFF513E39), Color(0xFF1C1817)],
    cardText: Color(0xFFEAE3E0),
    glows: [Color(0xFF3E2E2A), Color(0xFF262120), Color(0xFF2D2220)],
    plain: true,
  );

  static const mMoss = AppPalette(
    id: 'moss',
    name: 'Moss',
    accent: Color(0xFF9CA57C),
    onAccent: Color(0xFF111210),
    bg: Color(0xFF111210),
    surface: Color(0xFF1A1B18),
    surfaceHigh: Color(0xFF242620),
    textPrimary: Color(0xFFE6E7DF),
    textSecondary: Color(0xFF8F9285),
    cardGradient: [Color(0xFF464A3A), Color(0xFF1A1B18)],
    cardText: Color(0xFFE6E7DF),
    glows: [Color(0xFF34372B), Color(0xFF242620), Color(0xFF262820)],
    plain: true,
  );

  static const mStorm = AppPalette(
    id: 'storm',
    name: 'Storm',
    accent: Color(0xFF7FA6A5),
    onAccent: Color(0xFF0E1213),
    bg: Color(0xFF0E1213),
    surface: Color(0xFF161B1C),
    surfaceHigh: Color(0xFF1F2627),
    textPrimary: Color(0xFFE1E8E8),
    textSecondary: Color(0xFF879394),
    cardGradient: [Color(0xFF3A4A4A), Color(0xFF161B1C)],
    cardText: Color(0xFFE1E8E8),
    glows: [Color(0xFF2A3738), Color(0xFF1F2627), Color(0xFF1F2829)],
    plain: true,
  );

  static const mPlum = AppPalette(
    id: 'plum',
    name: 'Plum',
    accent: Color(0xFFA88AA0),
    onAccent: Color(0xFF131012),
    bg: Color(0xFF131012),
    surface: Color(0xFF1C181B),
    surfaceHigh: Color(0xFF262024),
    textPrimary: Color(0xFFEAE3E8),
    textSecondary: Color(0xFF978C94),
    cardGradient: [Color(0xFF4A3E47), Color(0xFF1C181B)],
    cardText: Color(0xFFEAE3E8),
    glows: [Color(0xFF382E36), Color(0xFF262024), Color(0xFF292227)],
    plain: true,
  );

  static const mEmber = AppPalette(
    id: 'ember',
    name: 'Ember',
    accent: Color(0xFFC28A6A),
    onAccent: Color(0xFF120F0D),
    bg: Color(0xFF120F0D),
    surface: Color(0xFF1B1714),
    surfaceHigh: Color(0xFF25201C),
    textPrimary: Color(0xFFEBE3DC),
    textSecondary: Color(0xFF9B9088),
    cardGradient: [Color(0xFF513E32), Color(0xFF1B1714)],
    cardText: Color(0xFFEBE3DC),
    glows: [Color(0xFF3E2E24), Color(0xFF25201C), Color(0xFF2C211B)],
    plain: true,
  );

  static const mFog = AppPalette(
    id: 'fog',
    name: 'Fog',
    accent: Color(0xFFB4B8BF),
    onAccent: Color(0xFF141517),
    bg: Color(0xFF141517),
    surface: Color(0xFF1C1D20),
    surfaceHigh: Color(0xFF26282B),
    textPrimary: Color(0xFFE2E3E5),
    textSecondary: Color(0xFF8E9095),
    cardGradient: [Color(0xFF4E5054), Color(0xFF1C1D20)],
    cardText: Color(0xFFE2E3E5),
    glows: [Color(0xFF3C3E41), Color(0xFF26282B), Color(0xFF2C2D30)],
    plain: true,
  );

  static const mAbyss = AppPalette(
    id: 'abyss',
    name: 'Abyss',
    accent: Color(0xFF6E8CA0),
    onAccent: Color(0xFF07090B),
    bg: Color(0xFF07090B),
    surface: Color(0xFF0F1215),
    surfaceHigh: Color(0xFF171B1F),
    textPrimary: Color(0xFFD8DDE2),
    textSecondary: Color(0xFF7C858E),
    cardGradient: [Color(0xFF2F3B43), Color(0xFF0F1215)],
    cardText: Color(0xFFD8DDE2),
    glows: [Color(0xFF212A30), Color(0xFF171B1F), Color(0xFF161D21)],
    plain: true,
  );

  static const mWine = AppPalette(
    id: 'wine',
    name: 'Wine',
    accent: Color(0xFFB07A82),
    onAccent: Color(0xFF120D0E),
    bg: Color(0xFF120D0E),
    surface: Color(0xFF1B1516),
    surfaceHigh: Color(0xFF251D1F),
    textPrimary: Color(0xFFEADFE1),
    textSecondary: Color(0xFF988A8D),
    cardGradient: [Color(0xFF4C373B), Color(0xFF1B1516)],
    cardText: Color(0xFFEADFE1),
    glows: [Color(0xFF3A282B), Color(0xFF251D1F), Color(0xFF2A1D1F)],
    plain: true,
  );

  static const mOlive = AppPalette(
    id: 'olive',
    name: 'Olive',
    accent: Color(0xFFAFA77A),
    onAccent: Color(0xFF121210),
    bg: Color(0xFF121210),
    surface: Color(0xFF1B1B17),
    surfaceHigh: Color(0xFF25251F),
    textPrimary: Color(0xFFE8E7DE),
    textSecondary: Color(0xFF939183),
    cardGradient: [Color(0xFF4C4938), Color(0xFF1B1B17)],
    cardText: Color(0xFFE8E7DE),
    glows: [Color(0xFF39372A), Color(0xFF25251F), Color(0xFF2A2820)],
    plain: true,
  );

  static const plainThemes = [
    plainDark, plainRed, mono, mSlate, mSage, mDusk, mSand, mInk, mClay, mMoss, mStorm, mPlum, mEmber, mFog, mAbyss, mWine, mOlive,
  ];

  static const vividThemes = [
    crimson, lime, violet, ocean, amber, rose, emerald, midnight, coffee, neon,
  ];

  static const all = [...vividThemes, ...plainThemes];

  static AppPalette byId(String? id) =>
      all.firstWhere((p) => p.id == id, orElse: () => crimson);
}

ThemeData buildTheme(AppPalette p, {bool transparent = false}) {
  final scheme = ColorScheme.dark(
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accent,
    surface: p.surface,
    onSurface: p.textPrimary,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: transparent ? Colors.transparent : p.bg,
    canvasColor: transparent ? Colors.transparent : p.bg,
    splashFactory: InkSparkle.splashFactory,
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      modalBackgroundColor: p.surface,
      showDragHandle: true,
      dragHandleColor: p.textSecondary.withValues(alpha: 0.5),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surfaceHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.surfaceHigh,
      contentTextStyle: TextStyle(color: p.textPrimary),
      behavior: SnackBarBehavior.floating,
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 3.5,
      activeTrackColor: p.accent,
      inactiveTrackColor: p.textSecondary.withValues(alpha: 0.25),
      thumbColor: p.accent,
      overlayColor: p.accent.withValues(alpha: 0.15),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onAccent : p.textSecondary),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent : p.surfaceHigh),
    ),
    textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: p.textPrimary,
          displayColor: p.textPrimary,
        ),
  );
}
