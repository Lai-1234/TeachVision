import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_setup.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/mastery/tp_content_standards.dart';
import 'package:teachvision/features/mastery/tp_curriculum.dart';
import 'package:teachvision/features/mastery/tp_evidence.dart';
import 'package:teachvision/features/mastery/tp_models.dart';
import 'package:teachvision/features/mastery/tp_pages.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/assessment/year6_materials.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

const skill = 'MY-MATH-Y6-KSSR2017-SP2.1.1';
TpEvidence observation([
  String description =
      'Explained fraction division using eighths and justified the answer.',
]) => TpEvidence(
  id: 'oral-1',
  kind: TpEvidenceKind.oral,
  description: description,
  at: DateTime(2026, 1, 4),
);

Future<bool> record(
  TeachingStore store, {
  int? level = 3,
  TpScope scope = TpScope.topic,
  List<String> skills = const [skill],
  bool reviewed = true,
  List<TpEvidence>? evidence,
  String reason =
      'Working and oral explanation support the relevant descriptor.',
}) async => store.recordTp(
  classId: 'class',
  pupilId: 'b',
  tpScope: scope,
  topicCode: scope == TpScope.topic ? '2' : null,
  skillIds: scope == TpScope.topic ? skills : [],
  level: level,
  descriptor: scope == TpScope.topic
      ? tpTopic('2')!.descriptor(level?.clamp(1, 6) ?? 1, 'en')
      : 'Holistic review of content, reasoning, communication, attitudes and values.',
  curriculumReference: scope == TpScope.topic
      ? tpTopic('2')!.reference
      : overallTpReference,
  reason: reason,
  teacherName: 'Teacher A',
  learningReviewed: reviewed,
  evidence: evidence ?? [observation()],
);

