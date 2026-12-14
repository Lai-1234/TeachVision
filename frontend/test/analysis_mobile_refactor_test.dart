import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'package:teachvision/features/assessment/analysis_records.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/scoped_analysis.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/assessment/assessment_home.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'analysis_visuals_test.dart' show analysisFixture;
import 'pilot_test_helpers.dart';

void main() {
  for (final width in [320.0, 375.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
    for (final language in ['en', 'ms']) {
      testWidgets('Analysis layout at $width in $language preserves data', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = await analysisFixture(language: language);
        final records = jsonEncode(
          store.assessments.map((a) => a.toJson()).toList(),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: TeachVisionTheme.light,
            home: Scaffold(body: AnalysisOverviewPage(store: store)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('analysis-metrics')), findsOneWidget);
        expect(tester.takeException(), isNull);
        for (final scope in ['classRoom', 'studyGroup', 'assessment']) {
          await revealPilot(
            tester,
            find.byKey(ValueKey('analysis-scope-$scope')),
          );
          await tester.tap(find.byKey(ValueKey('analysis-scope-$scope')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(
          jsonEncode(store.assessments.map((a) => a.toJson()).toList()),
          records,
        );
        await tester.pumpWidget(const SizedBox());
        store.dispose();
      });
    }
  }
  testWidgets(
    'Completeness separates missing photos, unmarked work and absences',
    (tester) async {
      final store = await analysisFixture();
      await store.putResult('exam', const PupilResult(pupilId: 'b'));
      final records = jsonEncode(
        store.assessments.map((a) => a.toJson()).toList(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AnalysisOverviewPage(store: store)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('All required records complete'), findsNothing);
      expect(find.text('Unmarked work'), findsOneWidget);
      expect(find.text('Missing photos'), findsOneWidget);
      await revealPilot(tester, find.text('Absence records'));
      await tester.tap(find.text('Absence records'));
      await tester.pumpAndSettle();
      expect(find.text('Dina'), findsOneWidget);
      expect(find.text('Aina'), findsNothing);
      expect(
        jsonEncode(store.assessments.map((a) => a.toJson()).toList()),
        records,
      );
    },
  );
  testWidgets(
    'Complete records collapse and absent pupils retain their own entry',
    (tester) async {
      final store = TeachingStore(
        read: () async => File(
          '../fixtures/teacher_examples_complete_v2.json',
        ).readAsStringSync(),
        write: (_) async {},
      );
      await store.load();
      final exam = store.assessments.first;
      await store.putResult(
        exam.id,
        PupilResult(pupilId: exam.pupils.last.id, status: ResultStatus.absent),
      );
      final data = ScopedAnalysis(store.assessments, assessmentId: exam.id);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AnalysisRecords(
                store: store,
                data: data,
                reviewWork: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('All required records complete'), findsOneWidget);
      expect(find.text('Missing photos'), findsNothing);
      final tile = tester.widget<ExpansionTile>(find.byType(ExpansionTile));
      expect(tile.initiallyExpanded, isFalse);
      await tester.tap(find.text('All required records complete'));
      await tester.pumpAndSettle();
      expect(find.text('Absence records'), findsOneWidget);
    },
  );
  testWidgets(
    'Completed assessments stays centred immediately beneath current cards',
    (tester) async {
      final store = await analysisFixture();
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(body: AssessmentTodayPage(store: store)),
        ),
      );
      await tester.pumpAndSettle();
      final card = tester.getRect(
        find.byKey(const Key('home-assessment-exam')),
      );
      final button = tester.getRect(
        find.byKey(const Key('assessment-completed')),
      );
      expect((card.center.dx - button.center.dx).abs(), lessThan(1));
      expect(button.top - card.bottom, lessThan(30));
    },
  );
}
