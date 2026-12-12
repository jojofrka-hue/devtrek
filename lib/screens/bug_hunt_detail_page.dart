import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/bug_task.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import '../widgets/confetti.dart';

/// One bug-hunt task: the broken source in an editable field, the verdict after
/// a check, and the hint / solution reveals the student can opt into.
class BugHuntDetailPage extends StatefulWidget {
  const BugHuntDetailPage({super.key, required this.task});

  final BugTask task;

  @override
  State<BugHuntDetailPage> createState() => _BugHuntDetailPageState();
}

class _BugHuntDetailPageState extends State<BugHuntDetailPage> {
  /// The editor is a fixed dark surface: code keeps the same look as the
  /// playground output regardless of the active theme, and the caret colour is
  /// the only accent it borrows from the app.
  static const Color _editorBackground = Color(0xFF1E1E2E);
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(14));

  late final TextEditingController _controller;
  bool _showHint = false;
  bool _showSolution = false;
  bool _checked = false;
  bool _solved = false;
  List<String> _problems = const [];
  int _confetti = 0;

  BugTask get task => widget.task;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: task.brokenCode);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Submits the current text and plays the matching sound.
  ///
  /// The two [mounted] guards sit after each await: the page can be popped while
  /// the checker is running, and setState would then be illegal.
  Future<void> _check() async {
    final services = context.services;
    final source = _controller.text;
    if (source.trim().isEmpty) {
      _applyVerdict(const ['empty'], solved: false);
      services.sound.wrong();
      return;
    }

    final result = await services.bugHunt.submit(task, source);
    if (!mounted) return;

    if (result.isSolved) {
      services.sound.correct();
      await services.evaluateAchievements();
    } else {
      services.sound.wrong();
    }

    if (!mounted) return;
    _applyVerdict(result.problems, solved: result.isSolved);

    if (result.isSolved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.t('bugSolvedSnack')),
          backgroundColor: green,
        ),
      );
    }
  }

  void _applyVerdict(List<String> problems, {required bool solved}) =>
      setState(() {
        _checked = true;
        _solved = solved;
        _problems = problems;
        // The overlay counts triggers, not booleans, so a second success on the
        // same task still fires a fresh burst.
        if (solved) _confetti++;
      });

  void _resetCode() => setState(() {
    _controller.text = task.brokenCode;
    _checked = false;
    _solved = false;
    _problems = const [];
  });

  /// Edit text always wins over a stale verdict, otherwise the student sees a
  /// failure list that no longer describes the code in the field.
  void _onEdit() {
    if (!_checked) return;
    setState(() {
      _checked = false;
      _problems = const [];
    });
  }

  /// Checker problem codes are mapped to copy; anything unrecognised is shown
  /// verbatim so a new rule is still diagnosable before it has a translation.
  String _problemText(BuildContext context, String problem) {
    final s = context.s;
    if (problem == 'empty') return s.t('fixEmpty');
    if (problem == 'missing-required-pattern') return s.t('fixMissingPattern');
    if (problem.startsWith('forbidden-pattern')) {
      return s.t('fixForbiddenPattern');
    }
    return problem;
  }

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final s = context.s;
    return Scaffold(
      backgroundColor: palette.sidebar,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _topBar(s, palette),
                Expanded(child: _workbench(s, palette)),
                _bottomBar(s, palette),
              ],
            ),
            if (_solved)
              Positioned.fill(child: ConfettiOverlay(trigger: _confetti)),
          ],
        ),
      ),
    );
  }

  Widget _topBar(AppStrings s, DesktopPalette palette) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 8, 14, 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              task.titleFor(s.isArabic),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
          ),
          _languageTag(palette),
        ],
      ),
    );
  }

  Widget _languageTag(DesktopPalette palette) => Text(
    task.language.toUpperCase(),
    style: TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.bold,
      letterSpacing: 0.8,
      color: palette.subtle,
    ),
  );

  Widget _workbench(AppStrings s, DesktopPalette palette) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.promptFor(s.isArabic),
            style: const TextStyle(
              fontSize: 19,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Text(s.t('tapToEdit'), style: TextStyle(color: palette.subtle)),
          const SizedBox(height: 10),
          _sectionLabel(s.t('editCode'), palette),
          const SizedBox(height: 6),
          _editor(),
          const SizedBox(height: 14),
          if (_checked && _problems.isNotEmpty) _problemsCard(s, palette),
          if (_checked && _solved) _solvedCard(s, palette),
          if (_showHint) ...[const SizedBox(height: 14), _hintCard(s, palette)],
          if (_showSolution) ..._solutionBlock(s, palette),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, DesktopPalette palette) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.bold,
      letterSpacing: 1,
      color: palette.subtle,
    ),
  );

  Widget _editor() {
    return Container(
      decoration: const BoxDecoration(
        color: _editorBackground,
        borderRadius: _radius,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      // Source code is always left-to-right, even in the Arabic layout.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          controller: _controller,
          maxLines: null,
          minLines: 9,
          keyboardType: TextInputType.multiline,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'monospace',
            fontSize: 14.5,
            height: 1.45,
          ),
          cursorColor: green,
          decoration: const InputDecoration(border: InputBorder.none),
          onChanged: (_) => _onEdit(),
        ),
      ),
    );
  }

  /// Tinted full-width panel used by every verdict, hint and solution notice.
  Widget _notice(
    DesktopPalette palette,
    Color accent,
    Widget child, {
    bool bordered = true,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(accent.withValues(alpha: 0.15), palette.card),
        borderRadius: _radius,
        border: bordered
            ? Border.all(color: palette.cardBorder, width: 2)
            : null,
      ),
      child: child,
    );
  }

  Widget _problemsCard(AppStrings s, DesktopPalette palette) => _notice(
    palette,
    red,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('notYet'),
          style: const TextStyle(
            color: red,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        for (final problem in _problems)
          Text(
            '• ${_problemText(context, problem)}',
            style: const TextStyle(fontSize: 13.5, height: 1.4),
          ),
      ],
    ),
  );

  Widget _solvedCard(AppStrings s, DesktopPalette palette) => _notice(
    palette,
    green,
    Row(
      children: [
        const Icon(Icons.verified, color: green),
        const SizedBox(width: 8),
        Text(
          s.t('solved'),
          style: const TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    ),
  );

  Widget _hintCard(AppStrings s, DesktopPalette palette) => _notice(
    palette,
    amber,
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('💡', style: TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            task.hintFor(s.isArabic),
            style: const TextStyle(height: 1.4),
          ),
        ),
      ],
    ),
    bordered: false,
  );

  /// Revealing the answer is a teaching moment, so the fixed solution comes with
  /// its explanation rather than as a bare code block.
  List<Widget> _solutionBlock(AppStrings s, DesktopPalette palette) => [
    const SizedBox(height: 14),
    _sectionLabel(s.t('solutionLabel'), palette),
    const SizedBox(height: 6),
    codeBox(task.solution, fontSize: 13.5),
    const SizedBox(height: 10),
    Text(task.explanationFor(s.isArabic), style: const TextStyle(height: 1.45)),
  ];

  Widget _bottomBar(AppStrings s, DesktopPalette palette) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      decoration: BoxDecoration(
        color: palette.card,
        border: Border(top: BorderSide(color: palette.cardBorder)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BigButton(
            label: s.t('checkFix'),
            onPressed: _check,
            color: green,
            icon: Icons.play_arrow_rounded,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _toolButton(s.t('hintBtn'), _revealHint)),
              Expanded(
                child: _toolButton(s.t('showSolution'), _revealSolution),
              ),
              Expanded(child: _toolButton(s.t('resetCode'), _resetCode)),
            ],
          ),
        ],
      ),
    );
  }

  void _revealHint() => setState(() => _showHint = true);

  void _revealSolution() => setState(() => _showSolution = true);

  Widget _toolButton(String label, VoidCallback onTap) => TextButton(
    onPressed: onTap,
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
  );
}
