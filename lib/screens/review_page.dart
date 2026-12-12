import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/achievement.dart';
import '../models/question.dart';
import '../models/review_card.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import '../widgets/question_view.dart';

/// Leitner review session that replays only the cards whose interval is due.
///
/// The queue is snapshotted when the page opens, so re-scheduling a card while
/// answering it cannot reshuffle what is still on screen; [ReviewPage] shows an
/// empty state instead of a half-built session when nothing is due.
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final GlobalKey<QuestionViewState> _viewKey = GlobalKey<QuestionViewState>();

  List<ReviewCard> _queue = [];
  int _index = 0;
  int _seed = 0;
  int _reviewed = 0;
  int _correct = 0;
  bool _loaded = false;
  bool _checked = false;
  bool _wasCorrect = false;
  bool _finished = false;
  bool _finishing = false;
  bool _startedWithCards = false;
  List<Achievement> _badges = const [];

  ReviewCard get _card => _queue[_index];

  Question? get _question =>
      context.services.repository.questionById(_card.questionId);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _loadQueue();
  }

  /// Cards whose question is no longer in the bank are dropped: review state is
  /// persisted separately from the content, so a card can outlive its question.
  void _loadQueue() {
    final services = context.services;
    _queue = services.review
        .due()
        .where(
          (card) => services.repository.questionById(card.questionId) != null,
        )
        .toList();
    _startedWithCards = _queue.isNotEmpty;
    _finished = _queue.isEmpty;
  }

  void _check() {
    final view = _viewKey.currentState;
    final question = _question;
    if (view == null || question == null || !view.canCheck) return;

    final correct = view.evaluate();
    final services = context.services;
    services.review.scheduleReview(
      questionId: question.id,
      correct: correct,
      courseId: _card.courseId,
    );
    services.progress.recordAnswer(question.topic, correct);
    if (correct) {
      services.sound.correct();
    } else {
      services.sound.wrong();
    }

    setState(() {
      _checked = true;
      _wasCorrect = correct;
      _reviewed++;
      if (correct) _correct++;
    });
  }

  Future<void> _next() async {
    if (!_checked) return;
    if (_index + 1 >= _queue.length) {
      await _complete();
      return;
    }
    setState(() {
      _index++;
      _seed++;
      _checked = false;
      _wasCorrect = false;
    });
  }

  Future<void> _complete() async {
    if (_finishing) return;
    _finishing = true;
    final services = context.services;
    final before = Set<String>.of(services.achievements.unlocked);

    services.streak.recordActivity();
    await services.evaluateAchievements();

    final newIds = services.achievements.unlocked.difference(before);
    final badges = services.achievements.all
        .where((badge) => newIds.contains(badge.id))
        .toList();

    if (!mounted) return;
    setState(() {
      _finished = true;
      _badges = badges;
    });
  }

  void _restart() {
    setState(() {
      _loadQueue();
      _index = 0;
      _seed++;
      _reviewed = 0;
      _correct = 0;
      _checked = false;
      _wasCorrect = false;
      _finishing = false;
      _badges = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final s = context.s;
    return Scaffold(
      backgroundColor: palette.sidebar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: _finished ? _buildDone(s) : _buildReview(s),
          ),
        ),
      ),
    );
  }

  Widget _buildReview(AppStrings s) {
    final question = _question;
    if (question == null) {
      return Center(child: Text(s.t('reviewEmpty')));
    }

    return Column(
      children: [
        _topBar(s),
        _progressBar(),
        const SizedBox(height: 4),
        _questionPane(s, question),
        _bottomBar(s, question),
      ],
    );
  }

  Widget _topBar(AppStrings s) {
    final palette = desktopPalette(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: palette.subtle),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              s.t('reviewTitle'),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
          ),
          Text(
            '${_index + 1} / ${_queue.length}',
            style: TextStyle(
              color: palette.subtle,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressBar() {
    final palette = desktopPalette(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: _queue.isEmpty ? 0 : _index / _queue.length,
          minHeight: 8,
          backgroundColor: palette.track,
          color: purple,
        ),
      ),
    );
  }

  Widget _questionPane(AppStrings s, Question question) {
    return Expanded(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${s.t('reviewTitle').toUpperCase()}  •  '
              '${s.t('boxLabel')} ${_card.box}',
              style: const TextStyle(
                color: purple,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 10),
            QuestionView(
              key: _viewKey,
              question: question,
              arabic: s.isArabic,
              seed: _seed,
              onChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(AppStrings s, Question question) {
    final palette = desktopPalette(context);
    final explanation = question.explanationFor(s.isArabic);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _resultTint(palette),
        border: Border(top: BorderSide(color: palette.cardBorder)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_checked) ...[
                ..._verdict(s, question),
                const SizedBox(height: 8),
                if (explanation.isNotEmpty)
                  _explanationCard(explanation, palette),
                const SizedBox(height: 12),
              ],
              BigButton(
                label: _checked ? s.t('next') : s.t('check'),
                onPressed: _checked ? _next : _checkIfReady,
                color: _checked && !_wasCorrect ? red : green,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The bar turns the result colour once the answer is checked, so the verdict
  /// is legible from the button alone without reading the text.
  Color _resultTint(DesktopPalette palette) {
    if (!_checked) return palette.card;
    return Color.alphaBlend(
      (_wasCorrect ? green : red).withValues(alpha: 0.15),
      palette.card,
    );
  }

  /// Returned as a list so the texts stay direct children of the outer column —
  /// nesting them in a `Column` of their own would change how they wrap.
  List<Widget> _verdict(AppStrings s, Question question) => [
    Text(
      _wasCorrect ? s.t('correctExclaim') : s.t('correctAnswerLabel'),
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: _wasCorrect ? green : red,
      ),
    ),
    if (!_wasCorrect)
      Text(
        question.correctAnswerText(),
        style: const TextStyle(
          fontSize: 14.5,
          color: red,
          fontFamily: 'monospace',
          height: 1.4,
        ),
      ),
  ];

  Widget _explanationCard(String explanation, DesktopPalette palette) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Text(
        explanation,
        style: const TextStyle(fontSize: 14.5, height: 1.45),
      ),
    );
  }

  /// Checking stays disabled until the question view has a complete answer,
  /// which it owns because every question type answers differently.
  VoidCallback? get _checkIfReady =>
      (_viewKey.currentState?.canCheck ?? false) ? _check : null;

  Widget _buildDone(AppStrings s) {
    final palette = desktopPalette(context);
    final nextDue = context.services.review.nextDueDate;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _startedWithCards ? Icons.task_alt : Icons.nights_stay,
            size: 82,
            color: _startedWithCards ? green : Colors.indigo,
          ),
          const SizedBox(height: 12),
          Text(
            _startedWithCards ? s.t('reviewComplete') : s.t('reviewEmpty'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          if (_startedWithCards) ..._scoreLine(s),
          if (nextDue != null) ..._nextDueLine(s, palette, nextDue),
          if (_badges.isNotEmpty) ..._badgeChips(s, palette),
          const SizedBox(height: 22),
          BigButton(label: s.t('reviewAgain'), onPressed: _restart),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                s.t('back'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _scoreLine(AppStrings s) => [
    const SizedBox(height: 8),
    Text(
      '${s.t('scoreLabel')}: $_correct / $_reviewed',
      style: const TextStyle(fontSize: 18),
    ),
  ];

  /// Hand-formatted YYYY-MM-DD: the app avoids a date formatter so the locale
  /// cannot reorder a date the user reads as a schedule.
  List<Widget> _nextDueLine(
    AppStrings s,
    DesktopPalette palette,
    DateTime due,
  ) {
    final month = due.month.toString().padLeft(2, '0');
    final day = due.day.toString().padLeft(2, '0');
    return [
      const SizedBox(height: 10),
      Text(
        '${s.t('reviewNextDue')}: ${due.year}-$month-$day',
        style: TextStyle(color: palette.subtle),
      ),
    ];
  }

  List<Widget> _badgeChips(AppStrings s, DesktopPalette palette) => [
    const SizedBox(height: 14),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final badge in _badges)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                amber.withValues(alpha: 0.15),
                palette.card,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${badge.icon} ${badge.titleFor(s.isArabic)}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    ),
  ];
}
