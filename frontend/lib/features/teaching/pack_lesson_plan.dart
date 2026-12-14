import 'dart:math' as math;
import 'teaching_models.dart';

const lessonStageKeys = [
  'warmUp',
  'learn',
  'guided',
  'partner',
  'practice',
  'assessment',
  'exit',
];
const lessonStageWeights = [5, 10, 10, 12, 13, 7, 3];
List<int> lessonMinutes(TeachingPack pack) {
  final duration = (pack.module['duration'] as num? ?? 60).toInt();
  final minutes = [
    for (final weight in lessonStageWeights)
      math.max(1, (weight * duration / 60).floor()),
  ];
  for (var i = 0; minutes.reduce((a, b) => a + b) < duration; i++) {
    minutes[i % minutes.length]++;
  }
  return minutes;
}

Map<String, dynamic> lessonCycle(TeachingPack pack) =>
    Map<String, dynamic>.from(
      (pack.module['reader'] as Map?)?['lessonCycle'] as Map? ?? {},
    );
List<Map<String, dynamic>> lessonExtraQuestions(TeachingPack pack) {
  final cycle = lessonCycle(pack);
  return [
    for (final key in ['quickChecks', 'guidedChecks', 'extraPractice'])
      for (final q in cycle[key] as List? ?? [])
        Map<String, dynamic>.from(q as Map),
    for (final q in (cycle['partner'] as Map?)?['checks'] as List? ?? [])
      Map<String, dynamic>.from(q as Map),
    for (final key in ['exitCheck', 'challenge'])
      if (cycle[key] is Map) Map<String, dynamic>.from(cycle[key] as Map),
  ];
}
