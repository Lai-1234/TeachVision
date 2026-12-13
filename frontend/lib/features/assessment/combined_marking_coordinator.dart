import 'dart:convert';
import '../teaching/teaching_store.dart';
import 'assessment_models.dart';
import 'combined_marking_api.dart';
import 'evidence_repository.dart';

class CombinedMarkingCoordinator {
  CombinedMarkingCoordinator(this.store, this.changed);
  final TeachingStore store;
  final void Function() changed;
  final _active = <(String, String), Future<void>>{};
  final _responses = <(String, String), (String, Map<String, dynamic>)>{};
  CombinedMarkingRunner? runnerOverride;
  bool busy(String exam, String pupil) => _active.containsKey((exam, pupil));
  String fingerprint(ClassAssessment a, PupilResult r) => jsonEncode([
    a.skillIds,
    a.paper?.id,
    a.scheme?.id,
    a.paperText,
    a.schemeText,
    r.marks,
    r.status.name,
    r.files.map((f) => f.toJson()).toList(),
    r.marking['teacherNote'],
    r.marking['correct'],
    r.marking['total'],
    r.marking['checks'],
  ]);
  Future<void> start(
    String exam,
    String pupil,
    EvidenceRepository files, {
    CombinedMarkingRunner? runner,
  }) {
    final key = (exam, pupil);
    return _active[key] ??= _run(exam, pupil, files, runner ?? runnerOverride)
        .whenComplete(() {
          _active.remove(key);
          changed();
        });
  }

  Future<void> _run(
    String examId,
    String pupilId,
    EvidenceRepository files,
    CombinedMarkingRunner? runner,
  ) async {
    final a = store.assessment(examId), r = a.result(pupilId);
    final signature = fingerprint(a, r), key = (examId, pupilId);
    bool current() =>
        signature ==
        fingerprint(
          store.assessment(examId),
          store.assessment(examId).result(pupilId),
        );
    try {
      if (r.status != ResultStatus.marked || a.skillIds.isEmpty) {
        throw StateError('Save the assessment skills and pupil marks first.');
      }
      if (a.band(pupilId) == ScoreBand.priority && r.files.isEmpty) {
        throw StateError('Attach pupil work below 40%.');
      }
      var response = _responses[key];
      if (response == null || response.$1 != signature) {
        final updated = r.copyWith(
          marking: {...r.marking, 'state': 'working'},
          stage: r.files.isEmpty ? r.stage : ScanStage.analysing,
          clearReview: true,
        );
        if (!await store.putResult(examId, updated)) {
          store.assessments = store.assessments
              .map(
                (e) => e.id == examId
                    ? e.copyWith(
                        results: {
                          ...e.results,
                          pupilId: e
                              .result(pupilId)
                              .copyWith(
                                marking: {
                                  ...e.result(pupilId).marking,
                                  'state': 'saveFailed',
                                },
                              ),
                        },
                      )
                    : e,
              )
              .toList();
          return;
        }
        final output = await (runner ?? requestCombinedMarking)(
          store,
          a,
          updated,
          files,
        );
        if (!current()) {
          final latest = store.assessment(examId).result(pupilId);
          if (['queued', 'working'].contains(latest.marking['state'])) {
            await store.putResult(
              examId,
              latest.copyWith(
                marking: {
                  ...latest.marking,
                  'state': 'failed',
                  'error':
                      'New notes were saved. Run AI again for the updated work.',
                },
              ),
            );
          }
          return;
        }
        if (output['readable'] is! bool ||
            output['summary'] is! String ||
            output['reason'] is! String ||
            output['needs'] is! List ||
            (output['suggestedTp'] != null &&
                (output['suggestedTp'] is! int ||
                    (output['suggestedTp'] as int) < 1 ||
                    (output['suggestedTp'] as int) > 6))) {
          throw const FormatException('Invalid AI draft.');
        }
        for (final n in output['needs'] as List) {
          if (n is! Map ||
              !a.skillIds.contains(n['skillId']) ||
              n['note'] is! String ||
              n['evidence'] is! String) {
            throw const FormatException('Invalid learning need.');
          }
        }
        _responses[key] = (signature, output);
        response = _responses[key];
      }
      final latest = store.assessment(examId).result(pupilId);
      final output = response!.$2;
      final ok = await store.putResult(
        examId,
        latest.copyWith(
          marking: {...latest.marking, 'state': 'ready', 'ai': output},
          stage: latest.files.isEmpty
              ? latest.stage
              : output['readable'] == true
              ? ScanStage.awaitingReview
              : ScanStage.clearer,
        ),
      );
      if (ok) {
        _responses.remove(key);
      } else {
        final current = store.assessment(examId);
        final unsaved = current.result(pupilId);
        store.assessments = store.assessments
            .map(
              (a) => a.id == examId
                  ? a.copyWith(
                      results: {
                        ...a.results,
                        pupilId: unsaved.copyWith(
                          marking: {...unsaved.marking, 'state': 'saveFailed'},
                        ),
                      },
                    )
                  : a,
            )
            .toList();
      }
    } catch (e) {
      if (current()) {
        final latest = store.assessment(examId).result(pupilId);
        await store.putResult(
          examId,
          latest.copyWith(
            marking: {
              ...latest.marking,
              'state': 'failed',
              'error':
                  'AI did not finish. Your marks and notes are saved. Retry.',
            },
            stage: latest.files.isEmpty ? latest.stage : ScanStage.failed,
          ),
        );
      }
    } finally {
      changed();
    }
  }
}
