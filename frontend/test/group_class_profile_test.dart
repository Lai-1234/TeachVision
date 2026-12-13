import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/pack_detail_page.dart';
import 'package:teachvision/features/assessment/year6_materials.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (name, path) in [
      ('Roboto', 'C:/Windows/Fonts/arial.ttf'),
      (
        'MaterialIcons',
        'C:/src/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      if (File(path).existsSync()) {
        await (FontLoader(name)..addFont(
              Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
            ))
            .load();
      }
    }
  });
  test(
    'class and group recipients, question snapshots and profile survive reload independently',
    () async {
      final storage = MemoryTeachingStorage();
      final saved = await teachingFixture(storage);
      final pack = createYearSixSkillPack('2.1.1', 'en').copyWith(ready: true);
      final group = saved.groups.first;
      await saved.putGroup(
        TeachingGroup(
          id: group.id,
          classId: group.classId,
          name: 'Targeted support',
          pupilIds: ['a', 'b'],
          observation: 'Use equal-sized units',
        ),
      );
      final classWork = saved.assignTo(
        pack,
        const TeachingTarget(classId: 'class'),
      );
      final groupWork = saved.assignTo(
        pack,
        const TeachingTarget(classId: 'class', groupId: 'group'),
        questionIndex: 1,
      );
      expect(classWork.isWholeClass, isTrue);
      expect(classWork.pupils.map((p) => p.id), ['a', 'b', 'c']);
      expect(groupWork.isWholeClass, isFalse);
      expect(groupWork.pupils.map((p) => p.id), ['a', 'b']);
      expect(groupWork.pack.questions.single.prompt, pack.questions[1].prompt);
      expect(groupWork.assignmentKind, 'question');
      expect(
        saved.groups.length,
        1,
      ); // Assigning a class never creates a fake group.
      await saved.putGroup(
        TeachingGroup(
          id: group.id,
          classId: group.classId,
          name: 'Changed members',
          pupilIds: ['c'],
          observation: 'New group',
        ),
      );
      expect(groupWork.pupils.map((p) => p.id), ['a', 'b']);
      expect(classWork.groupName, '6 Amanah');
      expect(
        () => saved.assignTo(
          pack,
          const TeachingTarget(classId: 'class', groupId: 'missing'),
        ),
        throwsArgumentError,
      );
      expect(
        () => saved.assignTo(
          pack,
          const TeachingTarget(classId: 'class'),
          questionIndex: 9,
        ),
        throwsArgumentError,
      );
      await saved.putTeacherProfile(
        const TeacherProfile(
          name: 'Cikgu Farah',
          email: 'farah@example.com',
          school: 'SK Bestari',
          subject: 'Mathematics',
          experience: '8 years',
        ),
      );
      final reloaded = storage.create();
      await reloaded.load();
      expect(reloaded.teacherProfile!.name, 'Cikgu Farah');
      expect(reloaded.interventions.first.assignmentKind, 'question');
      expect(reloaded.interventions.first.pupils.map((p) => p.id), ['a', 'b']);
      expect(reloaded.interventions.last.classId, 'class');
      // Older records keep their group audience when these fields are absent.
      final old = groupWork.toJson()
        ..remove('classId')
        ..remove('assignmentKind');
      final legacy = TeachingIntervention.fromJson(old);
      expect(legacy.groupId, 'group');
      expect(legacy.isWholeClass, isFalse);
    },
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        240,
        maxScrolls: 35,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final dir = Directory('build/group-class-preview')
        ..createSync(recursive: true);
      final img = await boundary.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${dir.path}/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });
  }

  testWidgets(
    'teacher assigns a pack to the class, a question to a study group, and edits profile',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = MemoryTeachingStorage();
      final store = await teachingFixture(storage);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: TeachVisionTheme.light,
            home: TeachingWorkspace(store: store),
          ),
        ),
      );
      await tap(tester, find.byKey(const Key('nav-group-class')));
      await capture(tester, key, 'classes-en');
      await tap(tester, find.text('6 Amanah'));
      await tap(tester, find.byKey(const Key('assign-pack')));
      expect(find.textContaining('Whole class'), findsWidgets);
      await tap(tester, find.byKey(const Key('confirm-assignment')));
      await tap(tester, find.byKey(const Key('dialog-confirm')));
      expect(store.interventions.single.isWholeClass, isTrue);
      expect(store.interventions.single.pupils.length, 3);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Study groups').last);
      await capture(tester, key, 'study-groups-en');
      await tap(tester, find.text('Fraction support'));
      await capture(tester, key, 'study-group-detail-en');
      await tap(tester, find.byKey(const Key('assign-question')));
      await capture(tester, key, 'assign-question-en');
      await tap(tester, find.byKey(const Key('confirm-assignment')));
      await tap(tester, find.byKey(const Key('dialog-confirm')));
      expect(store.interventions.first.groupId, 'group');
      expect(store.interventions.first.pack.questions.length, 1);
      expect(store.interventions.first.assignmentKind, 'question');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Profile').last);
      await capture(tester, key, 'profile-en');
      expect(find.textContaining('JSON'), findsNothing);
      expect(find.text('Teacher'), findsWidgets);
      await tap(tester, find.byKey(const Key('edit-teacher-profile')));
      await tester.enterText(
        find.byKey(const Key('teacher-name')),
        'Cikgu Farah',
      );
      await tester.enterText(find.byKey(const Key('teacher-school')), 'Fictional primary school');
      await tap(tester, find.byKey(const Key('save-teacher-profile')));
      expect(store.teacherProfile!.name, 'Cikgu Farah');
      expect(find.text('Cikgu Farah'), findsOneWidget);
      expect(storage.raw, contains('Cikgu Farah'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a Discover pack can assign its own question to a whole class', (
    tester,
  ) async {
    final store = await teachingFixture(MemoryTeachingStorage());
    final pack = createYearSixSkillPack('2.1.1', 'en');
    await tester.pumpWidget(
      MaterialApp(
        theme: TeachVisionTheme.light,
        home: PackDetailPage(store: store, initialPack: pack),
      ),
    );
    await tap(tester, find.byKey(const Key('assign-pack-question')));
    await tap(tester, find.text('6 Amanah'));
    expect(find.textContaining(pack.questions.first.prompt), findsOneWidget);
    await tap(tester, find.byKey(const Key('confirm-assignment')));
    await tap(tester, find.byKey(const Key('dialog-confirm')));
    expect(store.interventions.single.isWholeClass, isTrue);
    expect(store.interventions.single.assignmentKind, 'question');
    expect(
      store.interventions.single.pack.questions.single.prompt,
      pack.questions.first.prompt,
    );
  });

  testWidgets(
    'Malay group/class, Discover and profile layouts fit a 320px phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = await teachingFixture(MemoryTeachingStorage()),
          key = GlobalKey();
      await store.putSettings(const SchoolSettings(language: 'ms'));
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: TeachVisionTheme.light,
            home: TeachingWorkspace(store: store),
          ),
        ),
      );
      await tap(tester, find.byKey(const Key('nav-group-class')));
      await capture(tester, key, 'group-class-ms-320');
      await tap(tester, find.text('Kumpulan belajar').last);
      await capture(tester, key, 'groups-ms-320');
      await tap(tester, find.text('Teroka').last);
      await capture(tester, key, 'discover-ms-320');
      await tap(tester, find.text('Profil').last);
      await capture(tester, key, 'profile-ms-320');
      expect(find.textContaining('JSON'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
