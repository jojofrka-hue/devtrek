import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'desktop_theme.dart';
import 'fx.dart';

/// Which playground surface is showing.
enum PlayMode { c, python, trace }

/// The playground modes, in display order.
///
/// Kept as a table because the only differences between the tiles are their
/// icon, accent colour, label and tooltip.
const List<
  ({
    PlayMode mode,
    IconData icon,
    Color color,
    String labelAr,
    String labelEn,
    String tipAr,
    String tipEn,
  })
>
playgroundModes = [
  (
    mode: PlayMode.c,
    icon: Icons.code_rounded,
    color: purple,
    labelAr: 'C',
    labelEn: 'C',
    tipAr: 'كتابة برامج C وترجمتها وتشغيلها محلياً',
    tipEn: 'Write, compile and run C programs locally',
  ),
  (
    mode: PlayMode.python,
    icon: Icons.terminal_rounded,
    color: Color(0xFFFFC800),
    labelAr: 'Python',
    labelEn: 'Python',
    tipAr: 'كتابة برامج Python وتشغيلها محلياً',
    tipEn: 'Write and run Python programs locally',
  ),
  (
    mode: PlayMode.trace,
    icon: Icons.account_tree_rounded,
    color: blue,
    labelAr: 'تتبّع الخوارزميات',
    labelEn: 'Algorithm Trace',
    tipAr: 'تتبّع خوارزميات C الجاهزة خطوة بخطوة',
    tipEn: 'Trace preset C algorithms one statement at a time',
  ),
];

/// A single selectable mode tile in the playground switch.
class ModeButton extends StatelessWidget {
  const ModeButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return HoverScale(
      hoverScale: 1.03,
      glow: selected ? color : null,
      radius: 12,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.16) : palette.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : palette.cardBorder,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: selected ? color : palette.subtle),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: selected ? color : palette.subtle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
