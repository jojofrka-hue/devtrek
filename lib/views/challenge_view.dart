import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/machine_lessons.dart';
import '../models/achievement.dart';
import '../models/course.dart';
import '../services/app_services.dart';
import '../widgets/question_view.dart';
import 'challenge_bottom_bar.dart';
import 'challenge_play_view.dart';
import 'challenge_result_view.dart';
import 'challenge_step.dart';
import 'challenge_step_views.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'fx.dart';

/// A level opened as three explicit Bloom stages — Understanding, Application
/// and Creation — instead of one shuffled quiz. Works for course levels
/// (choice/match/order questions) and for Structure Machine lessons
/// (key terms / quiz / synthesis). Guided-path cards route here.
class ChallengeView extends StatefulWidget {
  const ChallengeView({
    super.key,
    this.course,
    this.levelIndex = 0,
    this.machineLesson,
    this.machineIndex = 0,
    this.guided = false,
  }) : assert(
         course != null || machineLesson != null,
         'Provide a course level or a machine lesson',
       );

  final Course? course;
  final int levelIndex;
  final MachineLesson? machineLesson;
  final int machineIndex;
  final bool guided;

  @override
  State<ChallengeView> createState() => _ChallengeViewState();
}

class _ChallengeViewState extends State<ChallengeView> {
  /// A challenge is a five-heart run; running out ends it at the next continue.
  static const int _maxHearts = 5;

  final GlobalKey<QuestionViewState> _viewKey = GlobalKey<QuestionViewState>();
  final TextEditingController _synthesis = TextEditingController();

  late List<ChallengeStep> _steps;
  int _stepIndex = 0;
  int _restarts = 0;
  int _hearts = _maxHearts;
  int _correct = 0;
  int _combo = 0;
  int _rawXp = 0;
  bool _checked = false;
  bool _wasCorrect = false;
  int? _quizSelected;
  bool _shake = false;
  bool _finished = false;
  bool _finishing = false;
  int _stars = 0;
  int _awardedXp = 0;
  List<Achievement> _badges = const [];

  bool get _isCourse => widget.course != null;
  String get _courseId => _isCourse ? widget.course!.id : machineCourseId;
  int get _levelIndex => _isCourse ? widget.levelIndex : widget.machineIndex;
  int get _gradedTotal => _steps.where((step) => step.graded).length;
  ChallengeStep get _step => _steps[_stepIndex];
  bool get _isLast => _stepIndex + 1 >= _steps.length;

  @override
  void initState() {
    super.initState();
    _steps = _buildSteps();
  }

  @override
  void dispose() {
    _synthesis.dispose();
    super.dispose();
  }

  /// Course levels and machine lessons build their stage list differently, so the
  /// two shapes live with the step model rather than as a branch in the view.
  List<ChallengeStep> _buildSteps() => _isCourse
      ? ChallengeStep.course(
          questions: widget.course!.levels[widget.levelIndex].questions,
          guided: widget.guided,
        )
      : ChallengeStep.machine(
          lesson: widget.machineLesson!,
          guided: widget.guided,
        );

  String _title(bool ar) => _isCourse
      ? widget.course!.levels[widget.levelIndex].titleFor(ar)
      : widget.machineLesson!.title(ar);

  bool get _canCheck {
    if (!_step.graded) return true;
    if (_step.kind == StepKind.question) {
      return _viewKey.currentState?.canCheck ?? false;
    }
    return _quizSelected != null;
  }

  /// Grades the current step against whichever widget owns the answer: the shared
  /// [QuestionView] for course questions, or the local selection for a quiz.
  void _check() {
    if (!_step.graded || _checked || !_canCheck) return;
    final services = context.services;
    final correct = _step.kind == StepKind.question
        ? _viewKey.currentState!.evaluate()
        : _quizSelected == _step.quiz!.correctIndex;

    services.progress.recordAnswer(_topicOfStep, correct);
    if (correct) {
      services.sound.correct();
    } else {
      services.sound.wrong();
      _enqueueForReview();
    }

    setState(() {
      _checked = true;
      _wasCorrect = correct;
      if (!correct) {
        _combo = 0;
        _hearts = _hearts > 0 ? _hearts - 1 : 0;
        _shake = true;
      } else {
        _correct++;
        _combo++;
        _rawXp += 10 + (_combo >= 3 ? 5 : 0);
      }
    });

    if (!correct) {
      Future.delayed(const Duration(milliseconds: 460), () {
        if (mounted) setState(() => _shake = false);
      });
    }
  }

  /// Wrong answers feed the spaced-review queue. Only course questions carry a
  /// stable id, so machine quiz items are tracked by topic alone.
  void _enqueueForReview() {
    if (!_isCourse) return;
    context.services.review.enqueueWrongAnswer(
      _step.question!.id,
      courseId: _courseId,
    );
  }

  String get _topicOfStep =>
      _step.kind == StepKind.question ? _step.question!.topic : machineCourseId;

  bool get _canContinue =>
      !widget.guided ||
      (_step.kind != StepKind.synthesis && _step.kind != StepKind.practice) ||
      _synthesis.text.trim().isNotEmpty;

