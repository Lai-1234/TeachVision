import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';
import 'package:teachvision/features/assessment/analysis_snapshot.dart';
import 'package:teachvision/features/assessment/overview_heatmap.dart';
import 'package:teachvision/features/assessment/scoped_analysis.dart';
import 'teaching_workflow_test.dart' show MemoryTeachingStorage;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'analysis_visuals_test.dart' show analysisFixture;
import 'pilot_test_helpers.dart';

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
  for (final (language, width) in [('en', 390.0), ('ms', 320.0)]) {
    testWidgets(
      'categorised $language charts use actual results and filter drill-down to group pupils',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = await analysisFixture(language: language),
            key = GlobalKey();
        final original = store.assessment('exam');
        await store.putAssessment(
          ClassAssessment(
            id: 'second',
            classId: 'class',
            name: 'Second checkpoint',
            maximum: '100',
            pupils: original.pupils,
            settings: store.settings,
            createdAt: DateTime(2026, 2, 1),
            results: {
              'b': const PupilResult(
                pupilId: 'b',
                status: ResultStatus.marked,
                marks: '70',
              ),
              'c': const PupilResult(
                pupilId: 'c',
                status: ResultStatus.marked,
                marks: '90',
              ),
            },
          ),
        );
        await store.putGroup(
          TeachingGroup(
            id: 'group',
            classId: 'class',
            name: 'Fraction support',
            pupilIds: ['b'],
            observation: 'A specific learning need',
          ),
        );
        Future<void> tap(Finder finder) async {
          if (find.byType(AnalysisOverviewPage).evaluate().isNotEmpty ||
              find.byType(AssessmentAnalysisPage).evaluate().isNotEmpty) {
            await revealPilot(tester, finder);
          }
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

        Future<void> capture(String name) async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final img = await boundary.toImage(pixelRatio: 2);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            Directory('build/current-analysis').createSync(recursive: true);
            File(
              'build/current-analysis/$name.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            img.dispose();
          });
        }

        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: TeachVisionTheme.light,
              home: TeachingWorkspace(store: store),
            ),
          ),
        );
        await tap(find.text(language == 'ms' ? 'Analisis' : 'Analysis').last);
        await openPilotDetails(tester, 'analysis-score-details');
        expect(find.byType(BarChart), findsOneWidget);
        await capture('assessment-$language');
        await tap(find.byKey(const Key('analysis-scope-classRoom')));
        expect(find.text('3/4'), findsOneWidget);
        await capture('class-$language');
        await tap(
          find.text(
            language == 'ms'
                ? 'Markah pentaksiran mengikut masa'
                : 'Assessment scores over time',
          ),
        );
        expect(find.byType(LineChart), findsOneWidget);
        await capture('trend-$language');
        await tester.drag(
          find
              .descendant(
                of: find.byType(AnalysisOverviewPage),
                matching: find.byType(Scrollable),
              )
              .first,
          const Offset(0, 3000),
        );
        await tester.pumpAndSettle();
        await tap(find.byKey(const Key('analysis-scope-studyGroup')));
        expect(find.text('1/1'), findsOneWidget);
        expect(find.text('70.0%'), findsOneWidget);
        await capture('group-$language');
        await openPilotDetails(tester, 'analysis-heatmap-details');
        await tap(find.byKey(const ValueKey('overview-cell-b-2')));
        expect(find.text('Needs a same-whole model.'), findsOneWidget);
        await tap(find.byTooltip(language == 'ms' ? 'Tutup' : 'Close'));
        await tap(find.byKey(const Key('overview-followup-view')));
        await capture('heatmap-group-$language');
        await tap(find.byKey(const ValueKey('overview-cell-b-2')));
        expect(
          find.text(language == 'ms' ? 'Bertambah baik' : 'Improving'),
          findsWidgets,
        );
        await tap(find.byTooltip(language == 'ms' ? 'Tutup' : 'Close'));

        await openPilotDetails(tester, 'analysis-assessment-details');
        await tap(find.byKey(const Key('analysis-detail-exam')));
        await openPilotDetails(tester, 'assessment-score-details');
        expect(find.textContaining('1/1'), findsWidgets);
        await openPilotDetails(tester, 'assessment-report-details');
        await tap(
          find.text(language == 'ms' ? 'Laporan murid' : 'Pupil reports'),
        );
        expect(find.text('Ben'), findsWidgets);
        expect(find.text('Aina'), findsNothing);
        expect(find.text('Chong'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final (language, width) in [
    ('en', 1440.0),
    ('en', 390.0),
    ('ms', 320.0),
  ]) {
    testWidgets(
      'empty $language dashboard at $width keeps graphs and heatmap without inventing results',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = MemoryTeachingStorage().create();
        await store.load();
        await store.putSettings(SchoolSettings(language: language));
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: TeachVisionTheme.light,
              home: TeachingWorkspace(store: store),
            ),
          ),
        );
        await tester.tap(
          find.text(language == 'ms' ? 'Analisis' : 'Analysis').last,
        );
        await tester.pumpAndSettle();
        expect(find.text('No results yet'), findsNothing);
        expect(
          find.text(language == 'ms' ? 'Purata markah' : 'Average score'),
          findsOneWidget,
        );
        await openPilotDetails(tester, 'analysis-score-details');
        expect(
          tester
              .widget<BarChart>(find.byKey(const Key('analysis-score-chart')))
              .data
              .barGroups,
          isEmpty,
        );
        final outer = find
            .descendant(
              of: find.byType(AnalysisOverviewPage),
              matching: find.byType(Scrollable),
            )
            .first;
        Future<void> capture(String name) async {
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1.5),
                bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            Directory('build/empty-analysis').createSync(recursive: true);
            File(
              'build/empty-analysis/$name-$language-${width.toInt()}.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        await capture('dashboard');
        await tester.scrollUntilVisible(
          find.byKey(const Key('analysis-trend-chart')),
          300,
          scrollable: outer,
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<LineChart>(find.byKey(const Key('analysis-trend-chart')))
              .data
              .lineBarsData,
          isEmpty,
        );
        await openPilotDetails(tester, 'analysis-heatmap-details');
        await revealPilot(
          tester,
          find.byKey(const Key('overview-heatmap-topic')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'overview-cell-empty-',
                ),
          ),
          findsNWidgets(32),
        );
        await capture('heatmap');
        await tester.drag(outer, const Offset(0, 5000));
        await tester.pumpAndSettle();
        for (final scope in ['classRoom', 'studyGroup']) {
          await revealPilot(
            tester,
            find.byKey(ValueKey('analysis-scope-$scope')),
          );
          await tester.tap(find.byKey(ValueKey('analysis-scope-$scope')));
          await tester.pumpAndSettle();
          await openPilotDetails(tester, 'analysis-score-details');
          expect(
            tester
                .widget<BarChart>(find.byKey(const Key('analysis-score-chart')))
                .data
                .barGroups,
            isEmpty,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  test(
    'overview heatmap preserves latest recorded needs and separately dated follow-ups',
    () async {
      final store = await analysisFixture();
      final a = store.assessment('exam'),
          skill = a.result('b').needs.first.skillId;
      final next = ClassAssessment.fromJson({
        ...a.toJson(),
        'id': 'later',
        'createdAt': DateTime(2026, 2, 1).toIso8601String(),
        'results': {
          'b': PupilResult(
            pupilId: 'b',
            status: ResultStatus.marked,
            marks: '35',
            needs: [LearningNeed(skillId: skill, note: 'Later recorded need')],
          ).toJson(),
        },
      });
      await store.putAssessment(next);
      final data = ScopedAnalysis(store.assessments, pupilIds: {'b'});
      final map = OverviewEvidenceMap(data, store);
      expect(map.learning[('b', skill)]!.exam.id, 'later');
      expect(
        map.learning[('b', skill)]!.cell.needs.single.note,
        'Later recorded need',
      );
      expect(
        map.followUp[('b', skill)]!.cell.followUpState,
        LearningCellState.improving,
      );
      expect(map.learning.keys.any((k) => k.$1 != 'b'), isFalse);
    },
  );
  testWidgets(
    'completed assessment without marks keeps its roster; a missing group never shows another scope data',
    (tester) async {
      final store = await analysisFixture();
      store.groups.clear();
      final old = store.assessment('exam');
      await store.putAssessment(
        ClassAssessment(
          id: 'unmarked',
          classId: old.classId,
          name: 'Ready for marks',
          maximum: '50',
          pupils: old.pupils,
          settings: old.settings,
          createdAt: DateTime(2026, 3, 1),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(body: AnalysisOverviewPage(store: store)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Ready for marks'), findsOneWidget);
      await openPilotDetails(tester, 'analysis-score-details');
      expect(
        tester
            .widget<BarChart>(find.byKey(const Key('analysis-score-chart')))
            .data
            .barGroups,
        isEmpty,
      );
      await revealPilot(
        tester,
        find.byKey(const Key('analysis-scope-studyGroup')),
      );
      await tester.tap(find.byKey(const Key('analysis-scope-studyGroup')));
      await tester.pumpAndSettle();
      await openPilotDetails(tester, 'analysis-score-details');
      expect(
        tester
            .widget<BarChart>(find.byKey(const Key('analysis-score-chart')))
            .data
            .barGroups,
        isEmpty,
      );
      await revealPilot(tester, find.text('Average score'));
      expect(find.text('Average score'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
