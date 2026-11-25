import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import '../teaching/teaching_store.dart';
import 'assessment_api.dart';
import 'assessment_models.dart';
import 'evidence_repository.dart';
import 'review_progress.dart';
export 'review_progress.dart';

typedef ReviewOutput = (bool, String, List<ScanFinding>);
typedef ReviewRunner =
    Future<ReviewOutput> Function(
      ClassAssessment exam,
      PupilResult result,
      String scope,
      EvidenceRepository files, {
      void Function(ReviewPhase)? onPhase,
    });

class ReviewAttempt {
  ReviewAttempt(this.fingerprint);
  final String fingerprint;
  final String id = 'review-${DateTime.now().microsecondsSinceEpoch}';
  final Stopwatch clock = Stopwatch()..start();
  final Map<String, int> timings = {};
  ReviewPhase phase = ReviewPhase.preparing;
  String? error;
  ReviewOutput? output;
  Future<void>? operation;
  bool get busy => operation != null;
}

/// One active request per pupil in this workspace, independent of routes.
/// This is not a durable server job or cross-tab idempotency guarantee.
class AssessmentReviewCoordinator {
  AssessmentReviewCoordinator(this.store, this.changed);
  final TeachingStore store;
  final void Function() changed;
  final Map<(String, String), ReviewAttempt> _attempts = {};
  ReviewAttempt? attempt(String examId, String pupilId) =>
      _attempts[(examId, pupilId)];

  String _fingerprint(ClassAssessment a, PupilResult r) => jsonEncode([
    a.setupComplete,
    a.paper?.toJson(),
    a.scheme?.toJson(),
    a.paperText,
    a.schemeText,
    a.settings.toJson(),
    r.files.map((f) => f.toJson()).toList(),
  ]);

  bool _current(String examId, String pupilId, ReviewAttempt task) {
    final a = store.assessment(examId);
    return identical(attempt(examId, pupilId), task) &&
        task.fingerprint == _fingerprint(a, a.result(pupilId));
  }

  void _phase(ReviewAttempt task, ReviewPhase phase) {
    task.timings[phase.name] = task.clock.elapsedMilliseconds;
    task.phase = phase;
    // Metadata only: no pupil identifiers, attachments, prompts or credentials.
    developer.log(
      '${task.id} ${phase.name} elapsed_ms=${task.clock.elapsedMilliseconds}',
      name: 'teachvision.review',
    );
    changed();
  }

  Future<void> start(
    String examId,
    String pupilId,
    EvidenceRepository files, {
    ReviewRunner? runner,
  }) {
    final existing = attempt(examId, pupilId);
    if (existing?.operation != null) return existing!.operation!;
    if (existing?.phase == ReviewPhase.saveFailed &&
        _current(examId, pupilId, existing!)) {
      return retrySave(examId, pupilId);
    }
    final a = store.assessment(examId), r = a.result(pupilId);
    final task = ReviewAttempt(_fingerprint(a, r));
    _attempts[(examId, pupilId)] = task;
    final completer = Completer<void>();
    task.operation = completer.future;
    changed();
    _run(a, r, files, task, runner).whenComplete(() {
      task.operation = null;
      changed();
      completer.complete();
    });
    return completer.future;
  }

  Future<void> _run(
    ClassAssessment a,
    PupilResult r,
    EvidenceRepository files,
    ReviewAttempt task,
    ReviewRunner? runner,
  ) async {
    try {
      if (r.files.isEmpty) {
        throw StateError(
          'Attach pupil work first. / Lampirkan kerja murid dahulu.',
        );
      }
      if (!await store.putResult(
        a.id,
        r.copyWith(stage: ScanStage.analysing, error: '', clearReview: true),
      )) {
        throw StateError(
          'Save the attached files before AI review. / Simpan fail sebelum semakan AI.',
        );
      }
      task.output = runner == null
          ? await analyseAssessment(
              a,
              r,
              store.scope,
              files,
              onPhase: (p) => _phase(task, p),
            )
          : await runner(
              a,
              r,
              store.scope,
              files,
              onPhase: (p) => _phase(task, p),
            );
      await _save(a.id, r.pupilId, task);
    } catch (e) {
      if (!_current(a.id, r.pupilId, task)) {
        _phase(task, ReviewPhase.stale);
        return;
      }
      task.error = e is TimeoutException
          ? 'The request timed out. The server may still be processing. Saved files remain available; retry explicitly when ready. / Permintaan tamat masa. Pelayan mungkin masih memproses. Fail kekal disimpan; cuba semula apabila bersedia.'
          : e is FormatException
          ? 'The AI response could not be checked. Saved files remain available. / Respons AI tidak dapat disemak. Fail kekal disimpan.'
          : e is StateError
          ? e.message.toString()
          : 'AI review could not finish. Check your connection and retry using the saved files. / Semakan AI gagal. Semak sambungan dan cuba semula dengan fail tersimpan.';
      await store.putResult(
        a.id,
        store
            .assessment(a.id)
            .result(r.pupilId)
            .copyWith(stage: ScanStage.failed, error: task.error),
      );
      _phase(task, ReviewPhase.failed);
    }
  }

  Future<void> _save(String examId, String pupilId, ReviewAttempt task) async {
    if (!_current(examId, pupilId, task)) {
      task.output = null;
      _phase(task, ReviewPhase.stale);
      return;
    }
    _phase(task, ReviewPhase.saving);
    final (readable, summary, findings) = task.output!;
    final result = store
        .assessment(examId)
        .result(pupilId)
        .copyWith(
          stage: readable ? ScanStage.awaitingReview : ScanStage.clearer,
          findings: findings,
          error: summary,
        );
    final ok = await store.persistAiResult(
      examId,
      result,
      isCurrent: () => _current(examId, pupilId, task),
    );
    if (!_current(examId, pupilId, task)) {
      task.output = null;
      _phase(task, ReviewPhase.stale);
    } else if (ok) {
      task.output = null;
      task.error = null;
      _phase(task, ReviewPhase.complete);
    } else {
      task.error =
          'AI responded, but results are not saved. Retry saving without another AI request. Keep this workspace open. / AI telah memberi respons tetapi hasil belum disimpan. Cuba simpan semula tanpa permintaan AI baharu. Kekalkan ruang kerja ini terbuka.';
      _phase(task, ReviewPhase.saveFailed);
    }
  }

  Future<void> retrySave(String examId, String pupilId) {
    final task = attempt(examId, pupilId)!;
    if (task.operation != null) return task.operation!;
    final completer = Completer<void>();
    task.operation = completer.future;
    _save(examId, pupilId, task).whenComplete(() {
      task.operation = null;
      changed();
      completer.complete();
    });
    return completer.future;
  }
}
