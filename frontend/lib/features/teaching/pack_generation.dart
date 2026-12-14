import '../assessment/assessment_models.dart';
import '../assessment/curriculum_catalog.dart';
import '../assessment/question_generation.dart';
import 'cloud_transport.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'pack_cycle.dart';

typedef PackGenerator =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> request);
Future<Map<String, dynamic>> generateTeachingPack(
  TeachingStore store,
  Map<String, dynamic> request,
) async {
  final transport = CloudTransport(store.scope);
  try {
    return await transport.request('/generate-teaching-pack/', body: request);
  } finally {
    transport.client.close();
  }
}

Map<String, dynamic> packGenerationRequest(
  TeachingStore store,
  TeachingTarget target,
  List<String> skills,
  String language,
  int duration, {
  String purpose = 'lesson',
  String part = 'all',
  TeachingPack? previous,
  String? sourceAssessmentId,
  String? teacherRequest,
}) {
  final classroom = store.classById(target.classId)!;
  final group = store.groups
      .where((g) => g.id == target.groupId && g.classId == target.classId)
      .firstOrNull;
  final pupils = classroom.pupils
      .where((p) => group == null || group.pupilIds.contains(p.id))
      .toList();
  final context = ClassAssessment(
    id: 'context',
    classId: classroom.id,
    name: '',
    maximum: '1',
    pupils: pupils,
    settings: classroom.settings ?? store.settings,
    createdAt: DateTime.now(),
    skillIds: skills,
  );
  var needs = generationNeeds(store, context);
  if (sourceAssessmentId != null) {
    final source = store.assessments
        .where((a) => a.id == sourceAssessmentId && a.classId == target.classId)
        .firstOrNull;
    needs = [];
    if (source != null) {
      for (final skill in skills) {
        final members = <String>{}, notes = <String>{};
        for (final pupil in pupils) {
          final result = source.result(pupil.id);
          for (final need in result.needs.where((n) => n.skillId == skill)) {
            if (need.origin == 'scan' &&
                (result.stage != ScanStage.reviewed ||
                    result.reviewedAt == null)) {
              continue;
            }
            members.add(pupil.id);
            notes.add(
              anonymiseGenerationText(store, need.note).substring(
                0,
                anonymiseGenerationText(store, need.note).length.clamp(0, 500),
              ),
            );
          }
        }
        if (members.isNotEmpty) {
          needs.add({
            'skillId': skill,
            'pupilCount': members.length,
            'notes': notes.take(3).toList(),
          });
        }
      }
    }
  }
  return {
    'year': 6,
    'teacherRequest': anonymiseGenerationText(
      store,
      teacherRequest ?? previous?.module['teacherRequest'] as String? ?? '',
    ),
    'language': language,
    'duration': duration,
    'pupilCount': pupils.length,
    'skillIds': skills,
    'purpose': purpose,
    'part': part,
    'needs': needs,
    'previousQuestions': previous == null
        ? <String>[]
        : [
            for (final c in packComponents(previous))
              for (final q in c['questions'] as List)
                anonymiseGenerationText(store, q['prompt'] as String),
          ].take(30).toList(),
  };
}

String teachingPackPrompt(
  TeachingStore store,
  TeachingTarget? target,
  List<String> skills,
  String language,
  int duration,
  String request,
) {
  final c = store.classById(target?.classId ?? '');
  final group = store.groups.where((g) => g.id == target?.groupId).firstOrNull;
  final objectives = skills
      .map((s) => curriculumSkill(s)!.label(language))
      .join('\n');
  return 'Create a visual Malaysian Year 6 Mathematics teaching pack in ${language == 'ms' ? 'Bahasa Melayu' : 'English'} for ${group?.pupilIds.length ?? c?.pupils.length ?? 30} pupils and a $duration-minute lesson.\n'
      'Learning standards from the TeachVision Year 6 catalogue:\n${objectives.isEmpty ? '[Paste the selected Year 6 learning standards here]' : objectives}\n'
      'Include a lesson plan with timed activities, an optional diagnostic quiz, concise teaching notes, slide outlines, two worked examples, a practice worksheet, an assessment with answer scheme, and fresh reassessment questions on the same skills.\n'
      'Use fraction bars, number lines, comparison models or labelled diagrams suited to the topic. Show one idea per visual, keep text brief and leave room for pupils to write. Show step-by-step worked solutions and check every numerical answer.\n'
      'Suggest targeted support for recorded misconceptions and enrichment for pupils with teacher-confirmed mastery. Do not invent pupil evidence, official curriculum objectives or TP levels. Keep mastery subject to teacher review.\n'
      'Teacher request: ${request.trim().isEmpty ? 'Use clear visual explanations, guided practice and short independent checks.' : request.trim()}';
}
