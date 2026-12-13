import 'pilot_test_helpers.dart' show selectFractionScope;
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/assessment/year6_materials.dart';
import 'package:teachvision/features/assessment/research_packs.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/teaching_pdf.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

void main() {
  setUpAll(() async {
    final file = File('C:/Windows/Fonts/arial.ttf');
    if (file.existsSync()) {
      await (FontLoader('Roboto')..addFont(
            Future.value(ByteData.sublistView(file.readAsBytesSync())),
          ))
          .load();
    }
  });
  test(
    'draft round-trip, legacy migration and explicit completion preserve results',
    () async {
      final storage = MemoryTeachingStorage();
      final store = await teachingFixture(storage);
      final a = ClassAssessment(
        id: 'draft',
        classId: 'class',
        name: 'Checkpoint',
        maximum: '50',
        pupils: store.classes.single.pupils,
        settings: store.settings,
        createdAt: DateTime(2026),
        dueAt: DateTime(2026, 11, 1, 16),
        setupComplete: false,
        setupStep: 2,
        paperText: 'Q1. 1/2 divided by 1/4',
      );
      await store.putAssessment(a);
      expect(
        () => store.putResult(
          a.id,
          const PupilResult(
            pupilId: 'a',
            status: ResultStatus.marked,
            marks: '19',
          ),
        ),
        throwsStateError,
      );
      expect(() => store.completeAssessmentSetup(a), throwsStateError);
      final loaded = storage.create();
      await loaded.load();
      expect(loaded.assessment(a.id).setupStep, 2);
      expect(loaded.assessment(a.id).paperText, contains('Q1'));
      expect(loaded.assessment(a.id).canAnalyse, isFalse);
      await loaded.completeAssessmentSetup(
        a.copyWith(schemeText: 'Q1. 2, because two quarters fit into a half.'),
      );
      expect(loaded.assessment(a.id).canAnalyse, isFalse);
      await loaded.putResult(
        a.id,
        const PupilResult(
          pupilId: 'a',
          status: ResultStatus.marked,
          marks: '19',
        ),
      );
      expect(loaded.assessment(a.id).canAnalyse, isTrue);
      final legacy = loaded.assessment(a.id).toJson()..remove('setupComplete');
      expect(ClassAssessment.fromJson(legacy).canAnalyse, isTrue);
      legacy['results'] = <String, dynamic>{};
      expect(ClassAssessment.fromJson(legacy).setupComplete, isFalse);
      final reopened = loaded.assessment(a.id).copyWith(setupComplete: false);
      expect(reopened.canAnalyse, isFalse);
      expect(reopened.result('a').marks, '19');
      expect(suggestedStudyGroups(reopened), isEmpty);
    },
  );

  test(
    'all 38 standards have separate bilingual practice, follow-up, provenance and export',
    () async {
      expect(
        yearSixLessons.map((l) => l.code).toSet(),
        curriculumSkills.map((s) => s.code).toSet(),
      );
      expect(curriculumSkills.map((s) => s.topicEn).toSet(), hasLength(8));
      final output = Directory('build/year6-materials')
        ..createSync(recursive: true);
      for (final language in ['en', 'ms']) {
        for (final skill in curriculumSkills) {
          final p = createYearSixSkillPack(skill.code, language);
          expect(p.valid, isTrue, reason: '${skill.code}/$language');
          expect(p.ready, isFalse);
          expect(p.skillIds, [skill.id]);
          expect(p.sourceNote, contains('BM p.'));
          expect(p.sourceNote, contains('EN p.'));
          expect(researchPackForSkill(skill.id), isNotNull);
          expect(p.questions, hasLength(3));
          expect(p.teachingNotes, isNotEmpty);
          expect(
            p.followUp.single.prompt,
            isNot(isIn(p.questions.map((q) => q.prompt))),
          );
          final bm = createYearSixSkillPack(skill.code, 'ms');
          final en = createYearSixSkillPack(skill.code, 'en');
          expect(bm.explanation, isNot(en.explanation));
          for (final kind in PackDocument.values) {
            final bytes = await buildTeachingPdf(p, kind);
            expect(bytes.length, greaterThan(1000));
            File(
              '${output.path}/${skill.code}-$language-${kind.name}.pdf',
            ).writeAsBytesSync(bytes);
          }
        }
      }
    },
  );

  testWidgets(
    'setup resumes after reload and analysis remains empty until setup and marks are complete',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> tap(Finder finder) async {
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            250,
            scrollable: find
                .descendant(
                  of: find.byType(AnalysisOverviewPage).evaluate().isNotEmpty
                      ? find.byType(AnalysisOverviewPage)
                      : find.byType(ListView).last,
                  matching: find.byType(Scrollable),
                )
                .first,
            maxScrolls: 30,
          );
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final storage = MemoryTeachingStorage();
      var store = await teachingFixture(storage);
      Widget app() => MaterialApp(
        theme: TeachVisionTheme.light,
        home: TeachingWorkspace(key: ValueKey(store), store: store),
      );
      await tester.pumpWidget(app());
      await tap(find.byKey(const Key('home-create-assessment')));
      await tester.enterText(
        find.byKey(const Key('exam-name')),
        'October checkpoint',
      );
      expect(find.byKey(const Key('setup-paper-text')), findsNothing);
      expect(find.byKey(const Key('edit-marks')), findsNothing);
      await tap(find.byKey(const Key('assessment-due')));
      await tap(find.text('OK'));
      await tap(find.text('OK'));
      await selectFractionScope(tester);
      await tap(find.byKey(const Key('assessment-setup-next')));
      await tester.enterText(
        find.byKey(const Key('setup-paper-text')),
        'Q1. 3/4 divided by 1/8.',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam-name')), findsOneWidget);
      expect(find.text('Previous'), findsNothing);
      await tap(find.byKey(const Key('assessment-setup-next')));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('setup-paper-text')))
            .controller!
            .text,
        contains('3/4'),
      );
      await tap(find.byKey(const Key('save-assessment-draft')));
      final id = store.assessments.single.id;
      expect(store.assessment(id).setupComplete, isFalse);
      store = storage.create();
      await store.load();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tap(find.text('Analysis').last);
      expect(find.text('No results yet'), findsNothing);
      expect(find.text('Average score'), findsOneWidget);
      expect(find.text('\u2014'), findsWidgets);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Download assessment report'), findsNothing);
      await tap(find.text('Assessments').last);
      final draft = find.byKey(ValueKey('home-draft-$id'));
      await tester.scrollUntilVisible(
        draft,
        200,
        scrollable: find
            .descendant(
              of: find.byType(AnalysisOverviewPage).evaluate().isNotEmpty
                  ? find.byType(AnalysisOverviewPage)
                  : find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(draft);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('setup-paper-text')))
            .controller!
            .text,
        contains('3/4'),
      );
      await tap(find.byKey(const Key('assessment-setup-next')));
      expect(find.byKey(const Key('assessment-setup-error')), findsOneWidget);
      expect(store.assessment(id).setupComplete, isFalse);
      await tester.enterText(
        find.byKey(const Key('setup-scheme-text')),
        'Q1. 6. Six eighths fit into three quarters.',
      );
      await tap(find.byKey(const Key('assessment-setup-next')));
      await tap(find.byKey(const Key('assessment-setup-next')));
      expect(find.byType(AlertDialog), findsOneWidget);
      await tap(find.byKey(const Key('dialog-confirm')));
      expect(store.assessment(id).setupComplete, isTrue);
      expect(find.text('Analysis and group suggestions'), findsNothing);
      expect(find.text('Download assessment report'), findsNothing);
      await tap(find.byKey(const Key('bulk-marks')));
      await tap(find.byKey(const Key('results-manual')));
      await tester.enterText(find.byKey(const Key('mark-a')), '19');
      await tap(find.byKey(const Key('save-marks')));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text('Analysis').last);
      expect(find.textContaining('October checkpoint'), findsWidgets);
      await tap(find.byKey(ValueKey('analysis-detail-$id')));
      await tap(find.byKey(const Key('assessment-report-details')));
      expect(find.text('Download assessment report'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Setup stays locked while results and the deadline remain editable.
      await tap(find.text('Assessments').last);
      await tap(find.byKey(ValueKey('home-assessment-$id')));
      expect(find.text('Edit assessment setup'), findsNothing);
      expect(store.assessment(id).setupComplete, isTrue);
      expect(store.assessment(id).result('a').marks, '19');
      expect(store.assessment(id).completedAt, isNotNull);
      expect(
        () =>
            store.putAssessment(store.assessment(id).copyWith(maximum: '100')),
        throwsStateError,
      );
      expect(
        () => store.putAssessment(
          store.assessment(id).copyWith(setupComplete: false),
        ),
        throwsStateError,
      );
      await store.putAssessment(
        store.assessment(id).copyWith(dueAt: DateTime(2026, 12, 1, 12)),
      );
      expect(store.assessment(id).dueAt, DateTime(2026, 12, 1, 12));
    },
  );
}
