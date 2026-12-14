import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'pilot_test_helpers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/assessment/evidence_repository.dart';
import 'package:teachvision/features/assessment/overview_heatmap.dart';
import 'package:teachvision/features/assessment/scoped_analysis.dart';
import 'package:teachvision/features/teaching/demo_data.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart' show MemoryTeachingStorage;

class DemoFiles implements EvidenceRepository {
  final values = <String, Uint8List>{};
  bool fail = false;
  @override
  Future<Uint8List?> get(String scope, String id) async => values['$scope:$id'];
  @override
  Future<void> put(String scope, String id, Uint8List bytes) async {
    if (fail) throw const FileSystemException('Simulated file failure');
    values['$scope:$id'] = bytes;
  }
}

class AutoDemoStore extends TeachingStore {
  AutoDemoStore(MemoryTeachingStorage memory, this.files, this.assets)
    : super(includeDemoData: true, read: memory.read, write: memory.write);
  final DemoFiles files;
  final Map<String, Uint8List> assets;
  @override
  Future<bool> addDemoData({
    DateTime? now,
    EvidenceRepository? repository,
    Future<Uint8List> Function(String)? assetLoader,
  }) => super.addDemoData(
    now: DateTime(2026, 10, 23, 12),
    repository: files,
    assetLoader: (path) async => assets[path]!,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 23, 12);
  final assets = {
    for (final asset in teachingDemoAssets)
      asset: File(asset).readAsBytesSync(),
  };
  final sizes = assets.map((key, value) => MapEntry(key, value.length));
  Future<bool> seed(TeachingStore store, DemoFiles files) => store.addDemoData(
    now: now,
    repository: files,
    assetLoader: (asset) async => assets[asset]!,
  );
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
    'demo links, marks, scan rule, dates and bilingual materials are coherent',
    () {
      final demo = createTeachingDemo(now, sizes);
      expect(demo.classes.length, 3);
      expect(demo.classes.expand((c) => c.pupils).length, 60);
      expect(demo.assessments.length, 9);
      expect(demo.assessments.where((a) => a.canAnalyse).length, 6);
      expect(demo.assessments.where((a) => !a.setupComplete).length, 2);
      expect(demo.groups.length, 12);
      expect(demo.interventions.length, 18);
      expect(demo.packs.length, 12);
      expect(demo.bookmarks.length, 6);
      expect(demo.profile.demo, isTrue);
      expect(demo.assessments.first.canAnalyse, isTrue);
      final ids = demo.classes.expand((c) => c.pupils).map((p) => p.id).toSet();
      expect(ids.length, 60);
      final stages = <ScanStage>{};
      for (final exam in demo.assessments) {
        final c = demo.classes.singleWhere((c) => c.id == exam.classId);
        expect(exam.pupils.map((p) => p.id), c.pupils.map((p) => p.id));
        expect(exam.dueAt!.isAfter(exam.createdAt), isTrue);
        if (exam.setupComplete) {
          expect(exam.hasPaper && exam.hasScheme, isTrue);
          expect(exam.completedAt!.isBefore(exam.createdAt), isFalse);
        }
        for (final r in exam.results.values) {
          stages.add(r.stage);
          expect(ids, contains(r.pupilId));
          expect(() => exam.band(r.pupilId), returnsNormally);
          if (r.status != ResultStatus.marked) expect(r.marks, isNull);
          if (r.stage == ScanStage.reviewed) {
            expect(r.reviewedAt!.isBefore(exam.completedAt!), isFalse);
            expect(r.files, isNotEmpty);
            expect(r.findings.any((f) => f.accepted), isTrue);
          }
          for (final n in r.needs) {
            expect(curriculumSkill(n.skillId), isNotNull);
          }
        }
      }
      expect(
        stages,
        containsAll([
          ScanStage.needed,
          ScanStage.uploaded,
          ScanStage.clearer,
          ScanStage.awaitingReview,
          ScanStage.reviewed,
        ]),
      );
      for (final group in demo.groups) {
        final exam = demo.assessments.singleWhere(
          (a) => a.id == group.assessmentId,
        );
        expect(group.classId, exam.classId);
        for (final pupil in group.pupilIds) {
          final r = exam.result(pupil);
          expect(r.needs.any((n) => n.skillId == group.skillId), isTrue);
          if (exam.band(pupil) == ScoreBand.priority) {
            expect(r.stage, ScanStage.reviewed);
            expect(r.reviewedAt, isNotNull);
          }
        }
      }
      for (final plan in demo.interventions) {
        final c = demo.classes.singleWhere((c) => c.id == plan.classId);
        expect(
          plan.pupils.every((p) => c.pupils.any((cp) => cp.id == p.id)),
          isTrue,
        );
        expect(plan.pack.ready && plan.pack.valid, isTrue);
        expect(
          plan.pack.language,
          c.settings!.language == 'ms' ? 'Bahasa Melayu' : 'English',
        );
        expect(plan.pack.teachingNotes, isNotEmpty);
        expect(plan.pack.updatedAt.isAfter(plan.createdAt), isFalse);
        if (plan.assessmentId != null) {
          final exam = demo.assessments.singleWhere(
            (a) => a.id == plan.assessmentId,
          );
          for (final pupil in plan.pupils) {
            if (exam.band(pupil.id) == ScoreBand.priority) {
              expect(
                exam.result(pupil.id).reviewedAt!.isAfter(plan.createdAt),
                isFalse,
              );
            }
          }
        }
        if (plan.assignmentKind == 'question') {
          expect(plan.pack.questions.length, 1);
        }
        if (plan.deliveredAt != null) {
          expect(plan.deliveredAt!.isBefore(plan.createdAt), isFalse);
        }
        for (final check in plan.checks) {
          expect(check.at.isBefore(plan.deliveredAt!), isFalse);
          expect(
            check.outcomes.keys.every(
              (id) => plan.pupils.any((p) => p.id == id),
            ),
            isTrue,
          );
        }
      }
      final analysis = ScopedAnalysis(demo.assessments);
      expect(analysis.roster.length, 60);
      expect(analysis.latest.length, 57);
      expect(analysis.trend.length, 6);
      expect(
        analysis.needs.keys
            .map((id) => curriculumSkill(id)!.topicEn)
            .toSet()
            .length,
        8,
      );
      final baseline = demo.assessments.singleWhere(
        (a) => a.id == 'demo-v1-exam-0-baseline',
      );
      expect(
        baseline.band('demo-v1-pupil-0-3'),
        ScoreBand.consolidation,
      ); // exactly 40
      expect(
        baseline.band('demo-v1-pupil-0-7'),
        ScoreBand.extension,
      ); // exactly 70
      expect(
        baseline.band('demo-v1-pupil-0-12'),
        ScoreBand.priority,
      ); // genuine zero
      expect(
        baseline.band('demo-v1-pupil-0-18'),
        ScoreBand.notAssessed,
      ); // absent
    },
  );

  test(
    'installation merges, saves once and preserves edits after reload',
    () async {
      final memory = MemoryTeachingStorage(), files = DemoFiles();
      final original = memory.create();
      await original.load();
      const realClass = TeachingClass(
        id: 'existing',
        name: 'My class',
        pupils: [
          ClassPupil(id: 'existing-pupil', name: 'Teacher entered pupil'),
        ],
      );
      const profile = TeacherProfile(
        name: 'My teacher',
        email: '',
        school: 'My school',
        subject: 'Maths',
        year: '6',
        experience: '',
        qualification: '',
        bio: '',
      );
      await original.putClass(realClass);
      await original.putTeacherProfile(profile);
      await original.putSettings(
        const SchoolSettings(schoolType: 'SJKC', language: 'ms'),
      );
      expect(await seed(original, files), isTrue);
      expect(original.classes.length, 4);
      expect(original.classById('existing')!.toJson(), realClass.toJson());
      expect(original.teacherProfile!.toJson(), profile.toJson());
      expect(original.settings.schoolType, 'SJKC');
      expect(original.settings.language, 'ms');
      expect(
        files.values.length,
        createTeachingDemo(now, sizes).evidence.length,
      );
      for (final e in createTeachingDemo(now, sizes).evidence) {
        expect(RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(e.file.id), isTrue);
        expect(await files.get(original.scope, e.file.id), assets[e.asset]);
        expect(await files.get('another-teacher', e.file.id), isNull);
        expect(e.file.size, assets[e.asset]!.length);
      }
      final exam = original.assessments.first,
          pupil = original.assessments.first.pupils.first;
      await original.putResult(
        exam.id,
        exam.result(pupil.id).copyWith(marks: '17'),
      );
      final saved = memory.raw;
      expect(await seed(original, files), isTrue);
      expect(memory.raw, saved);
      final reload = TeachingStore(
        includeDemoData: true,
        read: memory.read,
        write: memory.write,
      );
      await reload
          .load(); // Must not reinstall assets or replace the edited mark.
      expect(reload.loaded, isTrue);
      expect(reload.loadError, isNull);
      expect(reload.assessment(exam.id).result(pupil.id).marks, '17');
      expect(reload.toJson(), jsonDecode(saved!));
      expect(
        () => reload.putAssessment(exam.copyWith(maximum: '99')),
        throwsStateError,
      );
      expect(reload.hasDemoData, isTrue);
    },
  );

  test(
    'app-owned workspace installs automatically and can retry an interrupted install',
    () async {
      final memory = MemoryTeachingStorage(), files = DemoFiles();
      final existing = memory.create();
      await existing.load();
      await existing.putClass(
        const TeachingClass(id: 'existing', name: 'Existing class', pupils: []),
      );
      final saved = memory.raw;
      final store = AutoDemoStore(memory, files, assets);
      files.fail = true;
      await store.load();
      expect(store.loaded, isFalse);
      expect(store.loadError, isNotNull);
      expect(memory.raw, saved);
      files.fail = false;
      await store.load();
      expect(store.loaded, isTrue);
      expect(store.loadError, isNull);
      expect(store.classes.length, 4);
      expect(store.assessments.first.canAnalyse, isTrue);
      expect(store.hasDemoData, isTrue);
      final once = memory.raw;
      await AutoDemoStore(memory, files, {}).load();
      expect(memory.raw, once);
    },
  );

  test(
    'file failure leaves records intact; persistence failure is retryable',
    () async {
      final memory = MemoryTeachingStorage(),
          store = TeachingStore(read: () async => null, write: (_) async {}),
          files = DemoFiles();
      await store.load();
      files.fail = true;
      await expectLater(
        seed(store, files),
        throwsA(isA<FileSystemException>()),
      );
      expect(store.classes, isEmpty);
      expect(store.demoDataVersion, 0);
      files.fail = false;
      final failing = memory.create();
      await failing.load();
      memory.fail = true;
      expect(await seed(failing, files), isFalse);
      expect(failing.classes.length, 3);
      expect(failing.saveError, isNotNull);
      memory.fail = false;
      expect(await failing.save(), isTrue);
      final reloaded = memory.create();
      await reloaded.load();
      expect(reloaded.assessments.length, 9);
      expect(reloaded.demoDataVersion, teachingDemoVersion);
      expect(reloaded.saveError, isNull);
    },
  );

  for (final (language, width) in [
    ('en', 390.0),
    ('ms', 320.0),
    ('en', 1280.0),
  ]) {
    testWidgets('full demo works across five tabs at $width in $language', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryTeachingStorage().create(),
          files = DemoFiles(),
          key = GlobalKey();
      await store.load();
      await seed(store, files);
      store.settings = SchoolSettings(language: language);
      Future<void> tap(Finder f) async {
        if (find.byType(AnalysisOverviewPage).evaluate().isNotEmpty) {
          await revealPilot(tester, f);
        }
        if (f.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            f,
            300,
            scrollable: find
                .descendant(
                  of: find.byType(AnalysisOverviewPage),
                  matching: find.byType(Scrollable),
                )
                .first,
            maxScrolls: 30,
          );
        }
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> capture(String page) async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/demo-preview').createSync(recursive: true);
          File(
            'build/demo-preview/$page-$language-${width.toInt()}.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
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
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text(language == 'ms' ? 'Contoh demo' : 'Demo examples'),
        findsNothing,
      );
      await capture('assessments');
      final assessment = find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'home-assessment-',
                ),
          )
          .first;
      await tap(assessment);
      expect(
        find.text(language == 'ms' ? 'Apa seterusnya' : 'What to do next'),
        findsOneWidget,
      );
      await capture('tasks');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text(language == 'ms' ? 'Analisis' : 'Analysis').last);
      await openPilotDetails(tester, 'analysis-score-details');
      expect(find.byType(BarChart), findsOneWidget);
      await capture('analysis');
      await tap(find.byKey(const Key('analysis-scope-classRoom')));
      expect(find.text('19/20'), findsOneWidget);
      final view = ScopedAnalysis(
        store.assessments,
        classId: store.classes.first.id,
      );
      expect(OverviewEvidenceMap(view, store).followUp, isNotEmpty);
      await capture('class-analysis');
      await tap(find.byKey(const Key('analysis-scope-studyGroup')));
      expect(find.text('4/4'), findsOneWidget);
      await capture('group-analysis');
      await openPilotDetails(tester, 'analysis-heatmap-details');
      await tap(find.byKey(const Key('overview-followup-view')));
      await tester.ensureVisible(
        find.byKey(const Key('overview-heatmap-topic')),
      );
      await tester.pumpAndSettle();
      await capture('group-heatmap');
      await tap(find.byKey(const Key('nav-group-class')));
      expect(find.text(store.classes.first.name), findsWidgets);
      await capture('classes');
      await tap(
        find.text(language == 'ms' ? 'Kumpulan belajar' : 'Study groups').first,
      );
      expect(find.text(store.groups.first.name), findsWidgets);
      await capture('study-groups');
      await tap(find.text(language == 'ms' ? 'Teroka' : 'Discover').last);
      await capture('discover');
      await tap(find.byKey(const Key('discover-bookmarks')));
      expect(find.text(store.bookmarks.first.pack.title), findsWidgets);
      await capture('bookmarks');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text(language == 'ms' ? 'Profil' : 'Profile').last);
      expect(find.text('Cikgu Nur Aina'), findsOneWidget);
      await capture('profile');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
  }
}
