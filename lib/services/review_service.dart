import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/course_repository.dart';
import '../models/review_card.dart';
import 'storage_service.dart';

/// Leitner boxes: a correct review promotes the card and pushes it further
/// into the future; a wrong answer sends it back to box 1.
class ReviewService extends ChangeNotifier {
  ReviewService(this._store, this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const Map<int, int> intervals = {1: 0, 2: 1, 3: 3, 4: 7, 5: 16};

  final KeyValueStore _store;
  final CourseRepository _repository;
  final DateTime Function() _clock;

  final Map<String, ReviewCard> _cards = {};

  Map<String, ReviewCard> get cards => Map.unmodifiable(_cards);

  int get cardCount => _cards.length;

  int get totalReviews =>
      _cards.values.fold(0, (sum, card) => sum + card.reviews);

  int get dueCount {
    // Counting directly avoids materialising and sorting the due list just to
    // learn its length, which the home screen reads on every rebuild.
    final today = _dateOnly(_clock());
    return _cards.values.where((card) => !card.due.isAfter(today)).length;
  }

  List<ReviewCard> due([DateTime? now]) {
    final today = _dateOnly(now ?? _clock());
    final list =
        _cards.values.where((card) => !card.due.isAfter(today)).toList()..sort((
          a,
          b,
        ) {
          // Oldest first; the box only breaks ties, so a card that has lapsed
          // further down the Leitner ladder still surfaces before fresher ones.
          final byDue = a.due.compareTo(b.due);
          return byDue != 0 ? byDue : a.box.compareTo(b.box);
        });
    return list;
  }

  DateTime? get nextDueDate {
    // A linear minimum is enough here; sorting every due date to read the first
    // would cost more than the handful of cards this queue ever holds.
    DateTime? earliest;
    for (final card in _cards.values) {
      if (earliest == null || card.due.isBefore(earliest)) earliest = card.due;
    }
    return earliest;
  }

  Future<void> load() async {
    final raw = _store.getString('review.cards');
    _cards.clear();
    if (raw == null || raw.isEmpty) {
      notifyListeners();
      return;
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      for (final entry in decoded) {
        final card = ReviewCard.fromJson(entry as Map<String, dynamic>);
        // Silently drop cards whose question is no longer in the content set:
        // reviewing a deleted question has nothing to render.
        if (_repository.questionById(card.questionId) != null) {
          _cards[card.questionId] = card;
        }
      }
    } catch (error) {
      debugPrint('Could not read review cards: $error');
    }
    notifyListeners();
  }

  Future<void> save() async {
    await _store.setString(
      'review.cards',
      jsonEncode(_cards.values.map((card) => card.toJson()).toList()),
    );
  }

  /// Records a wrong answer from a normal lesson: the question joins the
  /// review queue (or returns to box 1 if it was already there).
  Future<void> enqueueWrongAnswer(String questionId, {String? courseId}) async {
    final existing = _cards[questionId];
    _cards[questionId] = ReviewCard(
      questionId: questionId,
      courseId: _courseIdFor(questionId, existing, courseId),
      box: 1,
      due: _dateOnly(_clock()),
      reviews: existing?.reviews ?? 0,
      lapses: (existing?.lapses ?? 0) + 1,
    );
    notifyListeners();
    await save();
  }

  /// Applies the Leitner rule after a review answer.
  Future<ReviewCard> scheduleReview({
    required String questionId,
    required bool correct,
    String? courseId,
  }) async {
    final existing = _cards[questionId];
    // Box 5 is the ceiling: a card that keeps being answered correctly stays
    // there on the longest interval instead of drifting out of rotation.
    final nextBox = correct ? math.min(5, (existing?.box ?? 1) + 1) : 1;
    final today = _dateOnly(_clock());
    final card = ReviewCard(
      questionId: questionId,
      courseId: _courseIdFor(questionId, existing, courseId),
      box: nextBox,
      due: today.add(Duration(days: intervals[nextBox]!)),
      reviews: (existing?.reviews ?? 0) + 1,
      lapses: correct ? (existing?.lapses ?? 0) : (existing?.lapses ?? 0) + 1,
    );
    _cards[questionId] = card;
    notifyListeners();
    await save();
    return card;
  }

  Future<void> reset() async {
    _cards.clear();
    await _store.remove('review.cards');
    notifyListeners();
  }

  /// Explicit caller wins, then the stored card, then the course content. The
  /// empty string is a deliberate "uncategorised" marker rather than a miss.
  String _courseIdFor(
    String questionId,
    ReviewCard? existing,
    String? courseId,
  ) =>
      courseId ??
      existing?.courseId ??
      _repository.courseIdOfQuestion(questionId) ??
      '';

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
