import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import 'sort_visualizer_widgets.dart';

/// The live bars, sized against [maxValue] and tinted by the active [frame].
class SortBars extends StatelessWidget {
  const SortBars({super.key, required this.frame, required this.maxValue});

  final VisFrame frame;
  final int maxValue;

  static const double _height = 240;
  static const double _label = 24;
  static const double _scale = 160;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Container(
      height: _height,
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.cardBorder, width: 2),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < frame.values.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _bar(palette, i),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Highest-priority highlight wins: a confirmed hit beats the compare and
  /// scan marks that produced it, so the result stays visible.
  Color _barColor(DesktopPalette palette, int index) {
    if (frame.found && frame.candidate == index) return green;
    if (frame.swapped.contains(index)) return red;
    if (frame.compare.contains(index)) return amber;
    if (frame.pivot == index) return purple;
    if (frame.checked.contains(index) || frame.candidate == index) return blue;
    if (frame.sorted.contains(index)) return green;
    return palette.subtle;
  }

  Widget _bar(DesktopPalette palette, int index) {
    final color = _barColor(palette, index);
    final value = frame.values[index];
    final height = _label + (value / math.max(1, maxValue)) * _scale;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: palette.subtle,
          ),
        ),
        const SizedBox(height: 3),
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ),
      ],
    );
  }
}

/// The outcome banner under the controls, styled by the note's colour.
class SortStatusCard extends StatelessWidget {
  const SortStatusCard({super.key, required this.note});

  final SortNote note;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          note.color.withValues(alpha: 0.15),
          palette.card,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.cardBorder, width: 2),
      ),
      child: Row(
        children: [
          Icon(note.icon, color: note.color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              note.text,
              style: TextStyle(
                color: note.color,
                fontWeight: FontWeight.bold,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
