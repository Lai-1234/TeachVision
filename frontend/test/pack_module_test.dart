import 'package:teachvision/features/teaching/pack_generation.dart';
import 'package:teachvision/features/teaching/pack_visual.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/pack_cycle.dart';
import 'package:teachvision/features/teaching/pack_module_page.dart';
import 'package:teachvision/features/teaching/pack_module_form.dart';
import 'package:teachvision/features/teaching/pack_activity.dart';
import 'package:teachvision/features/teaching/pack_module_pdf.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart' show MemoryTeachingStorage;

const skill = 'MY-MATH-Y6-KSSR2017-SP2.1.1';
Map<String, dynamic> fixture() => Map<String, dynamic>.from(
  jsonDecode(
        File('test/fixtures/teaching_pack_contract.json').readAsStringSync(),
      )
      as Map,
);
Future<(TeachingStore, MemoryTeachingStorage, TeachingPack)> setupPack() async {
  final memory = MemoryTeachingStorage();
  final store = memory.create();
  await store.load();
  await store.putClass(
    const TeachingClass(
      id: 'class',
      name: '6 Amanah',
      pupils: [
        ClassPupil(id: 'a', name: 'Aina'),
        ClassPupil(id: 'b', name: 'Ben'),
        ClassPupil(id: 'c', name: 'Chong'),
      ],
    ),
  );
  final pack = packFromDraft(
    fixture(),
    skills: [skill],
    language: 'en',
    duration: 60,
    target: const TeachingTarget(classId: 'class'),
  );
  await store.putPack(pack.copyWith(ready: true));
  return (store, memory, store.packs.single);
}

