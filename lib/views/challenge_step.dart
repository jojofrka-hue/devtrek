import '../machine_structure/machine_lessons.dart';
import '../models/question.dart';
import 'devtrek_track.dart';

/// Which kind of panel a challenge step renders.
enum StepKind { question, quiz, concepts, synthesis, lessonIntro, practice }

/// One stage of a guided challenge.
///
/// A challenge is a flat list of these: course levels contribute their questions,
/// machine lessons contribute their glossary and quiz items, and both end with an
/// open-ended creation step. Only [StepKind.question] and [StepKind.quiz] are
/// graded, so the creation step can never cost a heart.
class ChallengeStep {
  const ChallengeStep({
    required this.stage,
    required this.kind,
    this.question,
    this.quiz,
    this.terms,
  });

  final BloomStage stage;
  final StepKind kind;
  final Question? question;
  final MachineQuiz? quiz;
  final List<MachineTerm>? terms;

  bool get graded => kind == StepKind.question || kind == StepKind.quiz;

  /// Course steps: every question under its own Bloom stage, and — in the guided
  /// path only — a reading step up front plus an open task for any stage that the
  /// level's questions cannot cover.
  static List<ChallengeStep> course({
    required List<Question> questions,
    required bool guided,
  }) {
    final steps = <ChallengeStep>[
      if (guided)
        const ChallengeStep(
          stage: BloomStage.understanding,
          kind: StepKind.lessonIntro,
        ),
    ];
    for (final stage in BloomStage.values) {
      steps.addAll(
        questions
            .where((question) => stageOfQuestion(question) == stage)
            .map(
              (question) => ChallengeStep(
                stage: stage,
                kind: StepKind.question,
                question: question,
              ),
            ),
      );
      if (!guided) continue;
      // An application stage with no question falls back to a "trace it yourself"
      // task, so the guided path never skips a stage.
      if (stage == BloomStage.application && !_hasStage(steps, stage)) {
        steps.add(
          const ChallengeStep(
            stage: BloomStage.application,
            kind: StepKind.practice,
          ),
        );
      }
      if (stage == BloomStage.creation) {
        steps.add(
          const ChallengeStep(
            stage: BloomStage.creation,
            kind: StepKind.synthesis,
          ),
        );
      }
    }
    return steps;
  }

  /// Machine lesson steps: glossary, then one quiz item per question, then the
  /// synthesis task. A lesson with no terms starts straight at the quiz.
  static List<ChallengeStep> machine({
    required MachineLesson lesson,
    required bool guided,
  }) => [
    if (guided || lesson.terms.isNotEmpty)
      ChallengeStep(
        stage: BloomStage.understanding,
        kind: StepKind.concepts,
        terms: lesson.terms,
      ),
    for (final quiz in lesson.quiz)
      ChallengeStep(
        stage: BloomStage.application,
        kind: StepKind.quiz,
        quiz: quiz,
      ),
    const ChallengeStep(stage: BloomStage.creation, kind: StepKind.synthesis),
  ];

  static bool _hasStage(List<ChallengeStep> steps, BloomStage stage) =>
      steps.any((step) => step.stage == stage);
}
