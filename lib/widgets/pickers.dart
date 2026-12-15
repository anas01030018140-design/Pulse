import 'package:flutter/material.dart';

import 'bouncy_tap.dart';

import '../theme/settings_controller.dart';
import 'visualizer.dart';

const shapeLabels = {
  ArtShape.circle: 'Circle',
  ArtShape.vinyl: 'Vinyl',
  ArtShape.rounded: 'Rounded',
  ArtShape.squircle: 'Squircle',
  ArtShape.square: 'Square',
};

const vizLabels = {
  VizStyle.radial: 'Radial',
  VizStyle.pulse: 'Pulse',
  VizStyle.bars: 'Bars',
  VizStyle.mirror: 'Mirror',
  VizStyle.wave: 'Wave',
  VizStyle.spectrum: 'Spectrum',
  VizStyle.minimal: 'Minimal',
  VizStyle.off: 'Off',
};

class _PickTile extends StatelessWidget {
  final bool selected;
  final Widget preview;
  final String label;
  final VoidCallback onTap;
  final double width;

  const _PickTile({
    required this.selected,
    required this.preview,
    required this.label,
    required this.onTap,
    this.width = 78,
  });

  @override
  Widget build(BuildContext context) {
    final p = Settings.of(context).palette;
    return BouncyTap(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.0 : 0.94,
        duration: const Duration(milliseconds: 250),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: width,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? p.accent.withValues(alpha: 0.12) : p.surfaceHigh.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? p.accent : Colors.white.withValues(alpha: 0.06),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 48, child: Center(child: preview)),
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: selected ? p.accent : p.textSecondary,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class ShapePicker extends StatelessWidget {
  const ShapePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;

    Widget preview(ArtShape sh) {
      const d = 44.0;
      if (sh == ArtShape.vinyl) {
        return Container(
          width: d,
          height: d,
          decoration: const BoxDecoration(color: Color(0xFF111111), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Container(
            width: d * 0.42,
            height: d * 0.42,
            decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
          ),
        );
      }
      final ShapeBorder border = switch (sh) {
        ArtShape.circle => const CircleBorder(),
        ArtShape.rounded => RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ArtShape.squircle => ContinuousRectangleBorder(borderRadius: BorderRadius.circular(30)),
        _ => RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
      };
      return Container(
        width: d,
        height: d,
        decoration: ShapeDecoration(
          shape: border,
          gradient: LinearGradient(colors: [p.accent, p.cardGradient.last]),
        ),
      );
    }

    return SizedBox(
      height: 112,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final sh in ArtShape.values)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _PickTile(
                selected: s.shape == sh,
                preview: preview(sh),
                label: shapeLabels[sh]!,
                onTap: () => s.setShape(sh),
              ),
            ),
        ],
      ),
    );
  }
}

class VizPicker extends StatelessWidget {
  const VizPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;
    return SizedBox(
      height: 112,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final v in VizStyle.values)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _PickTile(
                width: 90,
                selected: s.viz == v,
                label: vizLabels[v]!,
                onTap: () => s.setViz(v),
                preview: v == VizStyle.off
                    ? Icon(Icons.block_rounded, color: p.textSecondary)
                    : SizedBox(
                        width: 70,
                        height: 46,
                        child: Visualizer(
                          style: v,
                          playing: s.viz == v,
                          color: p.accent,
                          innerRadius: 8,
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Classic (shuffle/prev/play/next/repeat) vs Seek (speed/-15/play/+15/queue).
class ControlsPicker extends StatelessWidget {
  const ControlsPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Settings.of(context);
    final p = s.palette;

    Widget row(List<IconData> icons) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < icons.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: i == 2
                    ? Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                        child: Icon(icons[i], size: 14, color: p.onAccent),
                      )
                    : Icon(icons[i], size: 15, color: p.textSecondary),
              ),
          ],
        );

    return Row(
      children: [
        Expanded(
          child: _PickTile(
            width: double.infinity,
            selected: s.controls == ControlStyle.classic,
            label: 'Classic',
            onTap: () => s.setControls(ControlStyle.classic),
            preview: row(const [
              Icons.shuffle_rounded,
              Icons.skip_previous_rounded,
              Icons.pause_rounded,
              Icons.skip_next_rounded,
              Icons.repeat_rounded,
            ]),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PickTile(
            width: double.infinity,
            selected: s.controls == ControlStyle.seek,
            label: 'Seek ±15s',
            onTap: () => s.setControls(ControlStyle.seek),
            preview: row(const [
              Icons.speed_rounded,
              Icons.replay_rounded,
              Icons.pause_rounded,
              Icons.forward_rounded,
              Icons.format_list_bulleted_rounded,
            ]),
          ),
        ),
      ],
    );
  }
}