TeachingIntervention assignment(TeachingPack pack) => TeachingIntervention(
  id: 'cycle',
  classId: 'class',
  groupId: 'group',
  groupName: 'Fraction support',
  className: '6 Amanah',
  observation: 'Recorded need',
  pupils: const [
    ClassPupil(id: 'a', name: 'Aina'),
    ClassPupil(id: 'b', name: 'Ben'),
  ],
  pack: pack,
  createdAt: DateTime(2026),
  assessmentId: 'pack-exam-cycle',
  cycle: const {'version': 1},
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'assignment and assessment save together, retain snapshots, and survive reload',
    () async {
      final (store, memory, pack) = await setupPack();
      final cycle = assignment(pack);
      final exam = packAssessment(cycle, 'assessment', store.settings);
      memory.fail = true;
      expect(await store.savePackCycle(cycle, assessment: exam), isFalse);
      expect(store.interventions, isEmpty);
      expect(store.assessments, isEmpty);
      memory.fail = false;
      expect(await store.savePackCycle(cycle, assessment: exam), isTrue);
      await store.savePackCycle(cycle, assessment: exam);
      expect(store.interventions.length, 1);
      expect(store.assessments.length, 1);
      final reload = memory.create();
      await reload.load();
      expect(reload.loadError, isNull);
      expect(reload.interventions.single.pupils.length, 2);
      expect(reload.assessments.single.pupils.length, 2);
      expect(packComponents(reload.interventions.single.pack).length, 8);
      final reassess = packAssessment(cycle, 'reassessment', store.settings);
      expect(reassess.paperText, isNot(exam.paperText));
      expect(reassess.skillIds, exam.skillIds);
      await store.savePackCycle(
        cycle.copyWith(cycle: {'version': 1, 'reassessmentId': reassess.id}),
        assessment: reassess,
      );
      expect(store.assessments.length, 2);
      expect(
        cycleAssessment(store, store.interventions.single)!.id,
        reassess.id,
      );
    },
  );
  test(
    'mastery needs current evidence and a teacher decision and invalidates on new marks',
    () async {
      final (store, memory, pack) = await setupPack();
      final cycle = assignment(pack);
      final exam = packAssessment(cycle, 'assessment', store.settings);
      await store.savePackCycle(cycle, assessment: exam);
      await store.putResult(
        exam.id,
        const PupilResult(
          pupilId: 'a',
          status: ResultStatus.marked,
          marks: '8',
        ),
      );
      final current = store.assessment(exam.id),
          signature = masteryFingerprint(store.assessment(exam.id), 'a');
      expect(packLearningState(cycle, current, 'a'), 'Mastery check');
      expect(
        () => recordPackMastery(
          store,
          cycle.id,
          'a',
          expectedFingerprint: signature,
          reason: '',
          independent: true,
          resolved: true,
        ),
        throwsStateError,
      );
      expect(
        () => recordPackMastery(
          store,
          cycle.id,
          'a',
          expectedFingerprint: signature,
          reason: 'Explains method',
          independent: false,
          resolved: true,
        ),
        throwsStateError,
      );
      memory.fail = true;
      expect(
        await recordPackMastery(
          store,
          cycle.id,
          'a',
          expectedFingerprint: signature,
          reason: 'Explains method independently',
          independent: true,
          resolved: true,
        ),
        isFalse,
      );
      expect(
        masteryConfirmed(store.interventions.single, current, 'a'),
        isFalse,
      );
      memory.fail = false;
      expect(
        await recordPackMastery(
          store,
          cycle.id,
          'a',
          expectedFingerprint: signature,
          reason: 'Explains method independently',
          independent: true,
          resolved: true,
        ),
        isTrue,
      );
      expect(
        masteryConfirmed(store.interventions.single, current, 'a'),
        isTrue,
      );
      expect(store.tpJudgements, isEmpty);
      await store.putResult(
        exam.id,
        const PupilResult(
          pupilId: 'a',
          status: ResultStatus.marked,
          marks: '7',
        ),
      );
      expect(
        masteryConfirmed(
          store.interventions.single,
          store.assessment(exam.id),
          'a',
        ),
        isFalse,
      );
      expect(
        () => recordPackMastery(
          store,
          cycle.id,
          'a',
          expectedFingerprint: signature,
          reason: 'Old evidence',
          independent: true,
          resolved: true,
        ),
        throwsStateError,
      );
    },
  );
  test('all components export printable content and answer schemes', () async {
    final (_, _, pack) = await setupPack();
    for (final c in packComponents(pack)) {
      final bytes = await buildPackComponentPdf(pack, c, answers: true);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    }
  });
  test(
    'prompt carries verified skills and no identifying recipient names',
    () async {
      final (store, _, pack) = await setupPack();
      final prompt = teachingPackPrompt(
        store,
        const TeachingTarget(classId: 'class'),
        pack.skillIds,
        'en',
        60,
        'Use fraction bars and guided practice.',
      );
      expect(prompt, contains('Year 6'));
      expect(prompt, contains('2.1.1'));
      expect(prompt, contains('fraction bars'));
      expect(prompt, isNot(contains('Aina')));
      final request = packGenerationRequest(
        store,
        const TeachingTarget(classId: 'class'),
        pack.skillIds,
        'en',
        60,
        teacherRequest: 'Help Aina use fraction bars.',
      );
      expect(request['teacherRequest'], isNot(contains('Aina')));
    },
  );
  for (final diagram in [
    {
      'kind': 'fractionBars',
      'title': 'Equal parts',
      'caption': 'One whole has four parts.',
      'labels': ['One half', 'One quarter'],
      'values': [2, 1],
      'denominator': 4,
    },
    {
      'kind': 'numberLine',
      'title': 'Position',
      'caption': 'The marker is halfway.',
      'labels': ['Start', 'End', 'Half'],
      'values': [0, 1, .5],
      'denominator': 1,
    },
    {
      'kind': 'bars',
      'title': 'Compare',
      'caption': 'Compare the quantities.',
      'labels': ['First', 'Second'],
      'values': [2, 5],
      'denominator': 1,
    },
    {
      'kind': 'steps',
      'title': 'Method',
      'caption': 'Explain each step.',
      'labels': ['Find a reciprocal', 'Multiply and simplify'],
      'values': [],
      'denominator': 1,
    },
  ]) {
    testWidgets('diagram ${diagram['kind']} reflows at large phone text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SingleChildScrollView(child: PackVisual(visual: diagram)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  for (final (width, scale) in [(320.0, 2.0), (390.0, 1.0), (1440.0, 1.0)]) {
    testWidgets('pack sections and records reflow at $width / $scale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (store, _, pack) = await setupPack();
      final cycle = assignment(pack);
      final exam = packAssessment(cycle, 'assessment', store.settings);
      await store.savePackCycle(cycle, assessment: exam);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: PackModulePage(
            store: store,
            initialPack: pack,
            assignmentId: cycle.id,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Check pupil work',
        'Pupil progress',
        'Next steps',
        'Teacher guide',
        'Pupil pages',
      ]) {
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, 10000),
        );
        await tester.pumpAndSettle();
        final f = find.widgetWithText(ChoiceChip, label);
        await tester.scrollUntilVisible(
          f,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(child: PackActivity(store: store)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Opened (1)'), findsOneWidget);
      expect(find.text('Applied (1)'), findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: PackModuleForm(
            store: store,
            initialTarget: const TeachingTarget(classId: 'class'),
            initialSkills: const [skill],
            generator: (_) async => fixture(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final generate = find.byKey(const Key('generate-teaching-pack'));
      await tester.scrollUntilVisible(
        generate,
        300,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 40,
      );
      await tester.tap(generate);
      await tester.pumpAndSettle();
      expect(find.byType(PackModulePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
