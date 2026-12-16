import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';

/// One recorded step of a sort or search run.
///
/// Both engines are normalised into this shape so the bars, the counters and the
/// status card can be driven by a single list of frames regardless of mode.
class VisFrame {
  const VisFrame({
    required this.values,
    this.compare = const [],
    this.swapped = const [],
    this.pivot,
    this.sorted = const {},
    this.checked = const [],
    this.candidate,
    this.found = false,
  });

  final List<int> values;
  final List<int> compare;
  final List<int> swapped;
  final int? pivot;
  final Set<int> sorted;
  final List<int> checked;
  final int? candidate;
  final bool found;
}

/// What the visualiser says about the current step.
typedef SortNote = ({String text, Color color, IconData icon});

/// Labels for the picker and the status card share one mapping, keyed by the
/// algorithm name the engine uses.
String algorithmLabel(AppStrings s, String key) => switch (key) {
  'insertion' => s.t('insertionSort'),
  'selection' => s.t('selectionSort'),
  'quick' => s.t('quickSort'),
  'linear' => s.t('linearSearch'),
  'binary' => s.t('binarySearch'),
  _ => s.t('bubbleSort'),
};

/// Mode toggle (sort / search) rendered as two selectable chips.
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key, required this.mode, required this.onSelect});

  final String mode;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Expanded(
          child: _ModeChip(
            selected: mode == 'sort',
            label: s.t('sorting'),
            onTap: () => onSelect('sort'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ModeChip(
            selected: mode == 'search',
            label: s.t('searching'),
            onTap: () => onSelect('search'),
          ),
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(green.withValues(alpha: 0.15), palette.card)
              : palette.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.cardBorder, width: 2),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: selected ? green : palette.subtle,
          ),
        ),
      ),
    );
  }
}

/// Dropdown over the algorithms available in the current mode.
class AlgorithmPicker extends StatelessWidget {
  const AlgorithmPicker({
    super.key,
    required this.algorithm,
    required this.choices,
    required this.onChanged,
  });

  final String algorithm;
  final List<String> choices;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.cardBorder, width: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: algorithm,
          isExpanded: true,
          icon: const Icon(Icons.expand_more),
          onChanged: onChanged,
          items: [
            for (final key in choices)
              DropdownMenuItem(
                value: key,
                child: Text(
                  algorithmLabel(s, key),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TargetRow extends StatelessWidget {
  const TargetRow({super.key, required this.target});

  final int target;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Text(
          '${s.t('targetLabel')}: ',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: blue.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$target',
            style: const TextStyle(
              color: blue,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
    );
  }
}

/// Step, comparison and swap totals driven by the current playhead.
class CounterRow extends StatelessWidget {
  const CounterRow({
    super.key,
    required this.index,
    required this.total,
    required this.comparisons,
    required this.swaps,
    required this.showSwaps,
  });

  final int index;
  final int total;
  final int comparisons;
  final int swaps;
  final bool showSwaps;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            '${s.t('step')} ${math.min(index + 1, total)} '
            '${s.t('of')} $total',
            style: TextStyle(
              fontSize: 12.5,
              color: palette.subtle,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          '${s.t('comparisons')}: $comparisons',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: green,
          ),
        ),
        const SizedBox(width: 10),
        if (showSwaps)
          Text(
            '${s.t('swaps')}: $swaps',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: purple,
            ),
          ),
      ],
    );
  }
}

class SpeedSlider extends StatelessWidget {
  const SpeedSlider({super.key, required this.speed, required this.onChanged});

  final int speed;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Row(
      children: [
        Text(
          s.t('speed'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: palette.subtle,
          ),
        ),
        Expanded(
          child: Slider(
            value: speed.toDouble(),
            min: 1,
            max: 3,
            divisions: 2,
            activeColor: green,
            label: switch (speed) {
              1 => 'x0.5',
              3 => 'x2',
              _ => 'x1',
            },
            onChanged: (value) => onChanged(value.round()),
          ),
        ),
      ],
    );
  }
}

class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    required this.playing,
    required this.onPressed,
  });

  final bool playing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return BigButton(
      label: playing ? s.t('pause') : s.t('run'),
      icon: playing ? Icons.pause : Icons.play_arrow_rounded,
      onPressed: onPressed,
      color: playing ? amber : green,
    );
  }
}

class NewArrayButton extends StatelessWidget {
  const NewArrayButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: onPressed,
              icon: const Icon(Icons.shuffle, size: 18),
              label: Text(
                s.t('newArray'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
