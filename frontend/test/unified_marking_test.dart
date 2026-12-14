import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_marking_page.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';
import 'package:teachvision/features/assessment/evidence_repository.dart';
import 'package:teachvision/features/mastery/tp_models.dart';
import 'package:teachvision/features/teaching/cloud_workspace.dart';
import 'package:teachvision/features/teaching/class_pages.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'analysis_visuals_test.dart' show analysisFixture, fraction;
import 'teaching_workflow_test.dart' show MemoryTeachingStorage;

const guide = {
  'summary': 'A fraction checkpoint: explain division and show a method.',
  'questionCount': 2,
  'checks': [
    {
      'id': 'strategy',
      'prompt': 'Did the pupil explain a method independently?',
    },
  ],
};
Map<String, dynamic> aiDraft({bool readable = true}) => {
  'readable': readable,
  'summary': 'Teacher reports a fraction-division error.',
  'suggestedTp': readable ? 3 : null,
  'reason':
      'Reported explanation supports a provisional skill-group judgement; teacher must check.',
  'needs': readable
      ? [
          {
            'skillId': fraction.id,
            'note': 'Revisit fraction division.',
            'evidence':
                'Teacher reports multiplying rather than using a reciprocal.',
          },
        ]
      : [],
};

class MemoryFiles implements EvidenceRepository {
  @override
  Future<Uint8List?> get(String scope, String id) async =>
      Uint8List.fromList([1, 2]);
  @override
  Future<void> put(String scope, String id, Uint8List bytes) async {}
}

Future<TeachingStore> markingFixture() async {
  final s = await analysisFixture();
  await s.setMissingAssessmentSkills('exam', [fraction.id]);
  await s.putAssessment(s.assessment('exam').copyWith(guidance: guide));
  s.currentTeacherName = 'Fictional teacher';
  return s;
}

