import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/analysis_snapshot.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';
import 'package:teachvision/features/assessment/analysis_visuals.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/assessment/research_packs.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart' show MemoryTeachingStorage;
import 'pilot_test_helpers.dart';

final fraction = curriculumSkills.firstWhere((s) => s.code == '2.1.1');
final percent = curriculumSkills.firstWhere((s) => s.code == '2.3.3');

Future<TeachingStore> analysisFixture({String language = 'en'}) async {
  final store = MemoryTeachingStorage().create();
  await store.load();
  store.settings = SchoolSettings(language: language);
  const pupils = [
    ClassPupil(id: 'a', name: 'Aina'),
    ClassPupil(id: 'b', name: 'Ben'),
    ClassPupil(id: 'c', name: 'Chong'),
    ClassPupil(id: 'd', name: 'Dina'),
  ];
  await store.putClass(
    const TeachingClass(id: 'class', name: '6 Amanah', pupils: pupils),
  );
  await store.putAssessment(
    ClassAssessment(
      id: 'exam',
      classId: 'class',
      name: 'Synthetic analysis example',
      maximum: '50',
      pupils: pupils,
      settings: store.settings,
      createdAt: DateTime(2026, 1, 1),
      results: {
        // Mocked provider suggestions, not confirmed diagnoses.
        'a': PupilResult(
          pupilId: 'a',
          marks: '19',
          status: ResultStatus.marked,
          stage: ScanStage.awaitingReview,
          findings: [
            for (final id in [fraction.id, ''])
              ScanFinding(
                question: 'Q1',
                page: 1,
                observed: 'Multiplies denominators.',
                interpretation: 'Check fraction division.',
                alternative: 'Possible copying slip.',
                check: 'Ask the pupil to draw eighths.',
                skillId: id,
              ),
          ],
        ),
        'b': PupilResult(
          pupilId: 'b',
          marks: '30',
          status: ResultStatus.marked,
          needs: [
            LearningNeed(
              skillId: fraction.id,
              note: 'Needs a same-whole model.',
            ),
            LearningNeed(
              skillId: percent.id,
              note: 'Check the reference quantity.',
            ),
          ],
        ),
        'c': const PupilResult(
          pupilId: 'c',
          marks: '40',
          status: ResultStatus.marked,
        ),
        'd': const PupilResult(pupilId: 'd', status: ResultStatus.absent),
      },
    ),
  );
  await store.putGroup(
    TeachingGroup(
      id: 'group',
      classId: 'class',
      name: 'Fraction support',
      pupilIds: ['a', 'b', 'c'],
      observation: 'Fraction division check',
      skillId: fraction.id,
      assessmentId: 'exam',
    ),
  );
  final plan = store.assign(
    createResearchPack('year6-fractions', language).copyWith(ready: true),
    store.groups.single,
  );
  await store.putIntervention(
    plan.copyWith(
      deliveredAt: DateTime(2026, 1, 2),
      checks: [
        FollowUpCheck(
          at: DateTime(2026, 1, 3),
          outcomes: {
            'a': PupilOutcome.notChecked,
            'b': PupilOutcome.improving,
            'c': PupilOutcome.ready,
          },
          note: 'Checked using a fraction model.',
        ),
      ],
    ),
  );
  return store;
}

