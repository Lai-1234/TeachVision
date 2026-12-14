import 'dart:convert';
import 'teaching_models.dart';
import 'teaching_store.dart';
import '../assessment/assessment_models.dart';
import '../assessment/assessment_progress.dart';
import '../assessment/curriculum_catalog.dart';

const packParts = [
  'lessonPlan',
  'diagnostic',
  'notes',
  'slides',
  'examples',
  'practice',
  'assessment',
  'reassessment',
];

List<Map<String, dynamic>> packComponents(TeachingPack pack) =>
    (pack.module['components'] as List? ?? [])
        .map((c) => Map<String, dynamic>.from(c as Map))
        .toList();
Map<String, dynamic> packComponent(TeachingPack pack, String key) =>
    packComponents(pack).firstWhere((c) => c['key'] == key);
List<Map<String, dynamic>> componentQuestions(TeachingPack pack, String key) =>
    (packComponent(pack, key)['questions'] as List)
        .map((q) => Map<String, dynamic>.from(q as Map))
        .toList();

TeachingPack packFromDraft(
  Map<String, dynamic> draft, {
  required List<String> skills,
  required String language,
  required int duration,
  required TeachingTarget target,
  String purpose = 'lesson',
  String? parentId,
  String? sourceAssessmentId,
  String teacherRequest = '',
}) {
  final components = (draft['components'] as List)
      .map((c) => Map<String, dynamic>.from(c as Map))
      .toList();
  Map<String, dynamic> part(String key) =>
      components.firstWhere((c) => c['key'] == key);
  List<PracticeItem> questions(String key) => [
    for (final q in part(key)['questions'] as List)
      PracticeItem(
        q['prompt'] as String,
        q['answer'] as String,
        skillId: q['skillId'] as String,
      ),
  ];
  return TeachingPack(
    id: teachingId('ai-pack'),
    templateId: 'ai-cycle-v1',
    title: draft['title'] as String,
    topic: skills.map((s) => curriculumSkill(s)!.topicEn).toSet().join(' / '),
    difficulty: purpose,
    language: language == 'ms' ? 'Bahasa Melayu' : 'English',
    observation: '',
    explanation: part('notes')['body'] as String,
    example: part('examples')['body'] as String,
    teachingNotes: part('lessonPlan')['body'] as String,
    questions: questions('practice'),
    followUp: questions('reassessment'),
    updatedAt: DateTime.now(),
    skillIds: skills,
    sourceNote:
        'AI-generated draft. Curriculum objectives use the researched Year 6 catalogue. Teacher review required.',
    module: {
      'version': 1,
      'teacherRequest': teacherRequest,
      'components': components,
      'duration': duration,
      'classId': target.classId,
      'groupId': target.groupId,
      'purpose': purpose,
      'parentPackId': parentId,
      'sourceAssessmentId': sourceAssessmentId,
      'openedAt': DateTime.now().toIso8601String(),
    },
  );
}

ClassAssessment packAssessment(
  TeachingIntervention assignment,
  String part,
  SchoolSettings settings,
) {
  final questions = componentQuestions(assignment.pack, part);
  final id = part == 'reassessment'
      ? 'recheck-${assignment.id}'
      : 'pack-exam-${assignment.id}';
  return ClassAssessment(
    id: id,
    classId: assignment.classId!,
    name:
        '${assignment.pack.title} - ${part == 'reassessment' ? 'Reassessment' : 'Assessment'}',
    maximum: '${questions.fold<int>(0, (n, q) => n + (q['marks'] as int))}',
    pupils: assignment.pupils,
    settings: settings,
    createdAt: DateTime.now(),
    dueAt: DateTime.now().add(const Duration(days: 7)),
    setupComplete: true,
    setupStep: 2,
    setupFlowVersion: 2,
    skillIds: assignment.pack.skillIds,
    studyGroupId: assignment.groupId.isEmpty ? null : assignment.groupId,
    studyGroupName: assignment.groupId.isEmpty ? null : assignment.groupName,
    paperText: [
      for (var i = 0; i < questions.length; i++)
        '${i + 1}. ${questions[i]['prompt']} [${questions[i]['marks']} marks]',
    ].join('\n'),
    schemeText: [
      for (var i = 0; i < questions.length; i++)
        '${i + 1}. ${questions[i]['answer']} [${questions[i]['marks']} marks]',
    ].join('\n'),
  );
}

ClassAssessment? cycleAssessment(
  TeachingStore store,
  TeachingIntervention assignment, {
  bool initial = false,
}) {
  final id = !initial
      ? (assignment.cycle['reassessmentId'] ?? assignment.assessmentId)
      : assignment.assessmentId;
  return store.assessments.where((a) => a.id == id).firstOrNull;
}

String masteryFingerprint(ClassAssessment exam, String pupilId) => jsonEncode({
  'skills': exam.skillIds,
  'maximum': exam.maximum,
  'result': exam.result(pupilId).toJson(),
});
double? packPercent(ClassAssessment? exam, String pupilId) {
  if (exam == null || exam.band(pupilId) == ScoreBand.notAssessed) return null;
  return ExactMark.parse(exam.result(pupilId).marks!).value /
      ExactMark.parse(exam.maximum).value *
      100;
}

bool masteryConfirmed(
  TeachingIntervention assignment,
  ClassAssessment? exam,
  String pupilId,
) {
  if (exam == null) return false;
  final entry = (assignment.cycle['mastery'] as Map?)?[pupilId] as Map?;
  return entry != null &&
      entry['fingerprint'] == masteryFingerprint(exam, pupilId) &&
      entry['independent'] == true &&
      entry['resolved'] == true;
}

String packLearningState(
  TeachingIntervention assignment,
  ClassAssessment? exam,
  String pupilId,
) {
  final score = packPercent(exam, pupilId);
  if (score == null) return 'Not assessed';
  if (masteryConfirmed(assignment, exam, pupilId)) return 'Mastered';
  if (needsTeacherReview(exam!, pupilId)) return 'Review work';
  if (score < 50) return 'Needs support';
  if (score < 80) return 'Developing';
  return 'Mastery check';
}

Future<bool> recordPackMastery(
  TeachingStore store,
  String assignmentId,
  String pupilId, {
  required String expectedFingerprint,
  required String reason,
  required bool independent,
  required bool resolved,
}) {
  final assignment = store.interventions.firstWhere(
    (i) => i.id == assignmentId,
  );
  final exam = cycleAssessment(store, assignment);
  if (exam == null ||
      !assignment.pupils.any((p) => p.id == pupilId) ||
      (packPercent(exam, pupilId) ?? 0) < 80 ||
      needsTeacherReview(exam, pupilId) ||
      !independent ||
      !resolved ||
      reason.trim().isEmpty ||
      expectedFingerprint != masteryFingerprint(exam, pupilId)) {
    throw StateError(
      'Review current evidence and independent understanding before confirming mastery.',
    );
  }
  final entries = Map<String, dynamic>.from(
    assignment.cycle['mastery'] as Map? ?? {},
  );
  entries[pupilId] = {
    'independent': true,
    'resolved': true,
    'reason': reason.trim(),
    'at': DateTime.now().toIso8601String(),
    'fingerprint': expectedFingerprint,
    'teacherId': store.scope,
  };
  return store.savePackCycle(
    assignment.copyWith(cycle: {...assignment.cycle, 'mastery': entries}),
  );
}
