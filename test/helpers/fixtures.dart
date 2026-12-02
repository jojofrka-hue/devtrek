import 'package:coding_quest/data/course_repository.dart';
import 'package:coding_quest/models/course.dart';
import 'package:coding_quest/models/level.dart';
import 'package:coding_quest/models/question.dart';
import 'package:coding_quest/services/app_services.dart';

Question choiceQuestion({
  String id = 'q1',
  String topic = 'basics',
  int answer = 1,
}) => Question(
  id: id,
  type: QType.choice,
  topic: topic,
  prompt: 'Pick one',
  promptAr: 'اختر واحداً',
  options: const ['A', 'B', 'C'],
  answer: answer,
  pairs: const [],
  explanation: 'Because B is correct.',
  explanationAr: 'لأن B هي الصحيحة.',
);

Level buildLevel({
  String id = 'cpp-l1',
  List<Question>? questions,
}) => Level(
  id: id,
  title: 'Level 1',
  titleAr: 'المستوى الأول',
  subtitle: 'Basics',
  subtitleAr: 'الأساسيات',
  intro: 'Intro',
  introAr: 'مقدمة',
  keyPointsEn: const ['Point'],
  keyPointsAr: const ['نقطة'],
  questions: questions ?? [choiceQuestion()],
);

Course buildCourse({
  String id = 'cpp',
  List<Level>? levels,
}) => Course(
  id: id,
  name: 'C++',
  subtitle: 'Learn C++',
  subtitleAr: 'تعلّم C++',
  iconKey: 'code',
  colorHex: '1CB0F4',
  levels: levels ?? [buildLevel()],
);

CourseRepository buildRepository({
  List<Course>? courses,
}) => CourseRepository.fromData(courses: courses ?? [buildCourse()]);

/// Two-option question used by the shell and layout tests.
///
/// The three-option [choiceQuestion] overflows the narrow fake viewports those
/// tests pump, so they share this compact shape instead. Its `pairs` make the
/// same fixture reusable for match-type questions, and `answer: 0` matches the
/// tap-by-letter flows where "A" is the wrong pick.
Question shortQuestion(
  String id, {
  QType type = QType.choice,
  String topic = 'basics',
  String prompt = 'Pick one',
}) => Question(
  id: id,
  type: type,
  topic: topic,
  prompt: prompt,
  promptAr: 'اختر',
  options: const ['A', 'B'],
  answer: 0,
  pairs: const [
    ['a', 'b'],
  ],
  explanation: 'e',
  explanationAr: 'ش',
);

/// A level whose Arabic title defaults to [title], so an English-only assertion
/// matches in both locales. Tests that check Arabic-specific wording — such as
/// the guided level titles not repeating their difficulty — override it.
Level shortLevel(
  String id,
  String title,
  List<Question> questions, {
  String? titleAr,
}) => Level(
  id: id,
  title: title,
  titleAr: titleAr ?? title,
  subtitle: 'sub',
  subtitleAr: 'sub',
  intro: 'intro',
  introAr: 'intro',
  keyPointsEn: const ['point'],
  keyPointsAr: const ['نقطة'],
  questions: questions,
);

/// A course holding exactly [levels].
Course shortCourse(String id, String name, List<Level> levels) => Course(
  id: id,
  name: name,
  subtitle: 'Track course',
  subtitleAr: 'دورة',
  iconKey: 'code',
  colorHex: '7A5CFF',
  levels: levels,
);

/// Repository holding exactly [courses] — no asset loading, so the shell's
/// navigation order is fixed by the test.
CourseRepository shortRepository(List<Course> courses) =>
    CourseRepository.fromData(courses: courses);

/// Onboarding payload shared by every test that needs to reach the dashboard.
///
/// `placementScore: -1` means "never placed"; the profile treats it as absent
/// rather than as a zero score.
Future<void> onboard(AppServices services, {String name = 'Kamal'}) =>
    services.profile.completeOnboarding(
      name: name,
      experience: '',
      goal: '',
      favoriteCourse: 'c',
      placementScore: -1,
    );
