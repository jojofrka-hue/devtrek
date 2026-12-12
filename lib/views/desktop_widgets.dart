import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'desktop_theme.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Lays children out in 1–3 columns depending on the available width.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.itemExtent = 108,
    this.spacing = 14,
    this.maxColumns = 3,
  });

  final List<Widget> children;
  final double itemExtent;
  final double spacing;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 920
            ? maxColumns
            : width >= 620
            ? (maxColumns < 2 ? maxColumns : 2)
            : 1;
        return GridView.custom(
          padding: EdgeInsets.zero,
          primary: false,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: itemExtent,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
          ),
          childrenDelegate: SliverChildListDelegate(children),
        );
      },
    );
  }
}

class ToolCard extends StatefulWidget {
  const ToolCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.color = blue,
    this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final String? badge;
  final VoidCallback onTap;

  @override
  State<ToolCard> createState() => _ToolCardState();
}

/// Hover state for the card lives here because the border, glow and trailing
/// chevron all react to it together; splitting it into separate widgets would
/// mean plumbing the flag through three constructors.
class _ToolCardState extends State<ToolCard> {
  bool _hovering = false;

  static const double _radius = 18;

  BoxDecoration _decoration(DesktopPalette palette) => BoxDecoration(
    color: palette.card,
    borderRadius: BorderRadius.circular(_radius),
    border: Border.all(
      color: _hovering
          ? widget.color.withValues(alpha: 0.65)
          : palette.cardBorder,
      width: 1.5,
    ),
    boxShadow: _hovering
        ? [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ]
        : [],
  );

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: _decoration(palette),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(_radius),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  _ToolCardIcon(color: widget.color, icon: widget.icon),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _ToolCardLabel(
                      title: widget.title,
                      subtitle: widget.subtitle,
                      subtle: palette.subtle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ToolCardTrailing(
                    color: widget.color,
                    badge: widget.badge,
                    subtle: palette.subtle,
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

class _ToolCardIcon extends StatelessWidget {
  const _ToolCardIcon({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, color: color, size: 26),
  );
}

class _ToolCardLabel extends StatelessWidget {
  const _ToolCardLabel({
    required this.title,
    required this.subtitle,
    required this.subtle,
  });

  final String title;
  final String? subtitle;
  final Color subtle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 3),
        Text(
          subtitle!,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, height: 1.3, color: subtle),
        ),
      ],
    ],
  );
}

/// A badge replaces the chevron when the tool has something to report, so the
/// card never shows both affordances at once.
class _ToolCardTrailing extends StatelessWidget {
  const _ToolCardTrailing({
    required this.color,
    required this.badge,
    required this.subtle,
  });

  final Color color;
  final String? badge;
  final Color subtle;

  @override
  Widget build(BuildContext context) {
    if (badge == null) {
      return Icon(Icons.chevron_right_rounded, color: subtle, size: 22);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        badge!,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.cardBorder, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.subtle,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
