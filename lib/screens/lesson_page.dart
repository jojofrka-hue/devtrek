import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/achievement.dart';
import '../models/course.dart';
import '../models/level.dart';
import '../models/question.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/confetti.dart';
import '../widgets/course_visuals.dart';
import '../widgets/mascot.dart';
import '../widgets/question_view.dart';
import '../views/desktop_theme.dart';

class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.course, required this.levelIndex});

  final Course course;
  final int levelIndex;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  /// A level is a five-heart run: losing the last one ends it early, so the
  /// result screen can tell "finished" from "survived".
  static const int _maxHearts = 5;

  late final List<Question> _questions;
  final GlobalKey<QuestionViewState> _viewKey = GlobalKey<QuestionViewState>();

  int _index = 0;
  int _hearts = _maxHearts;
  int _correct = 0;
  int _combo = 0;
  int _rawXp = 0;
  int _attempt = 0;
  bool _showIntro = true;
  bool _checked = false;
  bool _wasCorrect = false;
  bool _finished = false;
  bool _finishing = false;
  int _stars = 0;
  int _awardedXp = 0;
  int _confettiTrigger = 0;
  List<Achievement> _badges = const [];
  String? _aiText;
  bool _aiLoading = false;

  Level get _level => widget.course.levels[widget.levelIndex];
  Question get _question => _questions[_index];

  @override
  void initState() {
    super.initState();
    _questions = List<Question>.of(_level.questions)..shuffle();
  }

  bool get _canCheck => _viewKey.currentState?.canCheck ?? false;

  void _startLevel() {
    setState(() => _showIntro = false);
  }

  /// One wrong answer costs a heart and breaks the streak; a correct answer past
  /// the third in a row pays a bonus on top of the flat award.
  void _check() {
    final view = _viewKey.currentState;
    if (view == null || !view.canCheck) return;

    final correct = view.evaluate();
    final services = context.services;
    services.progress.recordAnswer(_question.topic, correct);

    if (correct) {
      services.sound.correct();
    } else {
      services.sound.wrong();
      services.review.enqueueWrongAnswer(
        _question.id,
        courseId: widget.course.id,
      );
    }

    setState(() {
      _checked = true;
      _wasCorrect = correct;
      if (!correct) {
        _combo = 0;
        _hearts = _hearts > 0 ? _hearts - 1 : 0;
        return;
      }
      _correct++;
      _combo++;
      _rawXp += 10 + (_combo >= 3 ? 5 : 0);
    });
  }

  Future<void> _next() async {
    if (!_checked) return;
    if (_hearts <= 0 || _index + 1 >= _questions.length) {
      await _finish();
      return;
    }
    setState(() {
      _index++;
      _attempt++;
      _checked = false;
      _wasCorrect = false;
      _aiText = null;
      _aiLoading = false;
    });
  }

  /// Stars follow accuracy, but a run that burned its last heart earns nothing:
  /// the level has to be finished, not merely answered well.
  int _starsFor(double ratio) {
    if (_hearts <= 0) return 0;
    if (ratio >= 1.0) return 3;
    if (ratio >= 0.7) return 2;
    if (ratio >= 0.5) return 1;
    return 0;
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;

    final stars = _starsFor(_correct / _questions.length);

    final services = context.services;
    final before = Set<String>.of(services.achievements.unlocked);

    final awarded = await services.progress.recordLevelResult(
      courseId: widget.course.id,
      levelIndex: widget.levelIndex,
      stars: stars,
      rawXp: _rawXp,
    );
    services.streak.recordActivity();
    await services.evaluateAchievements();

    final newIds = services.achievements.unlocked.difference(before);
    final badges = services.achievements.all
        .where((badge) => newIds.contains(badge.id))
        .toList();
    services.sound.levelComplete();

    if (!mounted) return;
    setState(() {
      _finished = true;
      _stars = stars;
      _awardedXp = awarded;
      _badges = badges;
      _confettiTrigger++;
    });
  }

  void _restart() => setState(() {
    // The question list is rebuilt in place: the shuffled order is a fresh
    // attempt, but the level's own content stays the same.
    _questions
      ..clear()
      ..addAll(_level.questions);
    _questions.shuffle();
    _index = 0;
    _hearts = _maxHearts;
    _correct = 0;
    _combo = 0;
    _rawXp = 0;
    _attempt++;
    _showIntro = false;
    _checked = false;
    _wasCorrect = false;
    _finished = false;
    _finishing = false;
    _stars = 0;
    _awardedXp = 0;
    _badges = const [];
    _aiText = null;
    _aiLoading = false;
  });

  Future<void> _askAi() async {
    final s = context.s;
    final view = _viewKey.currentState;
    setState(() => _aiLoading = true);

    final result = await context.services.ai.explainMistake(
      language: context.services.settings.language,
      question: _question.promptFor(s.isArabic),
      userAnswer: view?.chosenAnswerText() ?? '',
      correctAnswer: _question.correctAnswerText(),
      code: _question.code,
    );

    if (!mounted) return;
    setState(() {
      _aiLoading = false;
      _aiText = result.ok ? result.text : s.t('aiOffline');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (_finished) return Scaffold(body: SafeArea(child: _buildResult(s)));
    if (_showIntro) return Scaffold(body: SafeArea(child: _buildIntro(s)));
    return Scaffold(body: SafeArea(child: _buildLesson(s)));
  }

  // ---------------------------------------------------------------- intro card

  Widget _buildIntro(AppStrings s) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          children: [
            _introBar(s),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _introHeading(s),
                    const SizedBox(height: 24),
                    Text(
                      s.t('beforeStart'),
                      style: const TextStyle(
                        color: blue,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _level.introFor(s.isArabic),
                      style: const TextStyle(fontSize: 17, height: 1.55),
                    ),
                    const SizedBox(height: 22),
                    Mascot(
                      mood: 'idle',
                      message: s.isArabic
                          ? 'رتّب أفكارك، ثم ابدأ التمارين. لا تقلق من الأخطاء، سنشرحها لك.'
                          : "Read the key ideas, then start. Mistakes are fine — I'll explain them.",
                    ),
                    const SizedBox(height: 22),
                    Text(
                      s.t('keyPoints'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final point in _level.keyPointsFor(s.isArabic))
                      _keyPoint(point),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: BigButton(
                label: s.t('startLevel'),
                icon: Icons.play_arrow_rounded,
                onPressed: _startLevel,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _introBar(AppStrings s) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 0),
    child: Row(
      children: [
        _closeButton(s),
        const Spacer(),
        TextButton(onPressed: _startLevel, child: Text(s.t('levelIntroSkip'))),
      ],
    ),
  );

  Widget _introHeading(AppStrings s) {
    final accent = courseColor(widget.course);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(courseIcon(widget.course.iconKey), color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            _level.titleFor(s.isArabic),
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _keyPoint(String point) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, color: green, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            point,
            style: const TextStyle(fontSize: 15.5, height: 1.4),
          ),
        ),
      ],
    ),
  );

  Widget _closeButton(AppStrings s) => IconButton(
    tooltip: s.isArabic ? 'إغلاق' : 'Close',
    icon: Icon(Icons.close, color: desktopPalette(context).subtle),
    onPressed: () => Navigator.pop(context),
  );

  // -------------------------------------------------------------------- lesson

  String _typeLabel(AppStrings s) {
    if (_question.type == QType.order) return s.t('typeOrder');
    if (_question.type == QType.match) return s.t('typeMatch');
    if (_question.code != null) return s.t('typeRead');
    return s.t('typeChoose');
  }

  Widget _buildLesson(AppStrings s) {
    return Column(
      children: [
        _lessonBar(s),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _questionKind(s),
                const SizedBox(height: 10),
                QuestionView(
                  key: _viewKey,
                  question: _question,
                  arabic: s.isArabic,
                  seed: _attempt,
                  onChanged: () => setState(() {}),
                ),
              ],
            ),
          ),
        ),
        _bottomBar(s),
      ],
    );
  }

  Widget _lessonBar(AppStrings s) {
    final palette = desktopPalette(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 10, 14, 8),
      child: Row(
        children: [
          _closeButton(s),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: _index / _questions.length,
                minHeight: 14,
                backgroundColor: palette.cardBorder,
                color: green,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // A streak only becomes visible after two in a row, so the first
          // correct answer does not look like a run that has not happened yet.
          if (_combo >= 2) ...[
            const Icon(Icons.local_fire_department, color: Colors.orange),
            Text(
              '$_combo',
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Widget _questionKind(AppStrings s) => Text(
    '${widget.course.name.toUpperCase()}  •  ${_typeLabel(s)}',
    style: TextStyle(
      color: courseColor(widget.course),
      fontWeight: FontWeight.bold,
      letterSpacing: 1.1,
      fontSize: 12.5,
    ),
  );

  Widget _bottomBar(AppStrings s) {
    final palette = desktopPalette(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // The bar borrows the verdict colour, so feedback is legible before the
        // student reads a single word of it.
        color: !_checked
            ? palette.sidebar
            : Color.alphaBlend(
                (_wasCorrect ? green : red).withValues(alpha: 0.15),
                palette.card,
              ),
        border: Border(top: BorderSide(color: palette.cardBorder)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_checked) ...[..._verdict(s), const SizedBox(height: 12)],
              BigButton(
                label: _checked ? s.t('next') : s.t('check'),
                onPressed: _checked ? _next : (_canCheck ? _check : null),
                color: _checked && !_wasCorrect ? red : green,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Everything the check reveals: the verdict, the right answer when it was
  /// missed, the written explanation and the optional AI follow-up.
  List<Widget> _verdict(AppStrings s) => [
    Text(
      _wasCorrect ? s.t('correctExclaim') : s.t('correctAnswerLabel'),
      style: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: _wasCorrect ? darkGreen : red,
      ),
    ),
    if (!_wasCorrect)
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          _question.correctAnswerText(),
          style: const TextStyle(
            fontSize: 15,
            color: red,
            fontFamily: 'monospace',
            height: 1.4,
          ),
        ),
      ),
    if (_wasCorrect && _combo >= 3)
      Text(
        s.t('comboBonus').replaceFirst('{combo}', '$_combo'),
        style: const TextStyle(
          color: Color(0xFFE07800),
          fontWeight: FontWeight.bold,
        ),
      ),
    const SizedBox(height: 10),
    _explanationBox(s),
    if (!_wasCorrect) ...[const SizedBox(height: 10), _aiHelp(s)],
  ];

  /// A wrong answer offers the AI tutor; once it has answered, its reply stays
  /// on screen and replaces the button rather than stacking under it.
  Widget _aiHelp(AppStrings s) {
    if (_aiText == null) return _askAiButton(s);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: desktopPalette(context).card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: purple.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: purple, size: 18),
              SizedBox(width: 6),
              Text(
                'AI',
                style: TextStyle(color: purple, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(_aiText!, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }

  Widget _askAiButton(AppStrings s) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: _aiLoading ? null : _askAi,
      icon: _aiLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.auto_awesome, size: 18),
      label: Text(_aiLoading ? s.t('aiThinking') : s.t('explainMistake')),
    ),
  );

  Widget _explanationBox(AppStrings s) {
    final palette = desktopPalette(context);
    final text = _question.explanationFor(s.isArabic);
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('explanationLabel'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: palette.subtle,
            ),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 14.5, height: 1.45)),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------- result

  Widget _buildResult(AppStrings s) {
    final won = _hearts > 0;
    return Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _resultHeadline(s, won),
                  const SizedBox(height: 20),
                  _resultStats(s),
                  if (_badges.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _badgeShelf(s),
                  ],
                  const SizedBox(height: 24),
                  ..._resultActions(s),
                ],
              ),
            ),
          ),
        ),
        if (won && _stars > 0)
          Positioned.fill(child: ConfettiOverlay(trigger: _confettiTrigger)),
      ],
    );
  }

  Widget _resultHeadline(AppStrings s, bool won) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        won ? Icons.emoji_events : Icons.heart_broken,
        size: 84,
        color: won ? Colors.amber : red,
      ),
      const SizedBox(height: 10),
      Text(
        won ? s.t('levelComplete') : s.t('outOfHearts'),
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      starRow(_stars, size: 42),
      const SizedBox(height: 10),
      Text(
        '${s.t('scoreLabel')}: $_correct / ${_questions.length}',
        style: const TextStyle(fontSize: 19),
      ),
      if (!won)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            s.t('tryAgainHint'),
            style: TextStyle(color: desktopPalette(context).subtle),
          ),
        ),
    ],
  );

  Widget _resultStats(AppStrings s) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _statCard(s.t('xpEarned'), '$_awardedXp', Colors.amber.shade800),
          const SizedBox(width: 14),
          _statCard(s.t('hearts'), '$_hearts', red),
        ],
      ),
      if (_awardedXp == 0) ...[
        const SizedBox(height: 12),
        Text(
          s.t('practiceXpNote'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: desktopPalette(context).subtle,
          ),
        ),
      ],
    ],
  );

  /// Only badges unlocked by this run appear: the ledger of previously held
  /// badges is diffed in [_finish], so a repeat clear shows an empty shelf.
  Widget _badgeShelf(AppStrings s) => Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: WrapAlignment.center,
    children: [for (final badge in _badges) _badgeChip(s, badge)],
  );

  Widget _badgeChip(AppStrings s, Achievement badge) {
    final palette = desktopPalette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Color.alphaBlend(amber.withValues(alpha: 0.15), palette.card),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade600),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(badge.icon),
          const SizedBox(width: 6),
          Text(
            '${s.t('newBadge')}: ${badge.titleFor(s.isArabic)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  /// A cleared level that unlocks the next one offers both moves; a failed run
  /// only offers the practice retry, and the outline style keeps "next" primary.
  List<Widget> _resultActions(AppStrings s) {
    final hasNext =
        _stars >= 1 && widget.levelIndex + 1 < widget.course.levels.length;
    return [
      if (hasNext) ...[
        BigButton(
          label: s.t('nextLevel'),
          icon: Icons.arrow_forward_rounded,
          onPressed: _openNextLevel,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: _restart,
            child: Text(
              s.t('practiceAgain'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ] else
        BigButton(label: s.t('practiceAgain'), onPressed: _restart),
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        height: 48,
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            s.t('backToLevels'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    ];
  }

  void _openNextLevel() => Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) =>
          LessonPage(course: widget.course, levelIndex: widget.levelIndex + 1),
    ),
  );

  Widget _statCard(String label, String value, Color color) {
    return Container(
      width: 128,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: desktopPalette(context).card,
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