  Future<void> _next() async {
    if (!_canContinue || (_step.graded && !_checked)) return;
    if (_isLast || _hearts <= 0) {
      await _finish();
      return;
    }
    setState(() {
      _stepIndex++;
      _synthesis.clear();
      _checked = false;
      _wasCorrect = false;
      _quizSelected = null;
      _shake = false;
    });
  }

  /// Stars follow accuracy, but a run that burned its last heart earns nothing.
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
    final stars = _starsFor(_gradedTotal == 0 ? 1.0 : _correct / _gradedTotal);
    final services = context.services;
    final before = Set<String>.of(services.achievements.unlocked);
    final awarded = await services.progress.recordLevelResult(
      courseId: _courseId,
      levelIndex: _levelIndex,
      stars: stars,
      rawXp: _rawXp,
    );
    services.streak.recordActivity();
    final badges = await _newlyUnlockedBadges(services, before);
    if (!mounted) return;
    setState(() {
      _finished = true;
      _stars = stars;
      _awardedXp = awarded;
      _badges = badges;
    });
    if (stars > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ConfettiBurst.celebrate(context);
      });
    }
  }

  /// Achievements are diffed against the ids held before the run, so only badges
  /// earned by this attempt are celebrated on the result screen.
  Future<List<Achievement>> _newlyUnlockedBadges(
    AppServices services,
    Set<String> before,
  ) async {
    await services.evaluateAchievements();
    final newIds = services.achievements.unlocked.difference(before);
    final badges = services.achievements.all
        .where((badge) => newIds.contains(badge.id))
        .toList();
    services.sound.levelComplete();
    return badges;
  }

  void _restart() => setState(() {
    _steps = _buildSteps();
    _stepIndex = 0;
    _restarts++;
    _hearts = _maxHearts;
    _correct = 0;
    _combo = 0;
    _rawXp = 0;
    _checked = false;
    _wasCorrect = false;
    _quizSelected = null;
    _shake = false;
    _finished = false;
    _finishing = false;
    _stars = 0;
    _awardedXp = 0;
    _badges = const [];
    _synthesis.clear();
  });

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (_isLocked) return ChallengeLockedView(ar: s.isArabic);
    return Theme(
      data: buildDesktopTheme(),
      child: Scaffold(
        body: SafeArea(
          child: _finished ? _resultView() : _playView(s.isArabic),
        ),
      ),
    );
  }

  /// The guided path only opens a stage once every earlier level has a star, so a
  /// direct route here (an old deep link, for instance) is refused rather than
  /// silently played out of order.
  bool get _isLocked =>
      widget.guided &&
      !isGuidedLevelUnlocked(context.services, _courseId, _levelIndex);

  Widget _playView(bool ar) => ChallengePlayView(
    ar: ar,
    title: _title(ar),
    combo: _combo,
    steps: _steps,
    stepIndex: _stepIndex,
    stage: _step.stage,
    shake: _shake,
    stepBody: _stepBody(ar),
    bottomBar: _bottomBar(ar),
    onClose: () => Navigator.pop(context),
  );

  /// The body widget for the current step, wired to whichever answer state and
  /// callbacks that step type drives.
  Widget _stepBody(bool ar) => ChallengeStepBody(
    step: _step,
    ar: ar,
    viewKey: _viewKey,
    seed: _stepIndex + _restarts * 100,
    checked: _checked,
    quizSelected: _quizSelected,
    onQuizSelect: (i) => setState(() => _quizSelected = i),
    synthesis: _synthesis,
    onSynthesisChanged: () => setState(() {}),
    onQuestionChanged: () => setState(() {}),
    title: _title(ar),
    courseName: widget.course?.name,
    guided: widget.guided,
    isCourse: _isCourse,
    level: _isCourse ? widget.course!.levels[widget.levelIndex] : null,
    machineLesson: widget.machineLesson,
  );

  /// The footer that reveals the verdict and drives check → next → finish.
  Widget _bottomBar(bool ar) => ChallengeBottomBar(
    step: _step,
    ar: ar,
    checked: _checked,
    wasCorrect: _wasCorrect,
    canCheck: _canCheck,
    canContinue: _canContinue,
    isLast: _isLast,
    onNext: () {
      _next();
    },
    onCheck: _check,
  );

  /// The run summary shown after [_finish].
  Widget _resultView() => ChallengeResultView(
    stars: _stars,
    correct: _correct,
    gradedTotal: _gradedTotal,
    awardedXp: _awardedXp,
    hearts: _hearts,
    badges: _badges,
    hasNext: _hasNext,
    onNextLevel: _openNextLevel,
    onRestart: _restart,
  );

  /// A failed stage never unlocks the next one, so the learner has to replay it.
  bool get _hasNext =>
      _stars >= 1 &&
      (_isCourse
          ? widget.levelIndex + 1 < widget.course!.levels.length
          : widget.machineIndex + 1 < machineLessons.length);

  /// Replaces this screen so the back gesture does not return to a finished run.
  void _openNextLevel() => Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) => _isCourse
          ? ChallengeView(
              course: widget.course,
              levelIndex: widget.levelIndex + 1,
              guided: widget.guided,
            )
          : ChallengeView(
              machineLesson: machineLessons[widget.machineIndex + 1],
              machineIndex: widget.machineIndex + 1,
              guided: widget.guided,
            ),
    ),
  );
}
