import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';

/// Neutral tile colours before any selection or verdict.
({Color border, Color fill}) neutralTint(DesktopPalette palette) =>
    (border: palette.cardBorder, fill: palette.card);

/// Tile colours tinted with [color] over the card background.
({Color border, Color fill}) tinted(DesktopPalette palette, Color color) => (
  border: color,
  fill: Color.alphaBlend(color.withValues(alpha: 0.15), palette.card),
);

/// A draggable-looking monospace token used in the ordering activity.
class MonoChip extends StatelessWidget {
  const MonoChip({super.key, required this.text, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.cardBorder, width: 2),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}

/// The ordering activity: a drop zone filled by tapping bank pieces below it.
class OrderBoard extends StatelessWidget {
  const OrderBoard({
    super.key,
    required this.options,
    required this.bank,
    required this.placed,
    required this.checked,
    required this.wasCorrect,
    required this.arabic,
    required this.onPlace,
    required this.onRemove,
  });

  final List<String> options;
  final List<int> bank;
  final List<int> placed;
  final bool checked;
  final bool wasCorrect;
  final bool arabic;
  final ValueChanged<int> onPlace;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _hint(
          arabic
              ? 'اضغط القطع بالترتيب الصحيح.'
              : 'Tap the pieces in the correct order.',
          palette,
        ),
        const SizedBox(height: 12),
        _placedArea(palette),
        const SizedBox(height: 22),
        _bankArea(palette),
      ],
    );
  }

  Widget _hint(String text, DesktopPalette palette) =>
      Text(text, style: TextStyle(color: palette.subtle));

  /// The drop zone, tinted green or red once the answer is checked.
  Widget _placedArea(DesktopPalette palette) {
    final area = checked
        ? tinted(palette, wasCorrect ? green : red)
        : (border: palette.cardBorder, fill: palette.track);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 80),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: area.fill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: area.border, width: 2),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final index in placed)
            MonoChip(
              text: options[index],
              onTap: checked ? null : () => onRemove(index),
            ),
        ],
      ),
    );
  }

  Widget _bankArea(DesktopPalette palette) {
    // Set lookup keeps the "still in the bank?" filter linear overall.
    final used = placed.toSet();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final index in bank)
          if (!used.contains(index))
            MonoChip(
              text: options[index],
              onTap: checked ? null : () => onPlace(index),
            ),
      ],
    );
  }
}

/// A bordered tile used to pair items in the matching activity.
class MatchTile extends StatelessWidget {
  const MatchTile({
    super.key,
    required this.text,
    required this.border,
    required this.fill,
    this.onTap,
    this.mono = false,
  });

  final String text;
  final Color border;
  final Color fill;
  final VoidCallback? onTap;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 76,
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: 2),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              fontFamily: mono ? 'monospace' : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// The matching activity: tap a left tile then its right partner to link them.
class MatchBoard extends StatelessWidget {
  const MatchBoard({
    super.key,
    required this.pairs,
    required this.rightOrder,
    required this.assign,
    required this.matchLeft,
    required this.checked,
    required this.arabic,
    required this.onSelectLeft,
    required this.onAssign,
  });

  final List<List<String>> pairs;
  final List<int> rightOrder;
  final Map<int, int> assign;
  final int? matchLeft;
  final bool checked;
  final bool arabic;
  final ValueChanged<int> onSelectLeft;
  final ValueChanged<int> onAssign;

  /// Each matched pair keeps its own hue so the two columns read as linked.
  Color _pairColor(int index) => pairColors[index % pairColors.length];

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          arabic
              ? 'اضغط عنصراً في اليسار ثم شريكه في اليمين.'
              : 'Tap an item on the left, then its partner on the right.',
          style: TextStyle(color: palette.subtle),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  for (var i = 0; i < pairs.length; i++) _leftTile(palette, i),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [for (final j in rightOrder) _rightTile(palette, j)],
              ),
            ),
          ],
        ),
      ],
    );
  }

  ({Color border, Color fill}) _leftState(DesktopPalette palette, int index) {
    final assigned = assign.containsKey(index);
    if (checked && assigned) {
      return tinted(palette, assign[index] == index ? green : red);
    }
    if (matchLeft == index) return tinted(palette, blue);
    if (assigned) return tinted(palette, _pairColor(index));
    return neutralTint(palette);
  }

  Widget _leftTile(DesktopPalette palette, int index) {
    final state = _leftState(palette, index);
    return MatchTile(
      text: pairs[index][0],
      border: state.border,
      fill: state.fill,
      onTap: checked ? null : () => onSelectLeft(index),
      mono: true,
    );
  }

  /// The left tile paired with [rightIndex], or null when it is still free.
  int? _ownerOf(int rightIndex) {
    for (final entry in assign.entries) {
      if (entry.value == rightIndex) return entry.key;
    }
    return null;
  }

  ({Color border, Color fill}) _rightState(
    DesktopPalette palette,
    int? owner,
    int index,
  ) {
    if (owner == null) return neutralTint(palette);
    if (checked) return tinted(palette, owner == index ? green : red);
    return tinted(palette, _pairColor(owner));
  }

  Widget _rightTile(DesktopPalette palette, int index) {
    final state = _rightState(palette, _ownerOf(index), index);
    return MatchTile(
      text: pairs[index][1],
      border: state.border,
      fill: state.fill,
      onTap: checked ? null : () => onAssign(index),
    );
  }
}
