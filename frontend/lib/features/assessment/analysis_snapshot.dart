import '../teaching/teaching_models.dart';
import 'assessment_models.dart';
import 'curriculum_catalog.dart';

enum LearningCellState {
  notRecorded,
  pendingReview,
  needsSupport,
  improving,
  ready,
}

class TargetFollowUp {
  const TargetFollowUp(this.intervention, this.check, this.outcome);
  final TeachingIntervention intervention;
  final FollowUpCheck check;
  final PupilOutcome outcome;
}

class LearningCell {
  const LearningCell({
    this.needs = const [],
    this.pending = const [],
    this.followUp,
  });
  final List<LearningNeed> needs;
  final List<ScanFinding> pending;
  final TargetFollowUp? followUp;

  LearningCellState get learningState => needs.isNotEmpty
      ? LearningCellState.needsSupport
      : pending.isNotEmpty
      ? LearningCellState.pendingReview
      : LearningCellState.notRecorded;

  LearningCellState get followUpState => switch (followUp?.outcome) {
    PupilOutcome.needsSupport => LearningCellState.needsSupport,
    PupilOutcome.improving => LearningCellState.improving,
    PupilOutcome.ready => LearningCellState.ready,
    _ => LearningCellState.notRecorded,
  };
}

class RecordedTopicPattern {
  const RecordedTopicPattern(
    this.topicEn,
    this.topicMs,
    this.needCount,
    this.pendingCount,
  );
  final String topicEn, topicMs;
  // Unique pupils per topic, not a sum of findings or an inferred mastery rate.
  final int needCount, pendingCount;
}

/// Combines only recorded evidence for this assessment. Learning evidence and
/// teaching outcomes stay separate; a missing finding never implies success.
class AnalysisSnapshot {
  AnalysisSnapshot({
    required this.exam,
    required List<TeachingGroup> groups,
    required List<TeachingIntervention> interventions,
  }) {
    final pupilIds = exam.pupils.map((p) => p.id).toSet();
    final liveGroups = {for (final g in groups) g.id: g};
    for (final p in exam.pupils) {
      final r = exam.result(p.id);
      final needsBySkill = <String, List<LearningNeed>>{};
      for (final need in r.needs) {
        if (curriculumSkill(need.skillId) == null) continue;
        if (need.origin == 'scan' && r.stage != ScanStage.reviewed) continue;
        needsBySkill.putIfAbsent(need.skillId, () => []).add(need);
      }
      final pendingBySkill = <String, List<ScanFinding>>{};
      if (r.stage == ScanStage.awaitingReview) {
        for (final finding in r.findings) {
          if (curriculumSkill(finding.skillId) == null) {
            unmappedPending++;
            continue;
          }
          pendingBySkill.putIfAbsent(finding.skillId, () => []).add(finding);
        }
      }
      for (final id in {...needsBySkill.keys, ...pendingBySkill.keys}) {
        _cells[(p.id, id)] = LearningCell(
          needs: needsBySkill[id] ?? [],
          pending: pendingBySkill[id] ?? [],
        );
      }
    }

    for (final intervention in interventions) {
      final g = liveGroups[intervention.groupId];
      final assessmentId = intervention.assessmentId ?? g?.assessmentId;
      if (assessmentId != exam.id) continue;
      if (!intervention.pupils.any((p) => pupilIds.contains(p.id))) continue;
      linkedInterventions.add(intervention);
      final skillId = intervention.assessmentId != null
          ? intervention.skillId
          : g?.skillId;
      // A pack-wide judgement cannot be expanded into every skill in the pack.
      // Only the snapshotted group teaching target receives this outcome.
      if (skillId == null ||
          curriculumSkill(skillId) == null ||
          !intervention.pack.skillIds.contains(skillId) ||
          intervention.deliveredAt == null) {
        continue;
      }
      final recipients = intervention.pupils.map((p) => p.id).toSet();
      for (final check in intervention.checks) {
        if (check.at.isBefore(exam.createdAt) ||
            check.at.isBefore(intervention.deliveredAt!)) {
          continue;
        }
        for (final entry in check.outcomes.entries) {
          if (!pupilIds.contains(entry.key) ||
              !recipients.contains(entry.key) ||
              entry.value == PupilOutcome.notChecked) {
            continue;
          }
          final key = (entry.key, skillId);
          final previous = _cells[key] ?? const LearningCell();
          if (previous.followUp != null &&
              !check.at.isAfter(previous.followUp!.check.at)) {
            continue;
          }
          _cells[key] = LearningCell(
            needs: previous.needs,
            pending: previous.pending,
            followUp: TargetFollowUp(intervention, check, entry.value),
          );
        }
      }
    }
    linkedInterventions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  final ClassAssessment exam;
  final _cells = <(String, String), LearningCell>{};
  final linkedInterventions = <TeachingIntervention>[];
  int unmappedPending = 0;

  LearningCell cell(String pupilId, String skillId) =>
      _cells[(pupilId, skillId)] ?? const LearningCell();

  List<CurriculumSkill> get recordedSkills {
    final ids = _cells.keys.map((key) => key.$2).toSet();
    return curriculumSkills.where((s) => ids.contains(s.id)).toList();
  }

  int get checkedPupils => _cells.entries
      .where((e) => e.value.followUp != null)
      .map((e) => e.key.$1)
      .toSet()
      .length;

  List<RecordedTopicPattern> get topics {
    final names = <String, String>{};
    for (final skill in recordedSkills) {
      names[skill.topicEn] = skill.topicMs;
    }
    final patterns = <RecordedTopicPattern>[];
    for (final name in names.entries) {
      final ids = curriculumSkills
          .where((s) => s.topicEn == name.key)
          .map((s) => s.id)
          .toSet();
      final needs = <String>{}, pending = <String>{};
      for (final p in exam.pupils) {
        for (final id in ids) {
          final c = cell(p.id, id);
          if (c.needs.isNotEmpty) needs.add(p.id);
          if (c.pending.isNotEmpty) pending.add(p.id);
        }
      }
      patterns.add(
        RecordedTopicPattern(
          name.key,
          name.value,
          needs.length,
          pending.length,
        ),
      );
    }
    patterns.sort((a, b) {
      final byNeed = b.needCount.compareTo(a.needCount);
      return byNeed != 0 ? byNeed : b.pendingCount.compareTo(a.pendingCount);
    });
    return patterns;
  }
}
