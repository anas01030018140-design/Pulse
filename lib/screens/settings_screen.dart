import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:flutter/services.dart';

import '../app_state.dart';
import '../services/backup_service.dart';
import '../widgets/dialogs.dart';
import '../theme/app_themes.dart';
import '../theme/settings_controller.dart';
import '../widgets/appear.dart';
import '../widgets/glass.dart';
import '../widgets/pickers.dart';
import 'shell.dart';
import 'stats_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;

    Widget section(String t) => Padding(
          padding: const EdgeInsets.only(top: 26, bottom: 12),
          child: Text(t,
              style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 12.5,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w600)),
        );

    Widget group(IconData icon, String t, String sub) => Padding(
          padding: const EdgeInsets.only(top: 34),
          child: Row(
            children: [
              Icon(icon, color: p.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t,
                        style: TextStyle(
                            color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
                    Text(sub, style: TextStyle(color: p.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        );

    Widget sliderRow(String label, double v, double min, double max, ValueChanged<double> on,
            String Function(double) fmt) =>
        Row(
          children: [
            SizedBox(
                width: 64, child: Text(label, style: TextStyle(color: p.textSecondary, fontSize: 13))),
            Expanded(child: Slider(value: v.clamp(min, max), min: min, max: max, onChanged: on)),
            SizedBox(
              width: 40,
              child: Text(fmt(v),
                  textAlign: TextAlign.end,
                  style: TextStyle(color: p.textSecondary, fontSize: 13)),
            ),
          ],
        );

    Widget switchRow(IconData icon, String title, String sub, bool v, ValueChanged<bool> on) => Row(
          children: [
            Icon(icon, color: p.accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: p.textPrimary, fontSize: 15.5, fontWeight: FontWeight.w600)),
                  Text(sub, style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                ],
              ),
            ),
            Switch(value: v, onChanged: on),
          ],
        );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, kBottomSpace),
        children: [
          Text('Settings',
              style: TextStyle(color: p.textPrimary, fontSize: 28, fontWeight: FontWeight.w700)),

          // ---------- Profile ----------
          section('PROFILE'),
          GlassBox(
            padding: const EdgeInsets.all(14),
            onTap: () => _editName(context),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: p.cardGradient),
                  ),
                  alignment: Alignment.center,
                  child: Text(s.displayName[0].toUpperCase(),
                      style: TextStyle(
                          color: p.cardText, fontWeight: FontWeight.w800, fontSize: 18)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hi, ${s.displayName}',
                          style: TextStyle(
                              color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('Tap to change your name',
                          style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                    ],
                  ),
                ),
                Icon(Icons.edit_rounded, color: p.textSecondary, size: 20),
              ],
            ),
          ),

          // ---------- Theme ----------
          group(Icons.palette_rounded, 'Appearance & themes', 'Colors, background and surfaces'),
          section('PLAIN THEMES  ·  NO BLUR, EASY ON THE EYES'),
          _ThemeGrid(themes: AppPalettes.plainThemes, current: p.id, onPick: s.setPalette),
          section('VIVID THEMES'),
          _ThemeGrid(themes: AppPalettes.vividThemes, current: p.id, onPick: s.setPalette),

          // ---------- Background ----------
          section('BACKGROUND'),
          Row(
            children: [
              for (final b in BgStyle.values) ...[
                Expanded(
                  child: _BgCard(
                    style: b,
                    selected: s.bg == b,
                    onTap: () => s.setBg(b),
                  ),
                ),
                if (b != BgStyle.values.last) const SizedBox(width: 10),
              ],
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            child: s.bg != BgStyle.wallpaper
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: GlassBox(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          sliderRow('Blur', s.wallBlur, 0, 150, s.setWallBlur,
                              (v) => v.round().toString()),
                          sliderRow('Dim', s.dim, 0, 0.9, s.setDim,
                              (v) => '${(v * 100).round()}%'),
                          if (!s.blurSupported)
                            Padding(
                              padding: const EdgeInsets.only(top: 4, bottom: 4),
                              child: Row(
                                children: [
                                  Icon(Icons.info_outline_rounded,
                                      size: 16, color: p.textSecondary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Wallpaper blur needs Android 12+ with blur enabled '
                                      '(off in battery saver). The wallpaper shows without blur.',
                                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),

          // ---------- Surfaces ----------
          section('SURFACES'),
          GlassBox(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                switchRow(Icons.blur_on_rounded, 'Glass surfaces', 'Frosted cards & bars',
                    s.glassCards, s.setGlassCards),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  child: s.glassCards
                      ? sliderRow('Blur', s.cardBlur, 5, 40, s.setCardBlur,
                          (v) => v.round().toString())
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),

          // ---------- Player ----------
          group(Icons.slideshow_rounded, 'Player customization', 'Artwork, visualizer and controls'),
          section('ARTWORK SHAPE'),
          const ShapePicker(),
          section('VISUALIZER'),
          const VizPicker(),
          section('PLAYER CONTROLS'),
          const ControlsPicker(),
          const SizedBox(height: 14),
          GlassBox(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                switchRow(Icons.lyrics_outlined, 'Show lyrics',
                    'Embedded in the file or online (LRCLIB)', s.lyrics, s.setLyrics),
                Divider(color: Colors.white.withValues(alpha: 0.06)),
                switchRow(Icons.album_rounded, 'Rotate artwork',
                    'Circle & vinyl spin while playing', s.rotateArt, s.setRotate),
                Divider(color: Colors.white.withValues(alpha: 0.06)),
                switchRow(Icons.color_lens_rounded, 'Dynamic artwork colors',
                    'Player accent follows the album cover', s.dynamicColors, s.setDynamicColors),
                Divider(color: Colors.white.withValues(alpha: 0.06)),
                switchRow(Icons.animation_rounded, 'Animations', 'List & page entrance effects',
                    s.animations, s.setAnimations),
              ],
            ),
          ),

          // ---------- Library ----------
          group(Icons.library_music_rounded, 'Library & stats', 'Scanning and listening history'),
          section('LIBRARY'),
          ListenableBuilder(
            listenable: musicLib,
            builder: (_, __) => GlassBox(
              padding: const EdgeInsets.all(16),
              onTap: musicLib.load,
              child: Row(
                children: [
                  Icon(Icons.refresh_rounded, color: p.accent),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text('Rescan music',
                        style: TextStyle(color: p.textPrimary, fontSize: 15)),
                  ),
                  Text('${musicLib.songs.length} songs',
                      style: TextStyle(color: p.textSecondary, fontSize: 13)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),
          GlassBox(
            padding: const EdgeInsets.all(16),
            onTap: () => Navigator.of(context).push(StatsScreen.route()),
            child: Row(
              children: [
                Icon(Icons.bar_chart_rounded, color: p.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('Listening stats',
                      style: TextStyle(color: p.textPrimary, fontSize: 15)),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textSecondary),
              ],
            ),
          ),

          group(Icons.notifications_rounded, 'Notifications', 'Playback controls'),
          const SizedBox(height: 12),
          FutureBuilder<PermissionStatus>(
            future: Permission.notification.status,
            builder: (_, snap) {
              final ok = snap.data?.isGranted ?? true;
              return GlassBox(
                padding: const EdgeInsets.all(16),
                onTap: ok ? null : () => openAppSettings(),
                child: Row(
                  children: [
                    Icon(ok ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                        color: ok ? p.accent : p.textSecondary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        ok ? 'Player controls in notifications' : 'Notifications are off — tap to allow',
                        style: TextStyle(color: p.textPrimary, fontSize: 14.5),
                      ),
                    ),
                    if (!ok) Icon(Icons.open_in_new_rounded, color: p.textSecondary, size: 18),
                  ],
                ),
              );
            },
          ),

          group(Icons.save_alt_rounded, 'Storage & backup',
              'Settings, favorites, playlists and stats'),
          const SizedBox(height: 12),
          GlassBox(
            padding: const EdgeInsets.all(16),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: await BackupService.export()));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Backup copied to clipboard. Paste it in a safe note.')));
              }
            },
            child: Row(
              children: [
                Icon(Icons.upload_rounded, color: p.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('Back up to clipboard',
                      style: TextStyle(color: p.textPrimary, fontSize: 15)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassBox(
            padding: const EdgeInsets.all(16),
            onTap: () async {
              final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
              final err = BackupService.validate(text);
              if (!context.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                return;
              }
              final ok = await confirmDialog(context, 'Restore backup?',
                  'Your current settings, favorites, playlists and stats will be replaced.',
                  action: 'Restore');
              if (!ok) return;
              await BackupService.restore(text);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Backup restored.')));
              }
            },
            child: Row(
              children: [
                Icon(Icons.download_rounded, color: p.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('Restore from clipboard',
                      style: TextStyle(color: p.textPrimary, fontSize: 15)),
                ),
              ],
            ),
          ),

          group(Icons.info_outline_rounded, 'About & diagnostics', 'Version and library status'),
          const SizedBox(height: 12),
          GlassBox(
            padding: const EdgeInsets.all(16),
            onTap: () async {
              final nav = Navigator.of(context, rootNavigator: true);
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) => const Center(child: CircularProgressIndicator()),
              );
              final report = await lyricsService.diagnose(audio.current);
              nav.pop();
              if (!context.mounted) return;
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: p.surfaceHigh,
                  title: Text('Lyrics test', style: TextStyle(color: p.textPrimary)),
                  content: SingleChildScrollView(
                    child: SelectableText(report,
                        style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text('Close', style: TextStyle(color: p.accent))),
                  ],
                ),
              );
            },
            child: Row(
              children: [
                Icon(Icons.network_check_rounded, color: p.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('Test lyrics connection',
                      style: TextStyle(color: p.textPrimary, fontSize: 15)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassBox(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/logo.png', width: 48, height: 48),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pulse',
                        style: TextStyle(
                            color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
                    Text('Version 2.6.3',
                        style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                    Text(
                        '${musicLib.songs.length} songs · library ${musicLib.state.name} · blur ${s.blurSupported ? 'supported' : 'unavailable'}',
                        style: TextStyle(color: p.textSecondary, fontSize: 11.5)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _editName(BuildContext context) {
  final p = settings.palette;
  final ctrl = TextEditingController(text: settings.userName);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your name',
              style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(color: p.textPrimary),
            cursorColor: p.accent,
            decoration: InputDecoration(
              hintText: 'Leave empty for "Dear"',
              hintStyle: TextStyle(color: p.textSecondary),
              filled: true,
              fillColor: p.surfaceHigh,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
            onSubmitted: (v) {
              settings.setUserName(v);
              Navigator.pop(ctx);
            },
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () {
                settings.setUserName(ctrl.text);
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _BgCard extends StatelessWidget {
  final BgStyle style;
  final bool selected;
  final VoidCallback onTap;
  const _BgCard({required this.style, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    final (IconData icon, String label) = switch (style) {
      BgStyle.normal => (Icons.crop_square_rounded, 'Normal'),
      BgStyle.glow => (Icons.gradient_rounded, 'Glow blur'),
      BgStyle.wallpaper => (Icons.wallpaper_rounded, 'Wallpaper'),
    };
    return BouncyTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? p.accent.withValues(alpha: 0.14) : p.surfaceHigh.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? p.accent : Colors.white.withValues(alpha: 0.06),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? p.accent : p.textSecondary, size: 26),
            const SizedBox(height: 8),
            Text(label,
                style: TextStyle(
                    color: selected ? p.accent : p.textSecondary,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _ThemeGrid extends StatelessWidget {
  final List<AppPalette> themes;
  final String current;
  final ValueChanged<AppPalette> onPick;
  const _ThemeGrid({required this.themes, required this.current, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.9,
      children: [
        for (var i = 0; i < themes.length; i++)
          Appear(
            index: i,
            child: _ThemeCard(
              palette: themes[i],
              selected: themes[i].id == current,
              onTap: () => onPick(themes[i]),
            ),
          ),
      ],
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;
  const _ThemeCard({required this.palette, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cur = Settings.of(context).palette;
    return BouncyTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: palette.bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? cur.accent : Colors.white.withValues(alpha: 0.1),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.1 : 1,
              duration: const Duration(milliseconds: 250),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient:
                          LinearGradient(colors: [palette.accent, palette.cardGradient.last]),
                    ),
                  ),
                  if (selected) Icon(Icons.check_rounded, color: palette.onAccent),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(palette.name,
                style: TextStyle(
                    color: palette.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
