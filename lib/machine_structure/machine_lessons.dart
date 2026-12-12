import 'machine_lesson.dart';
import 'machine_lessons_data.dart';
import 'machine_lessons_processor.dart';

export 'machine_lesson.dart';

/// Every Structure Machine lesson, in the order the track teaches them.
///
/// The prose lives in one file per half of the machine and the shapes live in
/// `machine_lesson.dart`; this file only fixes the sequence, because level
/// locking and the machineIndex deep links both address a lesson by its position
/// here — reordering would change what a learner sees next.
const List<MachineLesson> machineLessons = [
  ...processorLessons,
  ...dataPathLessons,
];