Future<void> assessment(TeachingStore store) => store
    .putAssessment(
      ClassAssessment(
        id: 'exam',
        classId: 'class',
        name: 'Fraction checkpoint',
        maximum: '100',
        pupils: store.classes.single.pupils,
        settings: store.settings,
        createdAt: DateTime(2026, 1, 1),
        paperText: 'Divide fractions',
        schemeText: 'Show reasoning',
        skillIds: const [skill],
        results: const {
          'b': PupilResult(
            pupilId: 'b',
            marks: '35',
            status: ResultStatus.marked,
            findings: [
              ScanFinding(
                question: 'Q1',
                page: 1,
                observed: 'Incorrect reciprocal',
                interpretation: 'Tentative AI-only claim',
                alternative: 'Copying slip',
                check: 'Ask pupil',
                skillId: skill,
              ),
            ],
            needs: [
              LearningNeed(
                skillId: skill,
                note: 'Pending scan claim',
                origin: 'scan',
              ),
            ],
          ),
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
      if (File(path).existsSync()) {
        await (FontLoader(family)..addFont(
              Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
            ))
            .load();
      }
    }
  });

  test(
    'topic TP, overall TP and skill-group scopes remain separate; no change to marks or scan queue',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      await assessment(store);
      final before = jsonEncode(store.assessment('exam').toJson());
      expect(store.tpJudgements, isEmpty);
      await record(store, level: 4);
      await record(store, level: 2, scope: TpScope.overall);
      await record(store, level: 3, skills: []);
      expect(store.latestTp('class', 'b'), hasLength(3));
      expect(store.latestTp('class', 'a'), isEmpty);
      expect(store.latestTp('another-class', 'b'), isEmpty);
      expect(
        store
            .latestTp('class', 'b')
            .singleWhere((j) => j.scope == TpScope.overall)
            .level,
        2,
      );
      expect(jsonEncode(store.assessment('exam').toJson()), before);
      expect(store.assessment('exam').band('b'), ScoreBand.priority);
      expect(store.assessment('exam').requiredReviews.single.pupilId, 'b');
      final fresh = memory.create();
      await fresh.load();
      expect(fresh.latestTp('class', 'b'), hasLength(3));
      expect(fresh.assessment('exam').skillIds, [skill]);
      expect(fresh.assessment('exam').result('b').marks, '35');
    },
  );

  test(
    'reconsideration appends linked history and snapshots evidence; undetermined supersedes without TP0',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      await record(store, level: 2);
      final first = store.tpJudgements.single;
      await record(
        store,
        level: 4,
        evidence: [
          observation(
            'New follow-up task: independently explained and solved a routine problem.',
          ),
        ],
      );
      expect(store.tpJudgements.first.previousId, first.id);
      expect(
        store.tpJudgements.last.evidence.single.description,
        contains('eighths'),
      );
      await record(
        store,
        level: null,
        reviewed: false,
        evidence: [],
        reason:
            'Earlier evidence no longer sufficient for this scope; check again.',
      );
      expect(store.latestTp('class', 'b').single.level, isNull);
      expect(store.tpHistory('class', 'b').map((j) => j.level), [null, 4, 2]);
      expect(() => store.tpJudgements.clear(), throwsUnsupportedError);
      expect(() => first.evidence.clear(), throwsUnsupportedError);
      final raw = jsonDecode(memory.raw!) as Map<String, dynamic>;
      expect((raw['tpJudgements'] as List).first['level'], isNull);
      final legacy = raw..remove('tpJudgements');
      memory.raw = jsonEncode(legacy);
      final old = memory.create();
      await old.load();
      expect(old.loadError, isNull);
      expect(old.tpJudgements, isEmpty);
    },
  );

  test(
    'TP1–TP6 require evidence, descriptors and teacher review; bad levels/scopes/reasons cannot save',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      for (final level in [0, 7]) {
        await expectLater(record(store, level: level), throwsArgumentError);
      }
      await expectLater(record(store, evidence: []), throwsArgumentError);
      await expectLater(record(store, reviewed: false), throwsArgumentError);
      await expectLater(record(store, reason: '  '), throwsArgumentError);
      await expectLater(
        record(store, skills: [curriculumSkills.first.id]),
        throwsArgumentError,
      );
      await expectLater(
        record(store, evidence: [observation(), observation()]),
        throwsArgumentError,
      );
      expect(store.tpJudgements, isEmpty);
      expect(
        await record(
          store,
          level: null,
          evidence: [],
          reviewed: false,
          reason: 'Need further oral evidence.',
        ),
        isTrue,
      );
    },
  );

  test(
    'failed TP save leaves previous judgement intact; retry and concurrent normal save retain history',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      await record(store, level: 2);
      final saved = memory.raw;
      memory.fail = true;
      expect(await record(store, level: 4), isFalse);
      expect(store.tpJudgements.single.level, 2);
      expect(memory.raw, saved);
      memory.fail = false;
      final operations = await Future.wait([
        record(store, level: 4),
        store.save(),
      ]);
      expect(operations, everyElement(isTrue));
      final fresh = memory.create();
      await fresh.load();
      expect(fresh.tpHistory('class', 'b').map((j) => j.level), [4, 2]);
    },
  );

  test(
    'evidence candidates exclude tentative AI findings and pupils not checked in follow-up',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      await assessment(store);
      final pack = createYearSixSkillPack('2.1.1', 'en').copyWith(ready: true);
      final intervention = store.assignTo(
        pack,
        const TeachingTarget(classId: 'class', groupId: 'group'),
      );
      await store.putIntervention(
        intervention.copyWith(
          deliveredAt: DateTime(2026, 1, 2),
          checks: [
            FollowUpCheck(
              at: DateTime(2026, 1, 4),
              outcomes: const {
                'b': PupilOutcome.improving,
                'a': PupilOutcome.notChecked,
              },
              note: 'New evidence, checked Ben only.',
            ),
          ],
        ),
      );
      final ben = tpEvidenceOptions(store, 'class', 'b');
      expect(ben.where((e) => e.kind == TpEvidenceKind.followUp), hasLength(1));
      expect(
        ben.any((e) => e.description.contains('Pending scan claim')),
        isFalse,
      );
      expect(
        ben.any((e) => e.description.contains('Tentative AI-only claim')),
        isFalse,
      );
      expect(
        tpEvidenceOptions(
          store,
          'class',
          'a',
        ).where((e) => e.kind == TpEvidenceKind.followUp),
        isEmpty,
      );
      expect(tpEvidenceOptions(store, 'other-class', 'b'), isEmpty);
    },
  );

  test(
    'descriptor references cover every curriculum skill and SK in both languages',
    () {
      expect(tpTopics, hasLength(8));
      expect(
        tpTopics.expand((t) => t.skills).map((s) => s.id).toSet(),
        curriculumSkills.map((s) => s.id).toSet(),
      );
      for (final s in curriculumSkills) {
        expect(tpContentStandards, contains(contentStandardCode(s)));
      }
      for (final topic in tpTopics) {
        for (final language in ['en', 'ms']) {
          for (var level = 1; level <= 6; level++) {
            expect(topic.descriptor(level, language), isNotEmpty);
          }
        }
        expect(topic.reference, contains('EN p.'));
        expect(topic.reference, contains('BM p.'));
      }
    },
  );

  testWidgets(
    'assessment curriculum selection survives draft save and confirmed setup locks it',
    (tester) async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: AssessmentSetupPage(store: store),
        ),
      );
      await tester.pumpAndSettle();
      final topic = find.byKey(const ValueKey('tp-curriculum-2'));
      await tester.ensureVisible(topic);
      await tester.tap(topic);
      await tester.pumpAndSettle();
      final selection = find.byKey(const ValueKey('tp-skill-2.1.1'));
      await tester.ensureVisible(selection);
      await tester.tap(selection);
      await tester.pumpAndSettle();
      expect(store.assessments.single.skillIds, [skill]);
      final draft = store.assessments.single.copyWith(
        name: 'Test',
        paperText: 'Q1',
        schemeText: 'Answer',
        dueAt: DateTime(2026, 12),
      );
      await store.completeAssessmentSetup(draft);
      expect(
        () => store.putAssessment(
          store.assessments.single.copyWith(skillIds: []),
        ),
        throwsStateError,
      );
      final fresh = memory.create();
      await fresh.load();
      expect(fresh.assessments.single.skillIds, [skill]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'teacher explicitly records TP with oral evidence and can retrieve history',
    (tester) async {
      tester.view.physicalSize = const Size(1100, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      store.currentTeacherName = 'Teacher A';
      await assessment(store);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: TpPupilPage(store: store, classId: 'class', pupilId: 'b'),
        ),
      );
      await tester.tap(find.byKey(const Key('record-tp')));
      await tester.pumpAndSettle();
      expect(store.tpJudgements, isEmpty);
      // A percentage is never preselected as a TP.
      expect(find.text('Not yet determined'), findsOneWidget);
      final topic = find.byKey(const Key('tp-topic'));
      await tester.ensureVisible(topic);
      await tester.tap(topic);
      await tester.pumpAndSettle();
      await tester.tap(find.text(tpTopic('2')!.label('en')).last);
      await tester.pumpAndSettle();
      final level = find.byType(DropdownButtonFormField<int>);
      await tester.ensureVisible(level);
      await tester.tap(level);
      await tester.pumpAndSettle();
      await tester.tap(find.text('TP3').last);
      await tester.pumpAndSettle();
      final kind = find.byKey(const Key('tp-evidence-kind'));
      await tester.ensureVisible(kind);
      await tester.tap(kind);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oral response').last);
      await tester.pumpAndSettle();
      final note = find.byKey(const Key('tp-observation'));
      await tester.ensureVisible(note);
      await tester.enterText(
        note,
        'Ben explained the fraction division using a diagram in an oral check.',
      );
      final add = find.byKey(const Key('tp-add-evidence'));
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      final reason = find.byKey(const Key('tp-reason'));
      await tester.ensureVisible(reason);
      await tester.enterText(
        reason,
        'The observed explanation and worked task support the descriptor.',
      );
      final reviewed = find.byKey(const Key('tp-reviewed'));
      await tester.ensureVisible(reviewed);
      await tester.tap(reviewed);
      await tester.pumpAndSettle();
      final save = find.byKey(const Key('save-tp'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Save teacher TP judgement?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dialog-confirm')));
      await tester.pumpAndSettle();
      expect(store.tpJudgements.single.level, 3);
      expect(
        store.tpJudgements.single.evidence.single.kind,
        TpEvidenceKind.oral,
      );
      expect(store.assessment('exam').result('b').marks, '35');
      expect(find.text('TP3'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('tp-history')));
      await tester.tap(find.byKey(const Key('tp-history')));
      await tester.pumpAndSettle();
      expect(find.text('TP3'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overall judgement needs its own criteria; teacher can leave it undetermined without replacing topic TP',
    (tester) async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      store.currentTeacherName = 'Teacher A';
      await record(store, level: 3);
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: TpPupilPage(store: store, classId: 'class', pupilId: 'b'),
        ),
      );
      await tester.tap(find.byKey(const Key('record-tp')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tp-scope')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Overall mathematics').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tp-topic')), findsNothing);
      final level = find.byType(DropdownButtonFormField<int>);
      await tester.ensureVisible(level);
      await tester.tap(level);
      await tester.pumpAndSettle();
      await tester.tap(find.text('TP2').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('tp-descriptor')))
            .controller!
            .text,
        isEmpty,
      );
      final reason = find.byKey(const Key('tp-reason'));
      await tester.scrollUntilVisible(
        reason,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        reason,
        'Need evidence of mathematical processes, attitudes and values over time.',
      );
      final save = find.byKey(const Key('save-tp'));
      await tester.scrollUntilVisible(
        save,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(store.tpJudgements, hasLength(1));
      expect(find.text('Save teacher TP judgement?'), findsNothing);
      await tester.scrollUntilVisible(
        level,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(level);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not yet determined').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        save,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dialog-confirm')));
      await tester.pumpAndSettle();
      expect(store.latestTp('class', 'b'), hasLength(2));
      expect(store.tpJudgements.first.scope, TpScope.overall);
      expect(store.tpJudgements.first.level, isNull);
      expect(store.tpJudgements.first.evidence, isEmpty);
      expect(store.tpJudgements.last.level, 3);
    },
  );

  for (final language in ['en', 'ms']) {
    testWidgets(
      'TP form and history fit $language at phone width and preserve unset state',
      (tester) async {
        tester.view.physicalSize = const Size(360, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final memory = MemoryTeachingStorage(),
            store = await teachingFixture(memory);
        await store.putSettings(SchoolSettings(language: language));
        store.currentTeacherName = 'Teacher A';
        final boundary = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: TeachVisionTheme.light,
            home: RepaintBoundary(
              key: boundary,
              child: TpReviewPage(
                store: store,
                classId: 'class',
                pupilId: 'b',
                initialSkillIds: const [skill],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(tpTopic('2')!.label(language)), findsOneWidget);
        expect(store.tpJudgements, isEmpty);
        Future<void> capture(String stage) async {
          await tester.runAsync(() async {
            final image =
                await (boundary.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 1);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final directory = Directory('build/tp-preview')
              ..createSync(recursive: true);
            File(
              '${directory.path}/tp-$language-$stage-phone.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        await capture('scope');
        await tester.scrollUntilVisible(
          find.byKey(const Key('tp-descriptor')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await capture('descriptor');
        await tester.scrollUntilVisible(
          find.byKey(const Key('save-tp')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await capture('save');
        expect(tester.takeException(), isNull);
        await record(store, level: 3);
        await tester.pumpWidget(
          MaterialApp(
            theme: TeachVisionTheme.light,
            home: RepaintBoundary(
              key: boundary,
              child: TpPupilPage(store: store, classId: 'class', pupilId: 'b'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await capture('history');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
