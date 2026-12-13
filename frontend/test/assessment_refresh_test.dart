import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_setup.dart';
import 'package:teachvision/features/assessment/question_generation.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

const skill = 'MY-MATH-Y6-KSSR2017-SP2.1.1';

Map<String, dynamic> draftResponse([int count = 10]) => {
  'title': 'Fictional fraction practice',
  'rationale': 'Draft for teacher review, not evidence of accuracy.',
  'questions': [
    for (var i = 0; i < count; i++)
      {
        'stem': 'Calculate ${i + 1}/2 divided by 1/2.',
        'kind': 'objective',
        'options': ['${i + 1}', '${i + 2}', '${i + 3}', '${i + 4}'],
        'answer': 'A',
        'explanation': '${i + 1}/2 multiplied by 2 equals ${i + 1}.',
        'marks': 1,
        'skillId': skill,
      },
  ],
};

Future<TeachingStore> fixture(
  MemoryTeachingStorage disk, {
  int step = 0,
  int version = 2,
}) async {
  final s = await teachingFixture(disk);
  s.groups.clear();
  await s.putGroup(
    const TeachingGroup(
      id: 'focus',
      classId: 'class',
      name: 'Fraction group',
      pupilIds: ['a', 'b'],
      observation: 'Fictional practice group',
    ),
  );
  await s.putAssessment(
    ClassAssessment(
      id: 'draft',
      classId: 'class',
      name: 'Fictional checkpoint',
      skillIds: const ['MY-MATH-Y6-KSSR2017-SP2.1.1'],
      maximum: '50',
      pupils: s.classes.first.pupils,
      settings: s.settings,
      createdAt: DateTime(2026, 12, 12),
      dueAt: DateTime.now().add(const Duration(days: 7)),
      setupComplete: false,
      setupStep: step,
      setupFlowVersion: version,
    ),
  );
  return s;
}

