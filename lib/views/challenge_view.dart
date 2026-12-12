import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../machine_structure/machine_lessons.dart';
import '../models/achievement.dart';
import '../models/course.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/question_view.dart';
import 'challenge_step.dart';
import 'challenge_widgets.dart';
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
    if (_isLocked) return _lockedScreen(s.isArabic);
    return Theme(
      data: buildDesktopTheme(),
      child: Scaffold(
        body: SafeArea(
          child: _finished ? _buildResult() : _buildChallenge(s.isArabic),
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

  Widget _lockedScreen(bool ar) => Scaffold(
    appBar: AppBar(title: Text(ar ? 'مستوى مقفل' : 'Locked level')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          ar
              ? 'اجتز المستويات السابقة أولاً.'
              : 'Pass the earlier levels first.',
        ),
      ),
    ),
  );

  Widget _buildChallenge(bool ar) {
    final palette = desktopPalette(context);
    final stage = _step.stage;
    return Column(
      children: [
        _challengeHeader(ar, palette),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AnimatedBar(
            value: _steps.isEmpty ? 0 : (_stepIndex + 1) / _steps.length,
            color: green,
            background: palette.track,
            height: 7,
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: StageStepper(
            current: stage,
            steps: _steps,
            stepIndex: _stepIndex,
          ),
        ),
        const SizedBox(height: 12),
        _stageCaption(ar, stage),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Shake(trigger: _shake, child: _buildStep(ar)),
          ),
        ),
        _bottomBar(ar),
      ],
    );
  }

  Widget _challengeHeader(bool ar, DesktopPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 18, 6),
      child: Row(
        children: [
          IconButton(
            tooltip: ar ? 'إغلاق' : 'Close',
            icon: Icon(Icons.close_rounded, color: palette.subtle),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              _title(ar),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          // The streak only appears once it is worth showing: two in a row.
          if (_combo >= 2) ...[
            const Icon(Icons.local_fire_department, color: amber, size: 20),
            Text(
              '$_combo',
              style: const TextStyle(color: amber, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Widget _stageCaption(bool ar, BloomStage stage) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      children: [
        Icon(stage.icon, size: 16, color: stage.color),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            '${stage.fullLabel(ar)} — ${stage.description(ar)}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: stage.color,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _paper(Widget child) {
    final palette = desktopPalette(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.cardBorder, width: 1.5),
      ),
      child: child,
    );
  }

  Widget _buildStep(bool ar) {
    switch (_step.kind) {
      case StepKind.question:
        return _paper(
          QuestionView(
            key: _viewKey,
            question: _step.question!,
            arabic: ar,
            seed: _stepIndex + _restarts * 100,
            onChanged: () => setState(() {}),
          ),
        );
      case StepKind.quiz:
        return _paper(_buildQuiz(ar));
      case StepKind.concepts:
        return _paper(_buildConcepts(ar));
      case StepKind.synthesis:
      case StepKind.practice:
        return _paper(_buildSynthesis(ar));
      case StepKind.lessonIntro:
        return _paper(_buildLessonIntro(ar));
    }
  }

  Widget _buildLessonIntro(bool ar) {
    final level = widget.course!.levels[widget.levelIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ar ? 'شرح الدرس' : 'Lesson explanation',
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Text(
          level.introFor(ar),
          style: const TextStyle(fontSize: 16, height: 1.6),
        ),
        const SizedBox(height: 16),
        for (final point in level.keyPointsFor(ar)) _keyPoint(point),
      ],
    );
  }

  Widget _keyPoint(String point) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle_outline_rounded, size: 19, color: blue),
        const SizedBox(width: 10),
        Expanded(
          child: Text(point, style: const TextStyle(fontSize: 15, height: 1.5)),
        ),
      ],
    ),
  );

  Widget _buildConcepts(bool ar) {
    final terms = _step.terms!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ar ? 'المفاهيم الأساسية' : 'Key concepts',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          ar ? 'اقرأ هذه المفاهيم جيداً ثم تابع إلى مرحلة التطبيق.' : 'Read these concepts carefully, then continue to the application stage.',
          style: TextStyle(
            fontSize: 13.5,
            color: desktopPalette(context).subtle,
          ),
        ),
        const SizedBox(height: 14),
        ..._lessonSections(ar),
        for (final term in terms)
          ConceptCard(term: term.term(ar), definition: term.definition(ar)),
      ],
    );
  }

  /// The guided machine path reads the lesson prose before the glossary; the
  /// unguided path and course steps go straight to the terms.
  List<Widget> _lessonSections(bool ar) {
    if (!widget.guided) return const [];
    final lesson = widget.machineLesson!;
    return [
      Text(
        lesson.summary(ar),
        style: const TextStyle(fontSize: 15, height: 1.5),
      ),
      const SizedBox(height: 12),
      for (final section in lesson.sections) ...[
        Text(
          section.heading(ar),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          section.body(ar),
          style: const TextStyle(fontSize: 15, height: 1.6),
        ),
        if (section.code != null) ...[
          const SizedBox(height: 8),
          codeBox(section.code!),
        ],
        const SizedBox(height: 18),
      ],
    ];
  }

  Widget _buildQuiz(bool ar) {
    final quiz = _step.quiz!;
    final options = quiz.options(ar);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          quiz.question(ar),
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < options.length; i++)
          QuizOptionTile(
            text: options[i],
            selected: _quizSelected == i,
            revealed: _checked,
            isAnswer: i == quiz.correctIndex,
            onTap: _checked ? null : () => setState(() => _quizSelected = i),
          ),
      ],
    );
  }

  Widget _buildSynthesis(bool ar) {
    final practice = _step.kind == StepKind.practice;
    final courseWriting = widget.guided && _isCourse;
    final heading = practice
        ? (ar ? 'طبّق الفكرة خطوة بخطوة' : 'Apply the idea step by step')
        : courseWriting
        ? (ar ? 'اكتب مثالاً من إنشائك' : 'Create your own example')
        : (ar ? 'لخّص ما تعلمته' : 'Synthesize what you learned');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, color: purple, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                heading,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          practice
              ? (ar
                    ? 'اختر مثالاً على «${_title(ar)}». تتبّع خطواته، واكتب القيم أو المخرجات المتوقعة وفسّرها.'
                    : 'Choose an example of "${_title(ar)}". Trace its steps and explain the expected values or output.')
              : courseWriting
              ? (ar
                    ? 'اكتب مثالاً قصيراً بلغة ${widget.course!.name} يطبّق «${_title(ar)}»، ثم اذكر النتيجة المتوقعة.'
                    : 'Write a short ${widget.course!.name} example for "${_title(ar)}" and state its expected result.')
              : (ar
                    ? 'بكلماتك الخاصة: اشرح الفكرة الأساسية وكيف تعمل، مع مثال من إنشائك.'
                    : 'Explain the core idea in your own words and give your own example.'),
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: desktopPalette(context).subtle,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _synthesis,
          onChanged: (_) => setState(() {}),
          textDirection: courseWriting && !practice ? TextDirection.ltr : null,
          maxLines: 5,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            fontFamily: courseWriting && !practice ? 'monospace' : null,
          ),
          decoration: InputDecoration(
            hintText: ar ? 'اشرح هنا...' : 'Explain here...',
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: desktopPalette(context).sidebar,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          ar
              ? 'نشاط للمراجعة الذاتية؛ لا يتم تشغيل النص أو تقييمه آلياً. النجوم تعتمد على إجابات الاختبار.'
              : 'Self-review activity; this text is not executed or automatically graded. Stars depend on quiz answers.',
          style: TextStyle(fontSize: 12, color: desktopPalette(context).subtle),
        ),
      ],
    );
  }

  Widget _bottomBar(bool ar) {
    final palette = desktopPalette(context);
    final s = context.s;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.card,
        border: Border(top: BorderSide(color: palette.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [..._verdict(ar, s), _continueButton(palette)],
      ),
    );
  }

  /// Answer feedback, which only exists once a graded step has been checked.
  List<Widget> _verdict(bool ar, AppStrings s) {
    if (!_step.graded || !_checked) return const [];
    return [
      Text(
        _wasCorrect ? s.t('correctExclaim') : s.t('correctAnswerLabel'),
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: _wasCorrect ? green : red,
        ),
      ),
      if (!_wasCorrect) ...[
        const SizedBox(height: 4),
        Text(
          _correctAnswerText(ar),
          style: const TextStyle(
            fontSize: 14,
            color: red,
            fontFamily: 'monospace',
            height: 1.4,
          ),
        ),
      ],
      const SizedBox(height: 8),
      _explanation(ar),
      const SizedBox(height: 12),
    ];
  }

  /// A course question formats its own answer; a machine quiz only has options.
  String _correctAnswerText(bool ar) => _step.kind == StepKind.question
      ? _step.question!.correctAnswerText()
      : _step.quiz!.options(ar)[_step.quiz!.correctIndex];

  /// The single footer button walks a step through check → next → finish, and is
  /// the only place that decides which of those the user is being asked for.
  Widget _continueButton(DesktopPalette palette) {
    final action = _action(context.s);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: HoverScale(
        hoverScale: 1.01,
        glow: action.onPressed == null ? null : action.color,
        radius: 15,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: action.color,
            disabledBackgroundColor: palette.track,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          onPressed: action.onPressed,
          child: Text(
            action.label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  ({String label, Color color, VoidCallback? onPressed}) _action(AppStrings s) {
    final ar = s.isArabic;
    if (!_step.graded) {
      return (
        label: ar ? 'متابعة' : 'Continue',
        color: green,
        onPressed: _canContinue ? _next : null,
      );
    }
    if (!_checked) {
      return (
        label: s.t('check'),
        color: green,
        onPressed: _canCheck ? _check : null,
      );
    }
    return (
      label: _isLast ? (ar ? 'إنهاء' : 'Finish') : s.t('next'),
      color: _wasCorrect ? green : red,
      onPressed: _next,
    );
  }

  Widget _explanation(bool ar) {
    final text = _step.kind == StepKind.question
        ? _step.question!.explanationFor(ar)
        : _step.quiz!.explanation(ar);
    if (text.isEmpty) return const SizedBox.shrink();
    final palette = desktopPalette(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.sidebar,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.s.t('explanationLabel'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
              color: palette.subtle,
            ),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 14, height: 1.45)),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final s = context.s;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ..._resultHeadline(s),
              ..._resultStats(s),
              ..._resultActions(s),
            ],
          ),
        ),
      ),
    );
  }

  /// Trophy or broken heart, the run verdict and the raw accuracy.
  List<Widget> _resultHeadline(AppStrings s) {
    final won = _stars > 0;
    return [
      Icon(
        won ? Icons.emoji_events_rounded : Icons.heart_broken_rounded,
        size: 84,
        color: won ? amber : red,
      ),
      const SizedBox(height: 10),
      Text(
        _resultTitle(s, won),
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      starRow(_stars, size: 42),
      const SizedBox(height: 12),
      Text(
        '${s.t('scoreLabel')}: $_correct / $_gradedTotal',
        style: TextStyle(fontSize: 18, color: desktopPalette(context).subtle),
      ),
      const SizedBox(height: 20),
    ];
  }

  /// Three stars means the stage is mastered; a starless run only differs by
  /// whether the hearts ran out or the accuracy simply fell short.
  String _resultTitle(AppStrings s, bool won) {
    if (won) return s.t('levelComplete');
    if (_hearts <= 0) return s.t('outOfHearts');
    return s.isArabic
        ? 'حاول مجدداً لاجتياز المستوى'
        : 'Try again to pass this level';
  }

  List<Widget> _resultStats(AppStrings s) => [
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ResultStatCard(
          label: s.t('xpEarned'),
          value: '$_awardedXp',
          color: amber,
        ),
        const SizedBox(width: 14),
        ResultStatCard(label: s.t('hearts'), value: '$_hearts', color: red),
      ],
    ),
    if (_badges.isNotEmpty) ...[
      const SizedBox(height: 18),
      BadgeShelf(
        badges: _badges,
        newBadgeLabel: s.t('newBadge'),
        titleFor: (badge) => badge.titleFor(s.isArabic),
      ),
    ],
    const SizedBox(height: 24),
  ];

  List<Widget> _resultActions(AppStrings s) {
    final palette = desktopPalette(context);
    return [
      if (_hasNext) ...[
        ResultActionButton(
          label: s.t('nextLevel'),
          icon: Icons.arrow_forward_rounded,
          color: green,
          onPressed: _openNextLevel,
        ),
        const SizedBox(height: 10),
      ],
      ResultActionButton(
        label: s.t('practiceAgain'),
        icon: Icons.refresh_rounded,
        color: palette.cardBorder,
        onPressed: _restart,
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(
          s.t('backToLevels'),
          style: TextStyle(fontWeight: FontWeight.bold, color: palette.subtle),
        ),
      ),
    ];
  }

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
