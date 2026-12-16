import 'dart:convert';
import 'dart:io';

import 'package:coding_quest/models/bug_task.dart';
import 'package:coding_quest/models/course.dart';
import 'package:coding_quest/models/level.dart';
import 'package:coding_quest/models/question.dart';
import 'package:coding_quest/services/bug_validation.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// The objects listed under [field] of a parsed asset file.
///
/// Every asset file wraps its rows in a single named list, and reading it
/// without the two casts each time keeps the groups below to one line.
List<Map<String, dynamic>> _entries(Map<String, dynamic> raw, String field) =>
    ((raw[field] as List?) ?? const []).cast<Map<String, dynamic>>();

/// Every question in the shipped content, flattened once so the checks below
/// stay single loops instead of a course > level > question nest.
List<Question> _allQuestions(List<Course> courses) => [
  for (final course in courses)
    for (final level in course.levels) ...level.questions,
];

/// Type-specific invariants, dispatched per question so the caller keeps a flat
/// loop over an already-flattened question list.
void _checkQuestionBody(Question question) {
  if (question.type != QType.match) {
    expect(
      question.options.length,
      greaterThanOrEqualTo(2),
      reason: question.id,
    );
  }
  switch (question.type) {
    case QType.choice:
      expect(
        question.answer,
        inInclusiveRange(0, question.options.length - 1),
        reason: question.id,
      );
    case QType.order:
      break;
    case QType.match:
      expect(question.pairs, isNotEmpty, reason: question.id);
      for (final pair in question.pairs) {
        expect(pair.length, 2, reason: question.id);
        expect(pair[0], isNotEmpty, reason: question.id);
        expect(pair[1], isNotEmpty, reason: question.id);
      }
  }
}

/// Per-level content invariants, kept out of the course loop so each course
/// group reads as one line.
void _checkLevel(Level level) {
  expect(level.id, isNotEmpty);
  expect(level.questions, isNotEmpty, reason: level.id);
  expect(level.intro, isNotEmpty, reason: level.id);
  expect(level.introAr, isNotEmpty, reason: level.id);
  expect(level.keyPointsFor(false), isNotEmpty, reason: level.id);
  expect(level.keyPointsFor(true), isNotEmpty, reason: level.id);
}

void main() {
  // Read the asset index once: all three groups below resolve their files
  // through it, so a missing entry fails fast instead of three times.
  final index = _readJson('assets/data/index.json');

  group('course assets', () {
    final coursePaths = (index['courses'] as List).cast<String>();
    final courses = [
      for (final path in coursePaths) Course.fromJson(_readJson(path)),
    ];

    test('the index lists at least five courses', () {
      expect(coursePaths.length, greaterThanOrEqualTo(5));
      expect(courses.map((course) => course.id).toSet().length, courses.length);
    });

    test('every course and level carries content', () {
      for (final course in courses) {
        expect(course.levels, isNotEmpty, reason: course.id);
        for (final level in course.levels) {
          _checkLevel(level);
        }
      }
    });

    test('every question has a unique id and valid answer data', () {
      final questions = _allQuestions(courses);
      expect(questions.length, greaterThanOrEqualTo(100));
      expect(
        questions.map((question) => question.id).toSet().length,
        questions.length,
        reason: 'duplicate question id',
      );
      for (final question in questions) {
        expect(question.topic, isNotEmpty, reason: question.id);
        expect(question.prompt, isNotEmpty, reason: question.id);
        expect(question.promptAr, isNotEmpty, reason: question.id);
        expect(question.explanation, isNotEmpty, reason: question.id);
        expect(question.explanationAr, isNotEmpty, reason: question.id);
        _checkQuestionBody(question);
      }
    });
  });

  group('bug hunt assets', () {
    final tasks = _entries(_readJson(index['bugHunts'] as String), 'tasks');

    test('tasks have unique ids and bilingual prose', () {
      final ids = <String>{};
      for (final entry in tasks) {
        final task = BugTask.fromJson(entry);
        expect(ids.add(task.id), isTrue, reason: 'duplicate ${task.id}');
        expect(task.title, isNotEmpty, reason: task.id);
        expect(task.titleAr, isNotEmpty, reason: task.id);
        expect(task.hint, isNotEmpty, reason: task.id);
        expect(task.hintAr, isNotEmpty, reason: task.id);
      }
    });

    test('each reference solution satisfies its own checks', () {
      for (final entry in tasks) {
        final task = BugTask.fromJson(entry);
        expect(
          validateBugFix(task, task.solution).isSolved,
          isTrue,
          reason: task.id,
        );
      }
    });

    test('each broken program fails its own checks', () {
      for (final entry in tasks) {
        final task = BugTask.fromJson(entry);
        expect(
          validateBugFix(task, task.brokenCode).isSolved,
          isFalse,
          reason: task.id,
        );
      }
    });
  });

  group('placement assets', () {
    test('placement questions parse with answers and explanations', () {
      final questions = _entries(
        _readJson(index['placement'] as String),
        'questions',
      ).map(Question.fromJson).toList();

      expect(questions.length, greaterThanOrEqualTo(5));
      for (final question in questions) {
        expect(question.prompt, isNotEmpty, reason: question.id);
        expect(question.promptAr, isNotEmpty, reason: question.id);
        expect(question.explanation, isNotEmpty, reason: question.id);
        expect(
          question.answer,
          inInclusiveRange(0, question.options.length - 1),
          reason: question.id,
        );
      }
    });
  });
}
