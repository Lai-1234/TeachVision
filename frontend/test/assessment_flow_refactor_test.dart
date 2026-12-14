import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_reference.dart';
import 'package:teachvision/features/assessment/assessment_marking_page.dart';
import 'package:teachvision/features/assessment/pupil_results_page.dart';
import 'package:teachvision/features/assessment/question_generation.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'package:teachvision/features/mastery/tp_widgets.dart';
import 'package:teachvision/features/teaching/pack_cycle.dart';
import 'pack_module_test.dart' show setupPack, assignment;
import 'unified_marking_test.dart'
    show markingFixture, MemoryFiles, guide, aiDraft;

Future<void> tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      180,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 40,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

GeneratedQuestionDraft draft({bool common = true}) =>
    GeneratedQuestionDraft.fromJson({
      'title': 'Fraction assessment',
      'rationale': 'Existing test fixture',
      'questions': [
        for (var i = 0; i < 2; i++)
          {
            'stem': 'Q content $i',
            'kind': 'subjective',
            'options': <String>[],
            'answer': 'Answer $i',
            'explanation': common
                ? 'One method mark and one answer mark.'
                : 'Criterion $i',
            'marks': 2,
            'skillId': 'skill',
          },
      ],
    });

void main() {
  test(
    'Reference matches stored materials and rejects edited or unstructured pairs',
    () async {
      final s = await markingFixture(), d = draft();
      final a = s
          .assessment('exam')
          .copyWith(
            maximum: '4',
            paperText: d.paperText,
            schemeText: d.schemeText,
            questionDraft: {'applied': true, 'response': d.toJson()},
          );
      expect(referenceQuestions(s, a).length, 2);
      expect(
        referenceQuestions(s, a.copyWith(paperText: 'Edited Q2 first')),
        isEmpty,
      );
      expect(referenceQuestions(s, a.copyWith(questionDraft: {})), isEmpty);
    },
  );
  testWidgets(
    'Reference preserves unsaved marks, observations and notes without saving',
    (tester) async {
      final s = await markingFixture();
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: AssessmentMarkingPage(
            store: s,
            examId: 'exam',
            pupilId: 'a',
            files: MemoryFiles(),
            runner: (s, a, r, f) async => r == null ? guide : aiDraft(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final before = jsonEncode(s.toJson());
      await tester.enterText(find.byKey(const Key('marking-marks')), '30.5');
      await tester.scrollUntilVisible(
        find.byKey(const Key('marking-notes')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('marking-notes')),
        'Unsaved teacher observation.',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      for (final state in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        if (state.position.axis == Axis.vertical) state.position.jumpTo(0);
      }
      await tester.pump(const Duration(milliseconds: 100));
      for (final state in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        if (state.position.axis == Axis.vertical) state.position.jumpTo(0);
      }
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('marking-reference')));
      expect(find.text('Marking reference'), findsOneWidget);
      await tap(tester, find.byTooltip('Close').last);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('marking-marks')))
            .controller!
            .text,
        '30.5',
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('marking-notes')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('marking-notes')));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('marking-notes')))
            .controller!
            .text,
        'Unsaved teacher observation.',
      );
      expect(jsonEncode(s.toJson()), before);
      await tap(tester, find.byKey(const Key('marking-next')));
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tap(tester, find.text('Keep editing'));
      expect(
        tester
            .widget<AssessmentMarkingPage>(find.byType(AssessmentMarkingPage))
            .pupilId,
        'a',
      );
    },
  );
  testWidgets(
    'Save stays on pupil, prevents duplicate save and allows explicit next while AI works',
    (tester) async {
      final s = await markingFixture(),
          response = Completer<Map<String, dynamic>>();
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: AssessmentMarkingPage(
            store: s,
            examId: 'exam',
            pupilId: 'a',
            files: MemoryFiles(),
            runner: (s, a, r, f) async {
              calls++;
              return response.future;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('marking-marks')), '30.5');
      await tap(tester, find.byKey(const Key('marking-correct')));
      await tap(tester, find.text('1').last);
      await tester.tap(find.byKey(const Key('marking-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(s.assessment('exam').result('a').marks, '30.5');
      expect(find.byType(AssessmentMarkingPage), findsOneWidget);
      expect(calls, 1);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('marking-save')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('marking-next')));
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        tester
            .widget<AssessmentMarkingPage>(find.byType(AssessmentMarkingPage))
            .pupilId,
        'b',
      );
      response.complete(aiDraft());
      await tester.pumpAndSettle();
      expect(s.tpJudgements, isEmpty);
    },
  );
  testWidgets('TP help preserves descriptors and hides raw source details', (
    tester,
  ) async {
    final store = await markingFixture();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TpDescriptorHelp(
            skillIds: store.assessment('exam').skillIds,
            language: 'en',
          ),
        ),
      ),
    );
    await tap(tester, find.byTooltip('TP descriptors'));
    await tap(tester, find.text('Performance descriptor reference'));
    expect(find.text('TP1'), findsOneWidget);
    expect(find.text('TP6'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is SelectableText && (w.data ?? '').contains('http'),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
  for (final common in [true, false]) {
    testWidgets('Explicit marking criteria consolidate safely common=$common', (
      tester,
    ) async {
      final (store, _, original) = await setupPack();
      final module = Map<String, dynamic>.from(
        jsonDecode(jsonEncode(original.module)) as Map,
      );
      final questions =
          ((module['components'] as List).firstWhere(
                (c) => c['key'] == 'assessment',
              )['questions']
              as List);
      for (var i = 0; i < questions.length; i++) {
        questions[i]['criteria'] = common
            ? 'Method 1; answer 1.'
            : 'Unique criterion $i';
      }
      final pack = original.copyWith(module: module);
      final cycle = assignment(pack);
      final exam = packAssessment(cycle, 'assessment', store.settings);
      await store.savePackCycle(cycle, assessment: exam);
      expect(referenceQuestions(store, exam).length, questions.length);
      final before = jsonEncode(store.toJson());
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => openMarkingReference(context, store, exam),
                child: const Text('Reference'),
              ),
            ),
          ),
        ),
      );
      await tap(tester, find.text('Reference'));
      if (common) {
        expect(find.text('Marking criteria'), findsOneWidget);
        expect(find.text('Method 1; answer 1.'), findsOneWidget);
      } else {
        expect(find.text('Marking criteria'), findsNothing);
        expect(find.text('Unique criterion 0'), findsOneWidget);
      }
      await tap(tester, find.text('Questions only'));
      expect(find.text('Method 1; answer 1.'), findsNothing);
      expect(find.text('Unique criterion 0'), findsNothing);
      expect(jsonEncode(store.toJson()), before);
    });
  }
  for (final width in [320.0, 375.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('Results and marking reference work at $width', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final s = await markingFixture();
      final before = jsonEncode(s.toJson());
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: PupilResultsPage(store: s, examId: 'exam'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('19/50'), findsOneWidget);
      expect(find.text('Absent'), findsOneWidget);
      expect(find.byKey(const Key('results-view-analysis')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    openMarkingReference(context, s, s.assessment('exam')),
                child: const Text('Reference'),
              ),
            ),
          ),
        ),
      );
      await tap(tester, find.text('Reference'));
      await tap(tester, find.text('Questions only'));
      await tap(tester, find.text('With answers'));
      expect(tester.takeException(), isNull);
      expect(jsonEncode(s.toJson()), before);
    });
  }
}
