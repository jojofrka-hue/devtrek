import 'package:flutter/material.dart';

import '../machine_structure/machine_lessons.dart';
import '../models/level.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import '../widgets/question_view.dart';
import 'challenge_step.dart';
import 'challenge_widgets.dart';

/// Renders the body of a single challenge step inside the paper card. Course
/// steps are questions; machine steps are concept lists, quizzes and a
/// synthesis prompt. Each renderer is fed the stateful values (the quiz
/// selection, the synthesis text, the answer reveal) and the callbacks that
/// mutate them, so the grading logic stays with the page State.
class ChallengePaper extends StatelessWidget {
  const ChallengePaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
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
}

class ChallengeStepBody extends StatelessWidget {
  const ChallengeStepBody({
    super.key,
    required this.step,
    required this.ar,
    required this.viewKey,
    required this.seed,
    required this.checked,
    required this.quizSelected,
    required this.onQuizSelect,
    required this.synthesis,
    required this.onSynthesisChanged,
    required this.onQuestionChanged,
    required this.title,
    required this.courseName,
    required this.guided,
    required this.isCourse,
    this.level,
    this.machineLesson,
  });

  final ChallengeStep step;
  final bool ar;
  final GlobalKey<QuestionViewState> viewKey;
  final int seed;
  final bool checked;
  final int? quizSelected;
  final ValueChanged<int> onQuizSelect;
  final TextEditingController synthesis;
  final VoidCallback onSynthesisChanged;
  final VoidCallback onQuestionChanged;
  final String title;
  final String? courseName;
  final bool guided;
  final bool isCourse;
  final Level? level;
  final MachineLesson? machineLesson;

  @override
  Widget build(BuildContext context) {
    switch (step.kind) {
      case StepKind.question:
        return ChallengePaper(
          child: QuestionView(
            key: viewKey,
            question: step.question!,
            arabic: ar,
            seed: seed,
            onChanged: onQuestionChanged,
          ),
        );
      case StepKind.quiz:
        return ChallengePaper(child: _quiz());
      case StepKind.concepts:
        return ChallengePaper(child: _concepts(context));
      case StepKind.synthesis:
      case StepKind.practice:
        return ChallengePaper(child: _synthesis(context));
      case StepKind.lessonIntro:
        return ChallengePaper(child: _lessonIntro());
    }
  }

  Widget _quiz() {
    final quiz = step.quiz!;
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
            selected: quizSelected == i,
            revealed: checked,
            isAnswer: i == quiz.correctIndex,
            onTap: checked ? null : () => onQuizSelect(i),
          ),
      ],
    );
  }

  Widget _concepts(BuildContext context) {
    final terms = step.terms!;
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
        ..._lessonSections(context),
        for (final term in terms)
          ConceptCard(term: term.term(ar), definition: term.definition(ar)),
      ],
    );
  }

  /// The guided machine path reads the lesson prose before the glossary; the
  /// unguided path and course steps go straight to the terms.
  List<Widget> _lessonSections(BuildContext context) {
    if (!guided) return const [];
    final lesson = machineLesson!;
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

  Widget _synthesis(BuildContext context) {
    final practice = step.kind == StepKind.practice;
    final courseWriting = guided && isCourse;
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
                    ? 'اختر مثالاً على «$title». تتبّع خطواته، واكتب القيم أو المخرجات المتوقعة وفسّرها.'
                    : 'Choose an example of "$title". Trace its steps and explain the expected values or output.')
              : courseWriting
              ? (ar
                    ? 'اكتب مثالاً قصيراً بلغة $courseName يطبّق «$title»، ثم اذكر النتيجة المتوقعة.'
                    : 'Write a short $courseName example for "$title" and state its expected result.')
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
          controller: synthesis,
          onChanged: (_) => onSynthesisChanged(),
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

  Widget _lessonIntro() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ar ? 'شرح الدرس' : 'Lesson explanation',
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Text(
          level!.introFor(ar),
          style: const TextStyle(fontSize: 16, height: 1.6),
        ),
        const SizedBox(height: 16),
        for (final point in level!.keyPointsFor(ar)) _keyPoint(point),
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
}