AnalysisSnapshot snapshot(TeachingStore store) => AnalysisSnapshot(
  exam: store.assessment('exam'),
  groups: store.groups,
  interventions: store.interventions,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, path) in [
      ('Roboto', 'C:/Windows/Fonts/arial.ttf'),
      (
        'MaterialIcons',
        'C:/src/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      if (File(path).existsSync()) {
        final loader = FontLoader(family)
          ..addFont(
            Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
          );
        await loader.load();
      }
    }
  });

  test(
    'unknown is never correct; pending, confirmed and follow-up evidence remain separate',
    () async {
      final store = await analysisFixture();
      final view = snapshot(store);
      expect(
        view.cell('a', fraction.id).learningState,
        LearningCellState.pendingReview,
      );
      expect(
        view.cell('a', fraction.id).followUpState,
        LearningCellState.notRecorded,
      );
      expect(
        view.cell('b', fraction.id).learningState,
        LearningCellState.needsSupport,
      );
      expect(
        view.cell('b', fraction.id).followUpState,
        LearningCellState.improving,
      );
      expect(
        view.cell('c', fraction.id).learningState,
        LearningCellState.notRecorded,
      );
      expect(
        view.cell('c', fraction.id).followUpState,
        LearningCellState.ready,
      );
      expect(
        view.cell('d', fraction.id).followUpState,
        LearningCellState.notRecorded,
      );
      expect(view.unmappedPending, 1);
      expect(view.checkedPupils, 2);
      expect(
        view.topics.single.needCount,
        1,
      ); // Two skills, one pupil in this topic.
      expect(view.topics.single.pendingCount, 1);
    },
  );

  test(
    'unreviewed scan needs are excluded and rejected findings are not pending',
    () async {
      final store = await analysisFixture();
      final result = store.assessment('exam').result('a');
      await store.putResult(
        'exam',
        result.copyWith(
          stage: ScanStage.uploaded,
          needs: [
            LearningNeed(
              skillId: fraction.id,
              note: 'Stale scan',
              origin: 'scan',
            ),
          ],
        ),
      );
      expect(
        snapshot(store).cell('a', fraction.id).learningState,
        LearningCellState.notRecorded,
      );
      await store.putResult('exam', result.copyWith(stage: ScanStage.reviewed));
      expect(snapshot(store).cell('a', fraction.id).pending, isEmpty);
    },
  );

  test(
    'latest dated checks win; unchecked pupils retain earlier evidence',
    () async {
      final store = await analysisFixture();
      final plan = store.interventions.single;
      await store.putIntervention(
        plan.copyWith(
          checks: [
            FollowUpCheck(
              at: DateTime(2026, 1, 5),
              outcomes: {'b': PupilOutcome.ready},
              note: '',
            ),
            ...plan.checks,
            FollowUpCheck(
              at: DateTime(2026, 1, 6),
              outcomes: {'b': PupilOutcome.notChecked},
              note: '',
            ),
            FollowUpCheck(
              at: DateTime(2025),
              outcomes: {'a': PupilOutcome.ready},
              note: '',
            ),
          ],
        ),
      );
      expect(
        snapshot(store).cell('b', fraction.id).followUpState,
        LearningCellState.ready,
      );
      expect(
        snapshot(store).cell('a', fraction.id).followUpState,
        LearningCellState.notRecorded,
      );
    },
  );

  test(
    'assessment and skill snapshots survive group edits, serialization and partial checks',
    () async {
      final store = await analysisFixture();
      final plan = TeachingIntervention.fromJson(
        store.interventions.single.toJson(),
      );
      expect(plan.assessmentId, 'exam');
      expect(plan.skillId, fraction.id);
      await store.putGroup(
        TeachingGroup(
          id: 'group',
          classId: 'class',
          name: 'Other exam group',
          pupilIds: ['a'],
          observation: '',
          skillId: percent.id,
          assessmentId: 'other',
        ),
      );
      expect(
        snapshot(store).cell('b', fraction.id).followUpState,
        LearningCellState.improving,
      );
      expect(
        snapshot(store).cell('b', percent.id).followUpState,
        LearningCellState.notRecorded,
      );
      final old = plan.toJson()
        ..remove('assessmentId')
        ..remove('skillId');
      final legacy = TeachingIntervention.fromJson(old);
      expect(
        AnalysisSnapshot(
          exam: store.assessment('exam'),
          groups: store.groups,
          interventions: [legacy],
        ).linkedInterventions,
        isEmpty,
      );
    },
  );

  test(
    'pack-wide checks do not create positive outcomes for every pack skill or unknown recipients',
    () async {
      final store = await analysisFixture();
      final plan = store.interventions.single;
      final multi = TeachingIntervention(
        id: 'multi',
        groupId: 'group',
        groupName: 'Percent support',
        className: '6 Amanah',
        observation: '',
        pupils: plan.pupils,
        pack: createResearchPack('year6-percent', 'en'),
        assessmentId: 'exam',
        skillId: percent.id,
        createdAt: DateTime(2026, 1, 1),
        deliveredAt: DateTime(2026, 1, 2),
        checks: [
          FollowUpCheck(
            at: DateTime(2026, 1, 4),
            outcomes: {'b': PupilOutcome.ready, 'd': PupilOutcome.ready},
            note: '',
          ),
        ],
      );
      final view = AnalysisSnapshot(
        exam: store.assessment('exam'),
        groups: store.groups,
        interventions: [multi],
      );
      expect(view.cell('b', percent.id).followUpState, LearningCellState.ready);
      expect(
        view.cell('d', percent.id).followUpState,
        LearningCellState.notRecorded,
      );
      for (final id in multi.pack.skillIds.where((id) => id != percent.id)) {
        expect(view.cell('b', id).followUpState, LearningCellState.notRecorded);
      }
    },
  );

  Future<void> visible(WidgetTester tester, Finder finder) async {
    if (find.byType(AssessmentAnalysisPage).evaluate().isNotEmpty) {
      await revealPilot(tester, finder);
      return;
    }
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
        maxScrolls: 40,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await visible(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('build/assessment-preview')
        ..createSync(recursive: true);
      File(
        '${dir.path}/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final (language, width) in [('en', 390.0), ('ms', 320.0)]) {
    testWidgets(
      '$language visual analysis fits phone and opens evidence, pupils and teaching records',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = await analysisFixture(language: language),
            key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: TeachVisionTheme.light,
              home: AssessmentAnalysisPage(store: store, initialId: 'exam'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await openPilotDetails(tester, 'assessment-evidence-details');
        await visible(tester, find.byKey(const Key('heatmap-view')));
        await capture(tester, key, 'visual-analysis-$language');
        await tap(tester, find.byKey(const ValueKey('heatmap-a-2.1.1')));
        expect(find.text('Multiplies denominators.'), findsOneWidget);
        await tap(tester, find.byKey(const Key('heatmap-open-pupil')));
        expect(
          find.text(
            language == 'ms'
                ? 'Analisis kerja tersimpan'
                : 'Analyse saved work',
          ),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tap(
          tester,
          find.text(language == 'ms' ? 'Susulan' : 'Follow-up'),
        );
        await visible(tester, find.byKey(const Key('heatmap-view')));
        await capture(tester, key, 'visual-outcomes-$language');
        await tap(tester, find.byKey(const ValueKey('heatmap-c-2.1.1')));
        await tap(
          tester,
          find.text(
            language == 'ms' ? 'Buka rekod pengajaran' : 'Open teaching record',
          ),
        );
        expect(find.byKey(const Key('record-followup')), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tap(tester, find.byKey(const Key('heatmap-all-skills')));
        expect(find.byType(AssessmentVisualAnalysis), findsOneWidget);
        await tester.drag(
          find.byKey(const Key('heatmap-horizontal-scroll')),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await visible(
          tester,
          find.text(
            language == 'ms' ? 'Pola topik direkod' : 'Recorded topic patterns',
          ),
        );
        await capture(tester, key, 'visual-topics-$language');
        await tap(
          tester,
          find
              .text(
                language == 'ms' ? 'Papar dalam peta haba' : 'Show in heatmap',
              )
              .first,
        );
        expect(
          tester
              .widget<SegmentedButton<bool>>(
                find.byKey(const Key('heatmap-view')),
              )
              .selected,
          {false},
        );
        expect(
          tester.getTopLeft(find.byKey(const Key('heatmap-view'))).dy,
          lessThan(400),
        );
        await visible(
          tester,
          find.text(
            language == 'ms'
                ? 'Kemajuan pengajaran dan susulan'
                : 'Teaching and follow-up progress',
          ),
        );
        await capture(tester, key, 'visual-followup-$language');
      },
    );
  }

  testWidgets(
    'marks-only assessment shows an honest empty state and unknown curriculum cells',
    (tester) async {
      final store = await analysisFixture();
      store.interventions.clear();
      final exam = store.assessment('exam');
      await store.putAssessment(
        exam.copyWith(
          results: {
            for (final p in exam.pupils)
              p.id: PupilResult(
                pupilId: p.id,
                marks: '30',
                status: ResultStatus.marked,
              ),
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: AssessmentAnalysisPage(store: store, initialId: 'exam'),
        ),
      );
      await tester.pumpAndSettle();
      await openPilotDetails(tester, 'assessment-evidence-details');
      await visible(tester, find.text('No skill evidence in this view yet'));
      await tap(tester, find.byKey(const Key('heatmap-all-skills')));
      await tap(tester, find.byKey(const ValueKey('heatmap-a-1.1.1')));
      expect(
        find.text(
          'No confirmed need recorded for this skill. This does not establish mastery.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('No checked follow-up recorded for this teaching target.'),
        findsOneWidget,
      );
    },
  );
}
