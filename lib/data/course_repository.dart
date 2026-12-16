import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/bug_task.dart';
import '../models/course.dart';
import '../models/level.dart';
import '../models/question.dart';

/// Loads courses and bug-hunt tasks from JSON assets so content can change
/// without touching the UI code.
class CourseRepository {
  CourseRepository._(this.courses, this.bugTasks, this.placementQuestions) {
    _buildIndexes();
  }

  final List<Course> courses;
  final List<BugTask> bugTasks;
  final List<Question> placementQuestions;

  final Map<String, Course> _coursesById = {};
  final Map<String, Level> _levelsById = {};
  final Map<String, Question> _questionsById = {};
  final Map<String, String> _courseIdByQuestion = {};

  static const indexAsset = 'assets/data/index.json';

  /// One pass over the nested content turns every later id lookup into a map
  /// read. It runs once at startup, so it is not the hot path -- the getters
  /// are. [Level] questions are indexed through [_indexLevel] so this body stays
  /// two levels deep even though the data is course > level > question.
  void _buildIndexes() {
    for (final course in courses) {
      _coursesById[course.id] = course;
      for (final level in course.levels) {
        _indexLevel(course, level);
      }
    }
    // Placement questions sit outside any course, so only the question index
    // sees them; `courseIdOfQuestion` correctly returns null for them.
    for (final question in placementQuestions) {
      _questionsById[question.id] = question;
    }
  }

  /// Records one level and all of its questions, tagging each question with its
  /// owning [course] so `courseIdOfQuestion` can resolve it later.
  void _indexLevel(Course course, Level level) {
    _levelsById[level.id] = level;
    for (final question in level.questions) {
      _questionsById[question.id] = question;
      _courseIdByQuestion[question.id] = course.id;
    }
  }

  factory CourseRepository.fromData({
    required List<Course> courses,
    List<BugTask> bugTasks = const [],
    List<Question> placementQuestions = const [],
  }) => CourseRepository._(courses, bugTasks, placementQuestions);

  static Future<CourseRepository> loadFromAssets({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final index = await _readJson(assets, indexAsset);

    final coursePaths = ((index['courses'] as List?) ?? const [])
        .cast<String>();
    final courses = <Course>[];
    for (final path in coursePaths) {
      courses.add(Course.fromJson(await _readJson(assets, path)));
    }

    final bugTasks = await _loadList(
      assets,
      index['bugHunts'] as String?,
      'tasks',
      BugTask.fromJson,
    );
    final placementQuestions = await _loadList(
      assets,
      index['placement'] as String?,
      'questions',
      Question.fromJson,
    );

    return CourseRepository._(courses, bugTasks, placementQuestions);
  }

  /// Reads a JSON list under [key] from [path] and parses every entry. The bug
  /// tasks and placement questions load the same way, so only the key and the
  /// per-entry parser differ.
  static Future<List<T>> _loadList<T>(
    AssetBundle assets,
    String? path,
    String key,
    T Function(Map<String, dynamic>) parse,
  ) async {
    if (path == null) return const [];
    final raw = await _readJson(assets, path);
    return [
      for (final entry in (raw[key] as List?) ?? const [])
        parse(entry as Map<String, dynamic>),
    ];
  }

  static Future<Map<String, dynamic>> _readJson(
    AssetBundle assets,
    String path,
  ) async => jsonDecode(await assets.loadString(path)) as Map<String, dynamic>;

  Course? courseById(String id) => _coursesById[id];

  Level? levelById(String id) => _levelsById[id];

  Question? questionById(String id) => _questionsById[id];

  String? courseIdOfQuestion(String questionId) =>
      _courseIdByQuestion[questionId];

  int get totalLevels =>
      courses.fold(0, (sum, course) => sum + course.levels.length);

  int get totalQuestions => _questionsById.length;
}
