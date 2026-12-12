import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../playground/code_runner.dart';
import '../screens/settings_page.dart';
import '../theme/app_theme.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'home_view.dart';
import 'learning_view.dart';
import 'playground_view.dart';
import 'stats_view.dart';

/// The desktop application frame: an extended navigation rail beside the
/// active section, collapsing to a bottom bar below [breakpoint].
///
/// All five sections stay mounted inside an `IndexedStack` so switching tabs
/// preserves editor buffers and scroll offsets.
class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key, this.playgroundRunner, this.breakpoint = 900});

  final CodeRunner? playgroundRunner;
  final double breakpoint;

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  int _index = 0;

  /// Doubles as the rail's `minExtendedWidth`, so the sidebar and its wordmark
  /// can never disagree about how wide the column is.
  static const double _sidebarWidth = 232;

  /// Scroll floor for the rail: five extended destinations plus the footer need
  /// this much before a short window would squash them.
  static const double _railMinHeight = 780;

  /// The shell is dark in both layouts regardless of the OS theme, because the
  /// sidebar colours are tuned against the code editor's palette.
  static const DesktopPalette _palette = DesktopPalette.dark;

  static const List<({IconData icon, IconData selectedIcon, String labelKey})>
  _railEntries = [
    (
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      labelKey: 'home',
    ),
    (
      icon: Icons.school_outlined,
      selectedIcon: Icons.school_rounded,
      labelKey: 'learning',
    ),
    (
      icon: Icons.terminal_outlined,
      selectedIcon: Icons.terminal_rounded,
      labelKey: 'playground',
    ),
    (
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
      labelKey: 'statsTitle',
    ),
    (
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      labelKey: 'settingsTitle',
    ),
  ];

  /// The narrow bar has no selected icon, and uses the short `nav*` labels so
  /// five destinations fit without wrapping.
  static const List<({IconData icon, String labelKey})> _barEntries = [
    (icon: Icons.home_outlined, labelKey: 'home'),
    (icon: Icons.school_outlined, labelKey: 'navLearning'),
    (icon: Icons.terminal_rounded, labelKey: 'navPlayground'),
    (icon: Icons.insights_outlined, labelKey: 'navStats'),
    (icon: Icons.settings_outlined, labelKey: 'settingsTitle'),
  ];

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return ListenableBuilder(
      listenable: services.profile,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth < widget.breakpoint
            ? _compactShell(context, currentTrack(services))
            : _wideShell(context, currentTrack(services)),
      ),
    );
  }

  Widget _wideShell(BuildContext context, DevTrekTrack track) {
    return Theme(
      data: buildDesktopTheme(),
      child: Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              SizedBox(
                width: _sidebarWidth,
                child: ColoredBox(
                  color: _palette.sidebar,
                  child: Column(
                    children: [
                      Expanded(child: _scrollableRail(context)),
                      _SidebarFooter(track: track),
                    ],
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: IndexedStack(index: _index, children: _pages(track)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scrollableRail(BuildContext context) {
    return LayoutBuilder(
      builder: (context, inner) => SingleChildScrollView(
        child: SizedBox(
          height: inner.maxHeight < _railMinHeight
              ? _railMinHeight
              : inner.maxHeight,
          child: Column(
            children: [
              const _Wordmark(),
              Expanded(child: _rail(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rail(BuildContext context) {
    final s = context.s;
    final tooltips = _navigationTooltips(s.isArabic);
    return NavigationRail(
      extended: true,
      minWidth: 72,
      minExtendedWidth: _sidebarWidth,
      backgroundColor: _palette.sidebar,
      selectedIndex: _index,
      onDestinationSelected: (index) => setState(() => _index = index),
      destinations: [
        for (final (position, entry) in _railEntries.indexed)
          _railDestination(
            icon: entry.icon,
            selectedIcon: entry.selectedIcon,
            label: s.t(entry.labelKey),
            tooltip: tooltips[position],
          ),
      ],
    );
  }

  /// One page per destination, in rail order.
  List<Widget> _pages(DevTrekTrack track) => [
    HomeView(
      track: track,
      onOpenLearning: () => setState(() => _index = 1),
      onOpenPlayground: () => setState(() => _index = 2),
      onOpenSettings: () => setState(() => _index = 4),
    ),
    LearningView(track: track),
    // Ticking is gated on the visible index: the playground animates runs, and
    // an IndexedStack keeps hidden children building.
    TickerMode(
      enabled: _index == 2,
      child: PlaygroundView(runner: widget.playgroundRunner),
    ),
    const StatsView(),
    const SettingsPage(showBackButton: false),
  ];

  Widget _compactShell(BuildContext context, DevTrekTrack track) {
    final s = context.s;
    final tooltips = _navigationTooltips(s.isArabic);
    return Theme(
      data: buildDesktopTheme(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            devTrekBrand,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: IndexedStack(index: _index, children: _pages(track)),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (value) => setState(() => _index = value),
          destinations: [
            for (final (position, entry) in _barEntries.indexed)
              NavigationDestination(
                icon: Icon(entry.icon),
                label: s.t(entry.labelKey),
                tooltip: tooltips[position],
              ),
          ],
        ),
      ),
    );
  }

  /// Kept as positional strings because each destination pairs with the tooltip
  /// at the same index.
  List<String> _navigationTooltips(bool ar) => [
    ar ? 'لوحة المتابعة وملخص تقدّمك' : 'Dashboard and progress overview',
    ar ? 'مستويات موجّهة وبنك التمارين' : 'Guided levels and exercise bank',
    ar
        ? 'تشغيل الكود محلياً وتتبّع الخوارزميات'
        : 'Local code execution and algorithm tracing',
    ar
        ? 'تقدّم التعلّم ودقة الإجابات'
        : 'Learning progress and answer accuracy',
    ar
        ? 'المسار والتفضيلات وحول DevTrek'
        : 'Track, preferences and about DevTrek',
  ];

  NavigationRailDestination _railDestination({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required String tooltip,
  }) => NavigationRailDestination(
    icon: Tooltip(message: tooltip, child: Icon(icon)),
    selectedIcon: Tooltip(message: tooltip, child: Icon(selectedIcon)),
    label: Tooltip(message: tooltip, child: Text(label)),
  );
}

/// Brand lock-up pinned above the rail.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: green,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.code_rounded, color: Colors.white, size: 21),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            devTrekBrand,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

class _SidebarFooter extends StatelessWidget {
  const _SidebarFooter({required this.track});

  final DevTrekTrack track;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  track.color.withValues(alpha: 0.15),
                  palette.card,
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(track.icon, size: 17, color: track.color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${s.t('activeTrack')}: ${track.label(s.isArabic)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    devTrekVersion,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: palette.subtle,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
