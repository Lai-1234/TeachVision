import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_api.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/assessment/evidence_repository.dart';
import 'package:teachvision/features/assessment/review_coordinator.dart';
import 'package:teachvision/features/mastery/tp_models.dart';
import 'package:teachvision/features/mastery/tp_pages.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/tutorial_page.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;
import 'pilot_test_helpers.dart';

class DelayedStorage extends MemoryTeachingStorage {
  Completer<void>? gate;
  bool holdNext = false;
  @override
  Future<void> write(String value) async {
    if (holdNext) {
      holdNext = false;
      await gate!.future;
    }
    await super.write(value);
  }
}

class MemoryEvidence implements EvidenceRepository {
  @override
  Future<Uint8List?> get(String scope, String id) async =>
      Uint8List.fromList([1, 2]);
  @override
  Future<void> put(String scope, String id, Uint8List bytes) async {}
}

const image = EvidenceFile(
  id: 'fictional',
  name: 'fictional.jpg',
  mime: 'image/jpeg',
  size: 2,
);
Future<TeachingStore> reviewFixture(MemoryTeachingStorage storage) async {
  final s = await teachingFixture(storage);
  await s.putAssessment(
    ClassAssessment(
      id: 'exam',
      classId: 'class',
      name: 'Fictional checkpoint',
      maximum: '100',
      pupils: s.classes.first.pupils,
      settings: s.settings,
      createdAt: DateTime(2026, 11, 24),
      paperText: 'Q1 fictional question',
      schemeText: 'Fictional scheme',
      results: {
        'a': const PupilResult(
          pupilId: 'a',
          marks: '39',
          status: ResultStatus.marked,
          files: [image],
          stage: ScanStage.uploaded,
        ),
      },
    ),
  );
  return s;
}

