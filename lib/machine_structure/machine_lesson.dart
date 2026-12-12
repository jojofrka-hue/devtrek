import 'package:flutter/material.dart';

/// One heading/body block of a lesson, with an optional code sample.
///
/// Both languages are stored side by side and picked at render time, which is
/// why the accessors below take an `arabic` flag instead of the strings being
/// exposed directly: a widget should never be able to show one language by
/// accident.
class MachineSection {
  const MachineSection({
    required this.headingEn,
    required this.headingAr,
    required this.bodyEn,
    required this.bodyAr,
    this.code,
  });

  final String headingEn;
  final String headingAr;
  final String bodyEn;
  final String bodyAr;
  final String? code;

  String heading(bool arabic) => arabic ? headingAr : headingEn;
  String body(bool arabic) => arabic ? bodyAr : bodyEn;
}

/// A glossary entry shown on the understanding step of a lesson.
class MachineTerm {
  const MachineTerm({
    required this.termEn,
    required this.termAr,
    required this.defEn,
    required this.defAr,
  });

  final String termEn;
  final String termAr;
  final String defEn;
  final String defAr;

  String term(bool arabic) => arabic ? termAr : termEn;
  String definition(bool arabic) => arabic ? defAr : defEn;
}

/// A single-choice question asked after the lesson prose.
///
/// [correctIndex] addresses both option lists by position, so the two lists have
/// to stay the same length and in the same order when translated.
class MachineQuiz {
  const MachineQuiz({
    required this.questionEn,
    required this.questionAr,
    required this.optionsEn,
    required this.optionsAr,
    required this.correctIndex,
    required this.explanationEn,
    required this.explanationAr,
  });

  final String questionEn;
  final String questionAr;
  final List<String> optionsEn;
  final List<String> optionsAr;
  final int correctIndex;
  final String explanationEn;
  final String explanationAr;

  String question(bool arabic) => arabic ? questionAr : questionEn;
  List<String> options(bool arabic) => arabic ? optionsAr : optionsEn;
  String explanation(bool arabic) => arabic ? explanationAr : explanationEn;
}

/// One lesson of the Structure Machine track, shown as a guided challenge.
///
/// [id] is a stable slug that also makes a lesson findable by the track's search
/// box; unlike a course level, a machine lesson's saved progress comes from its
/// position in `machineLessons`, not from this field.
class MachineLesson {
  const MachineLesson({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.summaryEn,
    required this.summaryAr,
    required this.icon,
    required this.sections,
    required this.terms,
    required this.quiz,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String summaryEn;
  final String summaryAr;
  final IconData icon;
  final List<MachineSection> sections;
  final List<MachineTerm> terms;
  final List<MachineQuiz> quiz;

  String title(bool arabic) => arabic ? titleAr : titleEn;
  String summary(bool arabic) => arabic ? summaryAr : summaryEn;
}
