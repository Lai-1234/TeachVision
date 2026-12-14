import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_progress.dart';
import 'package:teachvision/features/assessment/assessment_home.dart';
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'package:teachvision/features/assessment/scoped_analysis.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/tutorial_page.dart';
import 'package:teachvision/features/teaching/teaching_widgets.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'analysis_visuals_test.dart' show analysisFixture;

ClassAssessment clone(ClassAssessment a, String id, {DateTime? at}) =>
    ClassAssessment.fromJson({
      ...a.toJson(),
      'id': id,
      if (at != null) 'createdAt': at.toIso8601String(),
    });

void main() {
  testWidgets(
    'shared interactive cards expose visible keyboard focus and activate with Enter',
    (tester) async {
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(
            body: Center(
              child: TeachingActionSurface(
                onTap: () => opened = true,
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Open assessment'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(TeachingActionSurface),
              matching: find.byType(Material),
            )
            .first,
      );
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.side.color, AppColors.brand);
      expect(shape.side.width, 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(opened, isTrue);
    },
  );
  test(
    'actual text and focus token pairs meet the selected contrast thresholds',
    () {
      double contrast(Color a, Color b) {
        final x = a.computeLuminance(), y = b.computeLuminance();
        return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
      }

      for (final bg in [
        AppColors.surface,
        AppColors.background,
        AppColors.navigation,
        AppColors.section,
        AppColors.mint,
      ]) {
        for (final fg in [
          AppColors.ink,
          AppColors.body,
          AppColors.muted,
          AppColors.brand,
          AppColors.tealInk,
          AppColors.amberInk,
          AppColors.dangerInk,
        ]) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5));
        }
        expect(contrast(AppColors.outline, bg), greaterThanOrEqualTo(3));
      }
    },
  );
  test(
    'completion preserves absences and does not confuse setup with review',
    () async {
      final s = await analysisFixture();
      var a = s.assessment('exam').copyWith(completedAt: DateTime(2026, 1, 1));
      expect(AssessmentProgress(a).state, AssessmentProgressState.inProgress);
      expect(AssessmentProgress(a).marked, 3);
      expect(AssessmentProgress(a).absent, 1);
      expect(AssessmentProgress(a).fraction, .75);
      a = a.copyWith(
        results: {
          ...a.results,
          'a': a
              .result('a')
              .copyWith(
                stage: ScanStage.reviewed,
                reviewedAt: DateTime(2026, 1, 2),
              ),
        },
      );
      expect(AssessmentProgress(a).state, AssessmentProgressState.completed);
      a = a.copyWith(
        results: {
          ...a.results,
          'b': a.result('b').copyWith(stage: ScanStage.awaitingReview),
        },
      );
      expect(AssessmentProgress(a).state, AssessmentProgressState.inProgress);
      expect(AssessmentProgress(a.copyWith(pupils: [])).fraction, 0);
      expect(
        AssessmentProgress(a.copyWith(pupils: [])).state,
        AssessmentProgressState.ready,
      );
      expect(
        AssessmentProgress(a.copyWith(setupComplete: false)).state,
        AssessmentProgressState.draft,
      );
      expect(s.tpJudgements, isEmpty);
    },
  );
  test(
    'review workload counts pupils separately from work and includes optional AI drafts',
    () async {
      final s = await analysisFixture(), a = s.assessment('exam');
      final second = clone(
        a.copyWith(
          results: {
            ...a.results,
            'b': a.result('b').copyWith(stage: ScanStage.awaitingReview),
          },
        ),
        'second',
        at: DateTime(2026, 2, 1),
      );
      final d = ScopedAnalysis(
        [a, second],
        classId: a.classId,
        pupils: a.pupils,
      );
      expect(d.pendingPupils, 2);
      expect(d.pendingReviews.length, 3);
      expect(d.optionalUnreviewed, 3);
      expect(d.latest.length, 3); // absence is never converted to zero
      expect(d.mean, closeTo(59.333333, .00001));
      expect(d.needs.values.any((ids) => ids.contains('a')), isFalse);
    },
  );
  testWidgets(
    'working dashboard hides example-view controls without deleting stored fixtures',
    (tester) async {
      final s = await analysisFixture();
      s.tutorialOfferVersion = teachingTutorialVersion;
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: TeachingWorkspace(store: s),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Demo examples'), findsNothing);
      expect(find.text('My records'), findsNothing);
      expect(
        find.byKey(const ValueKey('home-assessment-exam')),
        findsOneWidget,
      );
      expect(s.assessments.length, 1);
      await tester.tap(find.text('Analysis').last);
      await tester.pumpAndSettle();
      expect(find.text('Demo examples'), findsNothing);
      expect(find.text('3/4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'search status and sort combine across forty assessments and survive opening details',
    (tester) async {
      final s = await analysisFixture(), original = s.assessment('exam');
      for (var i = 0; i < 40; i++) {
        await s.putAssessment(
          clone(
            original.copyWith(
              name: 'Checkpoint ${i.toString().padLeft(2, '0')}',
              results: {},
            ),
            'copy-$i',
            at: DateTime(2026, 2, i + 1),
          ),
        );
      }
      final done = original.copyWith(
        results: {
          ...original.results,
          'a': original
              .result('a')
              .copyWith(stage: ScanStage.reviewed, reviewedAt: DateTime(2026)),
        },
      );
      await s.putAssessment(clone(done, 'complete'));
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(body: AssessmentTodayPage(store: s)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TeachingActionSurface), findsNWidgets(3));
      expect(find.byKey(const Key('home-assessment-complete')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('assessment-more')));
      await tester.tap(find.byKey(const Key('assessment-more')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-assessment-copy-34')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('assessment-search-toggle')),
      );
      await tester.tap(find.byKey(const Key('assessment-search-toggle')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('assessment-search')),
        'Checkpoint 03',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home-assessment-copy-3')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('home-assessment-copy-2')),
        findsNothing,
      );
      await tester.ensureVisible(find.byKey(const Key('assessment-completed')));
      await tester.tap(find.byKey(const Key('assessment-completed')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-assessment-complete')), findsOneWidget);
      expect(find.byType(TeachingActionSurface), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home-assessment-copy-3')),
      );
      await tester.tap(find.byKey(const ValueKey('home-assessment-copy-3')));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('assessment-search')))
            .controller!
            .text,
        'Checkpoint 03',
      );
      expect(s.assessments.length, 42);
      await tester.ensureVisible(find.byKey(const Key('assessment-search')));
      await tester.enterText(
        find.byKey(const Key('assessment-search')),
        'Checkpoint',
      );
      await tester.tap(find.byKey(const Key('assessment-filters')));
      await tester.pumpAndSettle();
      final sort = find.byWidgetPredicate(
        (w) =>
            w is DropdownButtonFormField<String> &&
            w.decoration.labelText == 'Sort',
      );
      if (sort.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          sort,
          150,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(sort);
      await tester.tap(sort);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name').last);
      await tester.pumpAndSettle();
      final first = find.byKey(const ValueKey('home-assessment-copy-0'));
      await tester.ensureVisible(first);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(first).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('home-assessment-copy-1')))
              .dy,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('compact cards and scrolling wordmark work on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 465);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = await analysisFixture();
    store.tutorialOfferVersion = teachingTutorialVersion;
    final exam = store.assessment('exam');
    final title =
        'Read and write the numbers to ten million using a place-value chart';
    await store.putAssessment(
      clone(
        exam.copyWith(
          name: title,
          dueAt: DateTime.now().add(const Duration(days: 2)),
        ),
        'long',
        at: DateTime(2026, 2),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await store.putAssessment(
        clone(
          exam.copyWith(name: 'Practice $i'),
          'set-$i',
          at: DateTime(2025, 1, i + 1),
        ),
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: TeachVisionTheme.light,
        home: TeachingWorkspace(store: store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Due soon'), findsOneWidget);
    final label = tester.widget<Text>(find.text(title));
    expect(label.maxLines, 1);
    expect(label.overflow, TextOverflow.ellipsis);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    final scroll = find.descendant(
      of: find.byType(AssessmentTodayPage),
      matching: find.byType(Scrollable),
    );
    final header = find.byKey(const Key('workspace-wordmark'));
    expect(tester.getSize(header).height, 48);
    await tester.drag(scroll, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getSize(header).height, 0);
    await tester.drag(scroll, const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(tester.getSize(header).height, 48);
    await tester.tap(find.byKey(const Key('home-assessment-long')));
    await tester.pumpAndSettle();
    expect(find.text('Assessment'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('edit-marks')));

    await tester.tap(find.byKey(const Key('edit-marks')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('marking-notes')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('marking-notes')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'review queue removes resolved work and keeps optional drafts pending',
    (tester) async {
      final s = await analysisFixture();
      await s.putResult(
        'exam',
        s
            .assessment('exam')
            .result('b')
            .copyWith(stage: ScanStage.awaitingReview),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(body: AnalysisOverviewPage(store: s)),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byKey(const Key('analysis-next-action'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('2 pupils · 2 pieces of work'), findsOneWidget);
      await s.putResult(
        'exam',
        s
            .assessment('exam')
            .result('a')
            .copyWith(
              stage: ScanStage.reviewed,
              reviewedAt: DateTime(2026, 12, 13),
            ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aina'), findsNothing);
      expect(find.text('Ben'), findsOneWidget);
      expect(find.text('1 pupil · 1 piece of work'), findsOneWidget);
      await s.putResult(
        'exam',
        s
            .assessment('exam')
            .result('b')
            .copyWith(
              stage: ScanStage.reviewed,
              reviewedAt: DateTime(2026, 12, 13),
            ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No work waiting for review.'), findsOneWidget);
    },
  );
  for (final (language, width, scale) in [
    ('en', 320.0, 2.0),
    ('ms', 320.0, 2.0),
    ('en', 768.0, 1.0),
    ('ms', 1440.0, 1.0),
  ]) {
    testWidgets(
      '$language workspace at $width and $scale text keeps top-level destinations operable',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final s = await analysisFixture(language: language);
        s.tutorialOfferVersion = teachingTutorialVersion;
        await tester.pumpWidget(
          MaterialApp(
            theme: TeachVisionTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: TeachingWorkspace(store: s),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final label
            in language == 'en'
                ? ['Analysis', 'Classes', 'Discover', 'Profile', 'Assessments']
                : ['Analisis', 'Kelas', 'Teroka', 'Profil', 'Pentaksiran']) {
          await tester.tap(find.text(label).last);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$label at $width/$scale',
          );
        }
        expect(find.byKey(const Key('workspace-storage')), findsNothing);
        expect(find.text('Saved online'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