void main() {
  setUpAll(() async {
    for (final (family, path) in [
      ('Roboto', 'C:/Windows/Fonts/arial.ttf'),
      (
        'MaterialIcons',
        'C:/src/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      await (FontLoader(family)..addFont(
            Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
          ))
          .load();
    }
  });
  test(
    'one workspace request survives route observers; completion saves before review',
    () async {
      final disk = MemoryTeachingStorage(), files = MemoryEvidence();
      final s = await reviewFixture(disk), response = Completer<ReviewOutput>();
      var calls = 0;
      Future<ReviewOutput> runner(
        ClassAssessment a,
        PupilResult r,
        String scope,
        EvidenceRepository f, {
        void Function(ReviewPhase)? onPhase,
      }) {
        calls++;
        onPhase?.call(ReviewPhase.waiting);
        return response.future;
      }

      final first = s.reviews.start('exam', 'a', files, runner: runner);
      final reopened = s.reviews.start('exam', 'a', files, runner: runner);
      expect(identical(first, reopened), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      expect(s.reviews.attempt('exam', 'a')!.busy, isTrue);
      expect(s.assessment('exam').result('a').stage, ScanStage.analysing);
      response.complete((true, 'Tentative review only.', <ScanFinding>[]));
      await first;
      expect(s.reviews.attempt('exam', 'a')!.phase, ReviewPhase.complete);
      final reload = disk.create();
      await reload.load();
      expect(
        reload.assessment('exam').result('a').stage,
        ScanStage.awaitingReview,
      );
      expect(reload.assessment('exam').result('a').marks, '39');
      expect(reload.assessment('exam').reviewedRequired, 0);
    },
  );

  test(
    'AI save failure never publishes ready and retry saves without provider call',
    () async {
      final disk = MemoryTeachingStorage(), s = await reviewFixture(disk);
      var calls = 0;
      Future<ReviewOutput> runner(
        ClassAssessment a,
        PupilResult r,
        String scope,
        EvidenceRepository f, {
        void Function(ReviewPhase)? onPhase,
      }) async {
        calls++;
        disk.fail = true;
        return (true, 'Fictional saved response.', <ScanFinding>[]);
      }

      await s.reviews.start('exam', 'a', MemoryEvidence(), runner: runner);
      expect(s.reviews.attempt('exam', 'a')!.phase, ReviewPhase.saveFailed);
      expect(s.assessment('exam').result('a').stage, ScanStage.analysing);
      expect(s.assessment('exam').result('a').findings, isEmpty);
      disk.fail = false;
      await s.reviews.start('exam', 'a', MemoryEvidence(), runner: runner);
      expect(calls, 1);
      expect(s.reviews.attempt('exam', 'a')!.phase, ReviewPhase.complete);
      final reloaded = disk.create();
      await reloaded.load();
      expect(
        reloaded.assessment('exam').result('a').error,
        'Fictional saved response.',
      );
    },
  );

  for (final fails in [false, true]) {
    test(
      'changed evidence rejects stale ${fails ? 'failure' : 'success'}',
      () async {
        final s = await reviewFixture(MemoryTeachingStorage()),
            response = Completer<ReviewOutput>();
        Future<ReviewOutput> runner(
          ClassAssessment a,
          PupilResult r,
          String scope,
          EvidenceRepository f, {
          void Function(ReviewPhase)? onPhase,
        }) => response.future;
        final operation = s.reviews.start(
          'exam',
          'a',
          MemoryEvidence(),
          runner: runner,
        );
        await Future<void>.delayed(Duration.zero);
        await s.putResult(
          'exam',
          s
              .assessment('exam')
              .result('a')
              .copyWith(files: [], stage: ScanStage.needed),
        );
        if (fails) {
          response.completeError(TimeoutException('synthetic timeout'));
        } else {
          response.complete((true, 'Old response', <ScanFinding>[]));
        }
        await operation;
        expect(s.assessment('exam').result('a').stage, ScanStage.needed);
        expect(s.assessment('exam').result('a').files, isEmpty);
        expect(s.assessment('exam').result('a').error, isEmpty);
        expect(s.reviews.attempt('exam', 'a')!.phase, ReviewPhase.stale);
      },
    );
  }

  test(
    'timeout preserves evidence and marks; reload is explicit retry, not completion',
    () async {
      final disk = MemoryTeachingStorage(), s = await reviewFixture(disk);
      Future<ReviewOutput> runner(
        ClassAssessment a,
        PupilResult r,
        String scope,
        EvidenceRepository f, {
        void Function(ReviewPhase)? onPhase,
      }) async => throw TimeoutException('synthetic');
      await s.reviews.start('exam', 'a', MemoryEvidence(), runner: runner);
      expect(
        s.reviews.attempt('exam', 'a')!.error,
        contains('may still be processing'),
      );
      final reloaded = disk.create();
      await reloaded.load();
      final r = reloaded.assessment('exam').result('a');
      expect(r.stage, ScanStage.failed);
      expect(r.marks, '39');
      expect(r.files.single.id, image.id);
    },
  );

  test(
    'an evidence change during result saving is preserved in memory and on disk',
    () async {
      final disk = DelayedStorage(), s = await reviewFixture(disk);
      final response = Completer<ReviewOutput>();
      Future<ReviewOutput> runner(
        ClassAssessment a,
        PupilResult r,
        String scope,
        EvidenceRepository f, {
        void Function(ReviewPhase)? onPhase,
      }) {
        disk.gate = Completer<void>();
        disk.holdNext = true;
        return response.future;
      }

      final review = s.reviews.start(
        'exam',
        'a',
        MemoryEvidence(),
        runner: runner,
      );
      await Future<void>.delayed(Duration.zero);
      response.complete((true, 'Old evidence response', <ScanFinding>[]));
      await Future<void>.delayed(Duration.zero);
      expect(s.reviews.attempt('exam', 'a')!.phase, ReviewPhase.saving);
      expect(s.assessment('exam').result('a').stage, ScanStage.analysing);
      final edit = s.putResult(
        'exam',
        s
            .assessment('exam')
            .result('a')
            .copyWith(files: [], stage: ScanStage.needed),
      );
      disk.gate!.complete();
      await Future.wait([review, edit]);
      final reloaded = disk.create();
      await reloaded.load();
      expect(reloaded.assessment('exam').result('a').files, isEmpty);
      expect(reloaded.assessment('exam').result('a').stage, ScanStage.needed);
      expect(s.reviews.attempt('exam', 'a')!.phase, ReviewPhase.stale);
    },
  );

  testWidgets(
    'recorded-need summary opens source evidence and excludes unreviewed AI needs',
    (tester) async {
      final s = await reviewFixture(MemoryTeachingStorage());
      final manual = curriculumSkills.first, tentative = curriculumSkills.last;
      await s.putResult(
        'exam',
        s
            .assessment('exam')
            .result('a')
            .copyWith(
              stage: ScanStage.awaitingReview,
              needs: [
                LearningNeed(
                  skillId: manual.id,
                  note: 'Fictional teacher observation',
                  evidence: 'Fictional Q1 working',
                ),
                LearningNeed(
                  skillId: tentative.id,
                  note: 'Unconfirmed suggestion',
                  origin: 'scan',
                ),
              ],
            ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AnalysisOverviewPage(store: s)),
        ),
      );
      await tester.pumpAndSettle();
      await revealPilot(tester, find.text('${manual.label('en')} (1)'));
      expect(find.text('${tentative.label('en')} (1)'), findsNothing);
      await tester.tap(find.text('${manual.label('en')} (1)'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Fictional teacher observation'),
        findsOneWidget,
      );
      expect(find.textContaining('Unconfirmed suggestion'), findsNothing);
      await tester.tap(find.textContaining('Aina · Fictional checkpoint'));
      await tester.pumpAndSettle();
      expect(find.byType(PupilReviewPage), findsOneWidget);
    },
  );

  test('failed initial save does not send work to provider', () async {
    final disk = MemoryTeachingStorage(), s = await reviewFixture(disk);
    disk.fail = true;
    var called = false;
    Future<ReviewOutput> runner(
      ClassAssessment a,
      PupilResult r,
      String scope,
      EvidenceRepository f, {
      void Function(ReviewPhase)? onPhase,
    }) async {
      called = true;
      return (true, '', <ScanFinding>[]);
    }

    await s.reviews.start('exam', 'a', MemoryEvidence(), runner: runner);
    expect(called, isFalse);
    expect(s.reviews.attempt('exam', 'a')!.phase, ReviewPhase.failed);
  });

  test(
    'API phases and safe auth/parse/unreadable outcomes use mocked HTTP only',
    () async {
      final s = await reviewFixture(MemoryTeachingStorage()),
          phases = <ReviewPhase>[];
      final a = s.assessment('exam'), r = a.result('a');
      final result = await analyseAssessment(
        a,
        r,
        s.scope,
        MemoryEvidence(),
        onPhase: phases.add,
        client: MockClient(
          (request) async => http.Response(
            jsonEncode({
              'readable': false,
              'summary': 'Unclear',
              'findings': [],
            }),
            200,
          ),
        ),
      );
      expect(result.$1, isFalse);
      expect(result.$3, isEmpty);
      expect(phases, [
        ReviewPhase.preparing,
        ReviewPhase.waiting,
        ReviewPhase.checking,
      ]);
      await expectLater(
        analyseAssessment(
          a,
          r,
          s.scope,
          MemoryEvidence(),
          client: MockClient(
            (_) async => http.Response('private provider detail', 401),
          ),
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Sign in again'),
          ),
        ),
      );
      await expectLater(
        analyseAssessment(
          a,
          r,
          s.scope,
          MemoryEvidence(),
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
        throwsFormatException,
      );
    },
  );

  testWidgets(
    'both assessment and Analysis routes expose the same review controls',
    (tester) async {
      final s = await reviewFixture(MemoryTeachingStorage());
      for (final mode in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: PupilReviewPage(
              key: ValueKey(mode),
              store: s,
              examId: 'exam',
              pupilId: 'a',
              analysisMode: mode,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('analyse-scan')),
          250,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 20,
        );
        expect(find.byKey(const Key('analyse-scan')), findsOneWidget);
        expect(
          find.text(
            'Work is saved here. Review AI findings in the Analysis tab.',
          ),
          findsNothing,
        );
      }
    },
  );

  testWidgets(
    'optional scans retain teacher-review status and label AI summaries as drafts',
    (tester) async {
      final s = await reviewFixture(MemoryTeachingStorage());
      await s.putResult(
        'exam',
        s
            .assessment('exam')
            .result('a')
            .copyWith(
              marks: '60',
              stage: ScanStage.awaitingReview,
              error: 'Synthetic AI summary for teacher checking.',
            ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: PupilReviewPage(store: s, examId: 'exam', pupilId: 'a'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Teacher review needed'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('ai-summary-draft-label')),
        250,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 20,
      );
      expect(
        find.textContaining('not a confirmed learning need'),
        findsOneWidget,
      );
      expect(s.assessment('exam').result('a').reviewedAt, isNull);
      expect(s.assessment('exam').result('a').needs, isEmpty);
      expect(s.tpJudgements, isEmpty);
    },
  );

  testWidgets(
    'multi-topic TP requires a topic choice and distinguishes saved undetermined',
    (tester) async {
      final s = await reviewFixture(MemoryTeachingStorage());
      await tester.pumpWidget(
        MaterialApp(
          home: TpReviewPage(
            store: s,
            classId: 'class',
            pupilId: 'a',
            initialSkillIds: [
              curriculumSkills.firstWhere((s) => s.code.startsWith('1.')).id,
              curriculumSkills.firstWhere((s) => s.code.startsWith('2.')).id,
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tp-choose-topic')), findsOneWidget);
      final dropdown = tester.widget<DropdownButtonFormField<String>>(
        find.byKey(const Key('tp-topic')),
      );
      expect(dropdown.initialValue, isNull);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TpClassPanel(
              store: s,
              classId: 'class',
              pupilIds: {'a'},
              showAcrossAssessments: true,
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('tp-class-class')));
      await tester.pumpAndSettle();
      expect(find.textContaining('No judgement recorded'), findsOneWidget);
      await s.recordTp(
        classId: 'class',
        pupilId: 'a',
        tpScope: TpScope.overall,
        level: null,
        descriptor: '',
        curriculumReference: 'Fictional reference',
        reason: 'More evidence needed',
        teacherName: 'Fictional teacher',
        learningReviewed: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TpClassPanel(
              key: const Key('updated'),
              store: s,
              classId: 'class',
              pupilIds: {'a'},
              showAcrossAssessments: true,
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('tp-class-class')));
      await tester.pumpAndSettle();
      expect(find.textContaining('No judgement recorded'), findsNothing);
      expect(find.textContaining('Not yet determined'), findsOneWidget);
      expect(find.textContaining('across assessments'), findsOneWidget);
    },
  );

  for (final (language, width, scale) in [
    ('en', 360.0, 1.0),
    ('ms', 390.0, 1.0),
    ('en', 390.0, 1.5),
    ('ms', 360.0, 1.5),
  ]) {
    testWidgets(
      '$language phone guide at text scale $scale skips, reopens and offers six steps; Analysis prioritises coverage',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final disk = MemoryTeachingStorage(), s = await reviewFixture(disk);
        s.settings = SchoolSettings(language: language);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              theme: TeachVisionTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: TeachingWorkspace(store: s),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tutorial-offer-open')));
        await tester.pumpAndSettle();
        for (var step = 1; step <= 6; step++) {
          expect(find.textContaining('$step / 6'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.byKey(const Key('tutorial-next')),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.byKey(const Key('tutorial-next')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(s.tutorialOfferVersion, teachingTutorialVersion);
        final reload = disk.create();
        await reload.load();
        expect(reload.tutorialOfferVersion, teachingTutorialVersion);
        await tester.tap(
          find.text(language == 'en' ? 'Profile' : 'Profil').last,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('profile-tutorial')));
        await tester.tap(find.byKey(const Key('profile-tutorial')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tutorial-skip')));
        await tester.pumpAndSettle();
        expect(find.byType(TeachingTutorialPage), findsNothing);
        await tester.tap(
          find.text(language == 'en' ? 'Analysis' : 'Analisis').last,
        );
        await tester.pumpAndSettle();
        expect(find.byType(AnalysisOverviewPage), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const Key('analysis-next-action')),
          250,
          scrollable: find
              .descendant(
                of: find.byType(AnalysisOverviewPage),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.byKey(const Key('analysis-next-action')), findsOneWidget);
        expect(
          find.textContaining(
            language == 'en'
                ? 'Required reviews outstanding'
                : 'Semakan wajib belum selesai',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final img = await boundary.toImage(pixelRatio: 2),
              bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/pilot-preview').createSync(recursive: true);
          File(
            'build/pilot-preview/analysis-$language${scale == 1 ? '' : '-large-text'}.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          img.dispose();
        });
      },
    );
  }
}
