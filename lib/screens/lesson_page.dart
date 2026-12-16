import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/achievement.dart';
import '../models/course.dart';
import '../models/level.dart';
import '../models/question.dart';
import '../theme/app_theme.dart';
import '../widgets/course_visuals.dart';
import '../widgets/question_view.dart';
import '../views/desktop_theme.dart';
import 'lesson_bottom_bar.dart';
import 'lesson_intro_view.dart';
import 'lesson_result_view.dart';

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
    if (_finished) {
      return Scaffold(
        body: SafeArea(
          child: LessonResultView(
            hearts: _hearts,
            stars: _stars,
            correct: _correct,
            total: _questions.length,
            awardedXp: _awardedXp,
            badges: _badges,
            confettiTrigger: _confettiTrigger,
            hasNext:
                _stars >= 1 &&
                widget.levelIndex + 1 < widget.course.levels.length,
            onNextLevel: _openNextLevel,
            onRestart: _restart,
          ),
        ),
      );
    }
    if (_showIntro) {
      return Scaffold(
        body: SafeArea(
          child: LessonIntroView(
            course: widget.course,
            level: _level,
            onStart: _startLevel,
          ),
        ),
      );
    }
    return Scaffold(body: SafeArea(child: _buildLesson(context.s)));
  }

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
        _lessonBar(),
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
        LessonBottomBar(
          question: _question,
          checked: _checked,
          wasCorrect: _wasCorrect,
          combo: _combo,
          canCheck: _canCheck,
          aiText: _aiText,
          aiLoading: _aiLoading,
          onCheck: _check,
          onNext: () {
            _next();
          },
          onAskAi: () {
            _askAi();
          },
        ),
      ],
    );
  }

  Widget _lessonBar() {
    final palette = desktopPalette(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 10, 14, 8),
      child: Row(
        children: [
          const LessonCloseButton(),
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

  void _openNextLevel() => Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) =>
          LessonPage(course: widget.course, levelIndex: widget.levelIndex + 1),
    ),
  );
}
