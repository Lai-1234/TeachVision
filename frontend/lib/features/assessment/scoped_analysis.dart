import '../teaching/teaching_models.dart';
import 'assessment_models.dart';
import 'assessment_progress.dart';
import 'curriculum_catalog.dart';

/// Every distribution counts one latest scored result per pupil in the scope.
/// Absent/unmarked records never become zero, nor erase an earlier score.
class ScopedAnalysis {
  ScopedAnalysis(
    List<ClassAssessment> all, {
    String? classId,
    Set<String>? pupilIds,
    String? assessmentId,
    Iterable<ClassPupil> pupils = const [],
  }) {
    roster.addEntries(pupils.map((p) => MapEntry(p.id, p)));
    exams =
        all
            .where(
              (a) =>
                  a.setupComplete &&
                  (classId == null || a.classId == classId) &&
                  (assessmentId == null || a.id == assessmentId),
            )
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    for (final exam in exams) {
      final scored = <double>[];
      for (final p in exam.pupils) {
        if (pupilIds != null && !pupilIds.contains(p.id)) continue;
        roster.putIfAbsent(p.id, () => p);
        final band = exam.band(p.id);
        if (band != ScoreBand.notAssessed) {
          final percent =
              ExactMark.parse(exam.result(p.id).marks!).value /
              ExactMark.parse(exam.maximum).value *
              100;
          latest[p.id] = (exam, p, percent, band);
          scored.add(percent);
        }
        final r = exam.result(p.id);
        for (final n in r.needs) {
          if (curriculumSkill(n.skillId) == null ||
              (n.origin == 'scan' && r.stage != ScanStage.reviewed)) {
            continue;
          }
          needs.putIfAbsent(n.skillId, () => {}).add(p.id);
        }
      }
      if (scored.isNotEmpty) {
        trend.add((
          exam,
          scored.reduce((a, b) => a + b) / scored.length,
          scored.length,
        ));
      }
    }
    exams = exams
        .where(
          (a) =>
              a.pupils.any((p) => pupilIds == null || pupilIds.contains(p.id)),
        )
        .toList();
  }
  late List<ClassAssessment> exams;
  final roster = <String, ClassPupil>{};
  final latest = <String, (ClassAssessment, ClassPupil, double, ScoreBand)>{};
  final trend = <(ClassAssessment, double, int)>[];
  final needs = <String, Set<String>>{};
  List<(ClassAssessment, ClassPupil)> get pendingReviews => [
    for (final a in exams)
      for (final p in a.pupils)
        if (roster.containsKey(p.id) && needsTeacherReview(a, p.id)) (a, p),
  ];
  int get pendingPupils => pendingReviews.map((r) => r.$2.id).toSet().length;
  int get optionalUnreviewed => exams.fold(
    0,
    (count, a) =>
        count +
        a.pupils
            .where(
              (p) =>
                  roster.containsKey(p.id) &&
                  a.band(p.id) != ScoreBand.notAssessed &&
                  a.band(p.id) != ScoreBand.priority &&
                  a.result(p.id).stage != ScanStage.awaitingReview &&
                  (a.result(p.id).stage != ScanStage.reviewed ||
                      a.result(p.id).reviewedAt == null),
            )
            .length,
  );
  double? get mean => latest.isEmpty
      ? null
      : latest.values.fold<double>(0, (sum, r) => sum + r.$3) / latest.length;
  int count(ScoreBand b) => latest.values.where((r) => r.$4 == b).length;
}
