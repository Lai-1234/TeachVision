import '../assessment/assessment_models.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import 'tp_models.dart';

/// Candidates require explicit teacher selection and a relevance judgement.
/// Pending AI suggestions and unchecked follow-up pupils are never promoted.
List<TpEvidence> tpEvidenceOptions(
  TeachingStore store,
  String classId,
  String pupilId,
) {
  final result = <TpEvidence>[];
  for (final exam in store.assessments.where(
    (a) =>
        a.classId == classId &&
        a.setupComplete &&
        a.pupils.any((p) => p.id == pupilId),
  )) {
    final r = exam.result(pupilId);
    final notes = r.needs.where(
      (n) => n.origin != 'scan' || r.stage == ScanStage.reviewed,
    );
    if (r.status != ResultStatus.marked && notes.isEmpty && r.files.isEmpty) {
      continue;
    }
    result.add(
      TpEvidence(
        id: 'assessment:${exam.id}:$pupilId',
        kind: TpEvidenceKind.written,
        sourceId: exam.id,
        at: r.reviewedAt ?? exam.createdAt,
        attachmentIds: r.files.map((f) => f.id).toList(),
        description: [
          exam.name,
          if (r.status == ResultStatus.marked) '${r.marks}/${exam.maximum}',
          if (r.stage == ScanStage.reviewed) r.reviewNote,
          for (final n in notes) '${n.skillId}: ${n.note} ${n.evidence}',
        ].where((s) => s.trim().isNotEmpty).join('\n'),
      ),
    );
  }
  for (final intervention in store.interventions.where(
    (i) => i.classId == classId && i.pupils.any((p) => p.id == pupilId),
  )) {
    for (var index = 0; index < intervention.checks.length; index++) {
      final check = intervention.checks[index],
          outcome = check.outcomes[pupilId];
      if (outcome == null || outcome == PupilOutcome.notChecked) continue;
      result.add(
        TpEvidence(
          id: 'followup:${intervention.id}:$index:$pupilId',
          kind: TpEvidenceKind.followUp,
          sourceId: intervention.id,
          at: check.at,
          description:
              '${intervention.pack.title}\n${outcome.label}\n${check.note}',
        ),
      );
    }
  }
  return result..sort((a, b) => b.at.compareTo(a.at));
}
