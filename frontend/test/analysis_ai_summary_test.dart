import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/analysis_ai_summary.dart';
import 'package:teachvision/features/assessment/scoped_analysis.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'analysis_visuals_test.dart' show analysisFixture;

void main() {
  testWidgets(
    'summary uses scoped anonymous evidence, handles retry and shows structured actions',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = await analysisFixture();
      final data = ScopedAnalysis(store.assessments, assessmentId: 'exam');
      final input = analysisSummaryInput(store, data, 'assessment');
      final raw = jsonEncode(input);
      for (final p in data.roster.values) {
        expect(raw.contains(p.name), isFalse);
      }
      expect((input['pupils'] as List).length, 4);
      expect((input['pupils'] as List).any((p) => p['absent'] > 0), isTrue);
      var calls = 0;
      final pending = Completer<Map<String, dynamic>>();
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AnalysisAiSummary(
                store: store,
                data: data,
                input: input,
                runner: (_) {
                  calls++;
                  return calls == 1
                      ? Future.error(StateError('network failed'))
                      : pending.future;
                },
              ),
            ),
          ),
        ),
      );
      expect(calls, 0);
      final button = find.byKey(const Key('generate-analysis-summary'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.textContaining('AI summary unavailable'), findsOneWidget);
      await tester.tap(button);
      await tester.pump();
      expect(calls, 2);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      pending.complete({
        'conclusion': 'Review the missing work before choosing support.',
        'limitation': 'The selected assessment has unfinished review.',
        'focus': [],
        'grouping': {
          'decision': 'review_first',
          'skillId': '',
          'pupilKeys': [],
          'reason': 'Review evidence before choosing a group.',
        },
      });
      await tester.pumpAndSettle();
      expect(find.text('Conclusion'), findsOneWidget);
      expect(
        find.text('Review the missing work before choosing support.'),
        findsOneWidget,
      );
      expect(find.text('Would a study group help?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      store.dispose();
    },
  );
}
