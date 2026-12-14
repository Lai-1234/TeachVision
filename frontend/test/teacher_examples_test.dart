import 'dart:convert';
import 'dart:io';
import 'package:teachvision/features/assessment/assessment_progress.dart';
import 'package:teachvision/features/assessment/scoped_analysis.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/tutorial_page.dart';
import 'package:teachvision/theme/app_theme.dart';

void main() {
  test(
    'completed fictional records reload with every mark, review and skill-group TP',
    () async {
      final raw = File(
        '../fixtures/teacher_examples_complete_v2.json',
      ).readAsStringSync();
      final store = TeachingStore(read: () async => raw, write: (_) async {});
      await store.load();
      expect(store.loadError, isNull);
      expect(store.assessments.length, 4);
      expect(store.tpJudgements.length, 24);
      for (final a in store.assessments) {
        expect(a.setupComplete, isTrue);
        expect(a.guidance, isNotNull);
        expect(a.scoredCount, a.pupils.length);
        expect(AssessmentProgress(a).state, AssessmentProgressState.completed);
        for (final p in a.pupils) {
          final r = a.result(p.id);
          expect(r.files, isNotEmpty);
          expect(r.marking['state'], 'confirmed');
          expect(
            store
                .tpHistory(a.classId, p.id)
                .any((j) => j.assessmentId == a.id && j.evidence.isNotEmpty),
            isTrue,
          );
        }
      }
      expect(ScopedAnalysis(store.assessments).pendingReviews, isEmpty);
      store.dispose();
    },
  );

  testWidgets(
    'account fixtures load and display without storage footer or demo labels',
    (tester) async {
      final raw = File(
        '../fixtures/teacher_examples_v1.json',
      ).readAsStringSync();
      final store = TeachingStore(
        cloudBacked: true,
        read: () async => raw,
        write: (_) async {},
      );
      await store.load();
      addTearDown(store.dispose);
      expect(store.loadError, isNull);
      expect(store.classes.length, 2);
      expect(store.groups.length, 2);
      expect(store.assessments.length, 4);
      expect(store.classes.expand((c) => c.pupils).length, 16);
      expect(
        store.assessments.fold<int>(0, (sum, a) => sum + a.scoredCount),
        14,
      );
      expect(store.assessments.first.requiredReviews.length, 1);
      expect(store.tpJudgements, isEmpty);
      expect(store.hasDemoData, isFalse);
      for (final assessment in store.assessments) {
        expect(
          assessment.skillIds.every(
            (id) => curriculumSkills.any((s) => s.id == id),
          ),
          isTrue,
        );
        expect(
          assessment.pupils.every(
            (p) => store
                .classById(assessment.classId)!
                .pupils
                .any((c) => c.id == p.id),
          ),
          isTrue,
        );
      }
      // Round-trip using the actual store schema, rather than only checking JSON.
      final roundTrip = TeachingStore(
        read: () async => jsonEncode(store.toJson()),
        write: (_) async {},
      );
      await roundTrip.load();
      addTearDown(roundTrip.dispose);
      expect(roundTrip.loadError, isNull);
      expect(roundTrip.assessments.length, 4);
      store.tutorialOfferVersion = teachingTutorialVersion;
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: TeachingWorkspace(store: store),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saved online'), findsNothing);
      expect(find.byKey(const Key('workspace-storage')), findsNothing);
      expect(find.byKey(const Key('workspace-navigation')), findsOneWidget);
      expect(find.textContaining('Demo'), findsNothing);
      expect(find.textContaining('My assessments'), findsOneWidget);

      store.saveError = 'Storage temporarily unavailable';
      // A real save failure still has a retry action after removing normal status.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: TeachingWorkspace(store: store),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to save. Keep this page open and retry.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
