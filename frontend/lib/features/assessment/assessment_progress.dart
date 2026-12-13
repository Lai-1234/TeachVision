import 'assessment_models.dart';

enum AssessmentProgressState { draft, ready, inProgress, completed }

/// Presentation derived from actual outcomes; completedAt is setup time only.
class AssessmentProgress {
  AssessmentProgress(this.exam);
  final ClassAssessment exam;
  int get marked => exam.scoredCount;
  int get absent => exam.pupils
      .where((p) => exam.result(p.id).status == ResultStatus.absent)
      .length;
  int get unmarked => exam.pupils.length - marked - absent;
  List<String> get pendingReviews => [
    for (final p in exam.pupils)
      if (needsTeacherReview(exam, p.id)) p.id,
  ];
  double get fraction => exam.pupils.isEmpty ? 0 : marked / exam.pupils.length;
  AssessmentProgressState get state {
    if (!exam.setupComplete) return AssessmentProgressState.draft;
    if (exam.pupils.isNotEmpty && unmarked == 0 && pendingReviews.isEmpty) {
      return AssessmentProgressState.completed;
    }
    if (marked == 0 && absent == 0 && pendingReviews.isEmpty) {
      return AssessmentProgressState.ready;
    }
    return AssessmentProgressState.inProgress;
  }

  String label(SchoolSettings s) => switch (state) {
    AssessmentProgressState.draft => s.text('Draft', 'Draf'),
    AssessmentProgressState.ready => s.text(
      'Ready for marks',
      'Sedia untuk markah',
    ),
    AssessmentProgressState.inProgress => s.text('In progress', 'Dalam proses'),
    AssessmentProgressState.completed => s.text('Completed', 'Selesai'),
  };
}

bool needsTeacherReview(ClassAssessment a, String pupilId) {
  final r = a.result(pupilId);
  return a.setupComplete &&
      (['ready', 'failed', 'saveFailed'].contains(r.marking['state']) ||
          r.stage == ScanStage.awaitingReview ||
          (a.band(pupilId) == ScoreBand.priority &&
              (r.stage != ScanStage.reviewed || r.reviewedAt == null)));
}