Future<void> show(WidgetTester tester, Finder target) async {
  final scroll = find
      .descendant(
        of: find.byType(AssessmentSetupPage),
        matching: find.byType(Scrollable),
      )
      .first;
  if (target.evaluate().isEmpty) {
    await tester.drag(scroll, const Offset(0, 10000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      target,
      220,
      scrollable: scroll,
      maxScrolls: 60,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await show(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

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
    'group identity and audience snapshot survive membership edits and reload',
    () async {
      final disk = MemoryTeachingStorage(), s = await fixture(disk);
      final original = s
          .assessment('draft')
          .copyWith(
            studyGroupId: 'focus',
            studyGroupName: 'Fraction group',
            pupils: s.classes.first.pupils
                .where((p) => ['a', 'b'].contains(p.id))
                .toList(),
            paperText: 'Q1',
            schemeText: 'Answer',
          );
      await s.putAssessment(original);
      await s.putGroup(
        const TeachingGroup(
          id: 'focus',
          classId: 'class',
          name: 'Changed group',
          pupilIds: ['c'],
          observation: 'Changed later',
        ),
      );
      final reload = disk.create();
      await reload.load();
      expect(reload.assessment('draft').pupils.map((p) => p.id), ['a', 'b']);
      expect(reload.assessment('draft').studyGroupName, 'Fraction group');
      await reload.completeAssessmentSetup(reload.assessment('draft'));
      expect(reload.assessment('draft').setupStep, 2);
      expect(
        () => reload.putAssessment(
          reload.assessment('draft').copyWith(pupils: []),
        ),
        throwsStateError,
      );
    },
  );

  test(
    'generation context uses only selected pupils and confirmed needs without identities',
    () async {
      final s = await fixture(MemoryTeachingStorage());
      final old = ClassAssessment(
        id: 'old',
        classId: 'class',
        name: 'Fictional earlier work',
        maximum: '100',
        pupils: s.classes.first.pupils,
        settings: s.settings,
        createdAt: DateTime(2026, 11),
        results: {
          'a': const PupilResult(
            pupilId: 'a',
            status: ResultStatus.marked,
            marks: '60',
            needs: [
              LearningNeed(skillId: skill, note: 'Aina adds the denominators.'),
            ],
          ),
          'b': const PupilResult(
            pupilId: 'b',
            status: ResultStatus.marked,
            marks: '39',
            stage: ScanStage.awaitingReview,
            needs: [
              LearningNeed(
                skillId: skill,
                note: 'PRIVATE_PENDING',
                origin: 'scan',
              ),
            ],
          ),
          'c': const PupilResult(
            pupilId: 'c',
            status: ResultStatus.marked,
            marks: '60',
            needs: [
              LearningNeed(skillId: skill, note: 'PRIVATE_OUTSIDE_GROUP'),
            ],
          ),
        },
      );
      await s.putAssessment(old);
      final target = s
          .assessment('draft')
          .copyWith(pupils: s.classes.first.pupils.take(2).toList());
      final context = generationNeeds(s, target);
      expect(context.single['pupilCount'], 1);
      expect(jsonEncode(context), isNot(contains('Aina')));
      expect(jsonEncode(context), isNot(contains('PRIVATE_')));
      Map<String, dynamic>? body;
      final client = MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(draftResponse()), 200);
      });
      final response = await generateAssessmentQuestions(
        s,
        target,
        'Fraction practice for Aina',
        10,
        'objective',
        client: client,
      );
      expect(response.questions.length, 10);
      expect(response.maximum, 10);
      expect(response.schemeText, contains('Q10. A'));
      expect(jsonEncode(body), isNot(contains('Aina')));
      expect(
        body!.keys,
        unorderedEquals([
          'prompt',
          'count',
          'format',
          'language',
          'school_type',
          'skillIds',
          'needs',
        ]),
      );
      expect(s.assessment('old').result('b').stage, ScanStage.awaitingReview);
      expect(s.tpJudgements, isEmpty);
    },
  );

  testWidgets(
    'select a study group and edit paper and answer scheme on one page',
    (tester) async {
      final disk = MemoryTeachingStorage(), s = await fixture(disk);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: AssessmentSetupPage(store: s, id: 'draft'),
        ),
      );
      await tester.pumpAndSettle();
      final groupChoice = find.descendant(
        of: find.byKey(const Key('assessment-audience-type')),
        matching: find.text('Study group'),
      );
      await tap(tester, groupChoice);
      expect(s.assessment('draft').studyGroupId, 'focus');
      expect(s.assessment('draft').pupils.map((p) => p.id), ['a', 'b']);
      await tap(tester, find.byKey(const Key('assessment-setup-next')));
      expect(find.text('2 / 3'), findsOneWidget);
      await show(tester, find.byKey(const Key('setup-paper-text')));
      await tester.enterText(
        find.byKey(const Key('setup-paper-text')),
        'Q1. A fictional question',
      );
      await show(tester, find.byKey(const Key('setup-scheme-text')));
      await tester.enterText(
        find.byKey(const Key('setup-scheme-text')),
        'Q1. A fictional answer',
      );
      final upload = tester.widget<OutlinedButton>(
        find.byKey(const Key('scheme-upload')),
      );
      expect(upload.style!.splashFactory, NoSplash.splashFactory);
      await tap(tester, find.byKey(const Key('assessment-setup-next')));
      expect(find.text('3 / 3'), findsOneWidget);
      await tap(tester, find.byKey(const Key('assessment-setup-next')));
      await tester.tap(find.byKey(const Key('dialog-confirm')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Fraction group'), findsOneWidget);
      final reload = disk.create();
      await reload.load();
      expect(reload.assessment('draft').setupComplete, isTrue);
      expect(reload.assessment('draft').studyGroupId, 'focus');
      expect(
        reload.assessment('draft').paperText,
        contains('fictional question'),
      );
      expect(
        reload.assessment('draft').schemeText,
        contains('fictional answer'),
      );
    },
  );

  testWidgets(
    'old answer-stage draft migrates to combined materials without losing text',
    (tester) async {
      final s = await fixture(MemoryTeachingStorage(), step: 2, version: 1);
      await s.putAssessment(
        s
            .assessment('draft')
            .copyWith(
              paperText: 'Original question',
              schemeText: 'Original answer',
            ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AssessmentSetupPage(store: s, id: 'draft'),
        ),
      );
      await tester.pumpAndSettle();
      expect(s.assessment('draft').setupFlowVersion, 2);
      expect(s.assessment('draft').setupStep, 1);
      expect(s.assessment('draft').paperText, 'Original question');
      expect(s.assessment('draft').schemeText, 'Original answer');
    },
  );

  testWidgets(
    'AI draft needs explicit review and apply; generated draft resumes after reload',
    (tester) async {
      final disk = MemoryTeachingStorage(), s = await fixture(disk, step: 1);
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: AssessmentSetupPage(
            store: s,
            id: 'draft',
            generateQuestions: (store, exam, prompt, count, format) async {
              calls++;
              return GeneratedQuestionDraft.fromJson(draftResponse(count));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(
        tester,
        find.descendant(
          of: find.byKey(const Key('assessment-question-source')),
          matching: find.text('AI draft'),
        ),
      );
      await show(tester, find.byKey(const Key('generation-prompt')));
      await tester.enterText(
        find.byKey(const Key('generation-prompt')),
        'Fraction questions suitable for the selected group',
      );
      await tap(tester, find.byKey(const Key('generate-assessment-questions')));
      expect(calls, 1);
      expect(s.assessment('draft').hasPaper, isFalse);
      await show(tester, find.byKey(const Key('apply-generated-questions')));
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('apply-generated-questions')),
            )
            .onPressed,
        isNull,
      );
      await tap(tester, find.byKey(const Key('generation-reviewed')));
      await tap(tester, find.byKey(const Key('apply-generated-questions')));
      expect(s.assessment('draft').paperText, contains('Q10.'));
      expect(s.assessment('draft').schemeText, contains('Q10. A'));
      expect(s.assessment('draft').maximum, '10');
      final reload = disk.create();
      await reload.load();
      expect(reload.assessment('draft').questionDraft!['response'], isNotNull);
      expect(reload.assessment('draft').questionDraft!['applied'], isTrue);
      expect(reload.assessment('draft').setupComplete, isFalse);
      expect(reload.tpJudgements, isEmpty);
    },
  );

  for (final (language, width, scale) in [
    ('en', 390.0, 1.0),
    ('ms', 320.0, 1.3),
  ]) {
    testWidgets(
      '$language refreshed audience, materials and home fit a phone',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final s = await fixture(MemoryTeachingStorage());
        s.settings = SchoolSettings(language: language);
        await s.putAssessment(
          s.assessment('draft').copyWith(settings: s.settings),
        );
        final boundaryKey = GlobalKey();
        Widget app(Widget child) => RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: TeachVisionTheme.light,
            builder: (context, content) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: content!,
            ),
            home: child,
          ),
        );
        Future<void> capture(String name) async {
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.runAsync(() async {
            final image =
                await (boundaryKey.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            Directory('build/assessment-refresh').createSync(recursive: true);
            File(
              'build/assessment-refresh/$name-$language.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        await tester.pumpWidget(
          app(AssessmentSetupPage(store: s, id: 'draft')),
        );
        await capture('audience');
        await tap(tester, find.byKey(const Key('assessment-setup-next')));
        await capture('materials');
        await show(tester, find.byKey(const Key('scheme-upload')));
        await capture('scheme');
        await tester.pumpWidget(app(TeachingWorkspace(store: s)));
        await tester.pumpAndSettle();
        if (find
            .byKey(const Key('tutorial-offer-skip'))
            .evaluate()
            .isNotEmpty) {
          await tester.tap(find.byKey(const Key('tutorial-offer-skip')));
        }
        await capture('home');
        expect(find.byType(TeachVisionLogo), findsOneWidget);
      },
    );
  }
}