Future<void> draftInput(
  TeachingStore s, {
  String marks = '30',
  bool photos = false,
}) => s
    .putResult(
      'exam',
      s
          .assessment('exam')
          .result('a')
          .copyWith(
            marks: marks,
            status: ResultStatus.marked,
            needs: [],
            files: photos
                ? const [
                    EvidenceFile(
                      id: 'photo',
                      name: 'work.png',
                      mime: 'image/png',
                      size: 2,
                    ),
                  ]
                : [],
            marking: {
              'teacherNote': 'Uses multiplication without the reciprocal.',
              'correct': 1,
              'total': 2,
              'checks': {'Independent explanation?': 'Yes'},
              'state': 'queued',
            },
          ),
    )
    .then((_) {});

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
    'migration archives examples and overall judgements without mutating source',
    () async {
      final s = await markingFixture(), source = s.toJson();
      (source['classes'] as List).add({
        'id': 'demo-v1-class',
        'name': 'Example',
        'pupils': [],
      });
      source['tpJudgements'] = [
        {'id': 'old-overall', 'scope': 'overall'},
        {'id': 'topic-record', 'scope': 'topic'},
      ];
      final before = jsonEncode(source), clean = teacherRecordsOnly(source);
      expect((clean['classes'] as List).length, 1);
      expect((clean['tpJudgements'] as List).single['id'], 'topic-record');
      expect(jsonEncode(source), before);
      final merged = mergeTeacherRecords(clean, {
        ...clean,
        'classes': [
          {'id': 'class', 'name': 'Newer cloud name', 'pupils': []},
        ],
      });
      expect((merged['classes'] as List).single['name'], 'Newer cloud name');
    },
  );
  test(
    'marks and notes are durable before AI and unconfirmed suggestions do not enter TP or needs',
    () async {
      final s = await markingFixture();
      await draftInput(s);
      final response = Completer<Map<String, dynamic>>();
      final operation = s.marking.start(
        'exam',
        'a',
        MemoryFiles(),
        runner: (store, a, r, f) async {
          expect(
            r!.marking['teacherNote'],
            'Uses multiplication without the reciprocal.',
          );
          expect(r.marks, '30');
          return response.future;
        },
      );
      await Future<void>.delayed(Duration.zero);
      expect(s.assessment('exam').result('a').marking['state'], 'working');
      expect(s.tpJudgements, isEmpty);
      response.complete(aiDraft());
      await operation;
      expect(s.assessment('exam').result('a').marking['state'], 'ready');
      expect(s.assessment('exam').result('a').needs, isEmpty);
      expect(s.tpJudgements, isEmpty);
      expect(
        await s.confirmAssessmentJudgement(
          'exam',
          'a',
          level: 4,
          acceptedNeeds: [0],
          reason: 'Teacher checked the method and reasoning.',
          reviewed: true,
        ),
        isTrue,
      );
      expect(s.tpJudgements.single.scope, TpScope.skillGroup);
      expect(s.tpJudgements.single.assessmentId, 'exam');
      expect(s.tpJudgements.single.level, 4); // teacher overrides AI3
      expect(s.assessment('exam').result('a').marks, '30');
      expect(
        s.assessment('exam').result('a').needs.single.note,
        'Revisit fraction division.',
      );
      expect(
        s.assessment('exam').result('a').marking['teacherNote'],
        'Uses multiplication without the reciprocal.',
      );
    },
  );
  test(
    'below 40 requires a work photo and unreadable evidence cannot confirm TP',
    () async {
      final s = await markingFixture();
      await draftInput(s, marks: '19');
      var calls = 0;
      await s.marking.start(
        'exam',
        'a',
        MemoryFiles(),
        runner: (store, a, r, f) async {
          calls++;
          return aiDraft();
        },
      );
      expect(calls, 0);
      expect(s.tpJudgements, isEmpty);
      await draftInput(s, marks: '19', photos: true);
      await s.marking.start(
        'exam',
        'a',
        MemoryFiles(),
        runner: (store, a, r, f) async => aiDraft(readable: false),
      );
      expect(
        () => s.confirmAssessmentJudgement(
          'exam',
          'a',
          level: 6,
          acceptedNeeds: [],
          reason: 'Unclear image',
          reviewed: true,
        ),
        throwsStateError,
      );
      expect(s.tpJudgements, isEmpty);
    },
  );
  test(
    'stale responses never overwrite edited teacher notes or publish TP',
    () async {
      final s = await markingFixture();
      await draftInput(s);
      final response = Completer<Map<String, dynamic>>();
      final work = s.marking.start(
        'exam',
        'a',
        MemoryFiles(),
        runner: (store, a, r, f) => response.future,
      );
      await Future<void>.delayed(Duration.zero);
      final r = s.assessment('exam').result('a');
      await s.putResult(
        'exam',
        r.copyWith(
          marking: {
            ...r.marking,
            'teacherNote': 'New teacher observation',
            'state': 'queued',
          },
        ),
      );
      response.complete(aiDraft());
      await work;
      expect(
        s.assessment('exam').result('a').marking['teacherNote'],
        'New teacher observation',
      );
      expect(s.assessment('exam').result('a').marking['ai'], isNull);
      expect(s.tpJudgements, isEmpty);
    },
  );
  test(
    'save failure retains the AI response and retry does not call the provider again',
    () async {
      final disk = MemoryTeachingStorage(), base = await markingFixture();
      disk.raw = jsonEncode(base.toJson());
      final s = disk.create();
      await s.load();
      await draftInput(s);
      var calls = 0;
      await s.marking.start(
        'exam',
        'a',
        MemoryFiles(),
        runner: (store, a, r, f) async {
          calls++;
          disk.fail = true;
          return aiDraft();
        },
      );
      expect(s.assessment('exam').result('a').marking['state'], 'saveFailed');
      expect(s.tpJudgements, isEmpty);
      disk.fail = false;
      await s.marking.start(
        'exam',
        'a',
        MemoryFiles(),
        runner: (store, a, r, f) async {
          calls++;
          return aiDraft();
        },
      );
      expect(calls, 1);
      expect(s.assessment('exam').result('a').marking['state'], 'ready');
      disk.fail = true;
      expect(
        await s.confirmAssessmentJudgement(
          'exam',
          'a',
          level: 3,
          acceptedNeeds: [0],
          reason: 'Checked reasoning',
          reviewed: true,
        ),
        isFalse,
      );
      expect(s.tpJudgements, isEmpty);
      expect(s.assessment('exam').result('a').needs, isEmpty);
    },
  );
  test('new overall mathematics judgements are rejected', () async {
    final s = await markingFixture();
    expect(
      () => s.recordTp(
        classId: 'class',
        pupilId: 'a',
        tpScope: TpScope.overall,
        level: null,
        descriptor: '',
        curriculumReference: 'Archived reference',
        reason: 'Old scope',
        teacherName: 'Teacher',
        learningReviewed: false,
      ),
      throwsArgumentError,
    );
  });
  testWidgets(
    'one marking form saves in place then requires explicit teacher confirmation',
    (tester) async {
      final s = await markingFixture();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: TeachVisionTheme.light,
          home: AssessmentMarkingPage(
            store: s,
            examId: 'exam',
            pupilId: 'a',
            files: MemoryFiles(),
            runner: (store, a, r, f) async => r == null ? guide : aiDraft(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Overall mathematics'), findsNothing);
      expect(find.byKey(const Key('tp-topic')), findsNothing);
      await tester.enterText(
        find.byKey(const Key('marking-notes')),
        'Uses multiplication without a reciprocal.',
      );
      final marks = find.byKey(const Key('marking-marks'));
      await tester.ensureVisible(marks);
      await tester.enterText(marks, '30');
      final correct = find.byKey(const Key('marking-correct'));
      await tester.ensureVisible(correct);
      await tester.tap(correct);
      await tester.pumpAndSettle();
      await tester.tap(find.text('1').last);
      await tester.pumpAndSettle();
      final save = find.byKey(const Key('marking-save'));
      await tester.scrollUntilVisible(
        save,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byType(AssessmentMarkingPage), findsOneWidget);
      expect(s.tpJudgements, isEmpty);
      final checked = find.byKey(const Key('combined-reviewed-a'));
      await tester.scrollUntilVisible(
        checked,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(checked);
      await tester.pumpAndSettle();
      await tester.ensureVisible(checked);
      await tester.pumpAndSettle();
      await tester.tap(checked);
      await tester.pumpAndSettle();
      final confirm = find.byKey(const Key('combined-confirm-a'));
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(s.tpJudgements.single.level, 3);
      expect(
        s.assessment('exam').result('a').needs,
        isEmpty,
      ); // suggestions are not preselected
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('class assessment list opens the chosen assessment analysis', (
    tester,
  ) async {
    final s = await markingFixture();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TeachVisionTheme.light,
        home: ClassDetailPage(store: s, classId: 'class'),
      ),
    );
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('class-assessment-exam'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AssessmentAnalysisPage>(find.byType(AssessmentAnalysisPage))
          .initialId,
      'exam',
    );
    expect(tester.takeException(), isNull);
  });
  for (final (language, width, scale) in [
    ('en', 390.0, 1.0),
    ('ms', 320.0, 2.0),
  ]) {
    testWidgets('$language unified marking reflows at $width and $scale text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final s = await markingFixture();
      await s.putSettings(SchoolSettings(language: language));
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: TeachVisionTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: AssessmentMarkingPage(
              store: s,
              examId: 'exam',
              pupilId: 'a',
              runner: (store, a, r, f) async => guide,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final img =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(
          '../output/unified-marking-2026-12-13',
        ).createSync(recursive: true);
        File(
          '../output/unified-marking-2026-12-13/marking-$language.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        img.dispose();
      });
    });
  }
}
