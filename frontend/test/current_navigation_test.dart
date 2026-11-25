import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/recorded_question_grid.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/class_pages.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, path) in [
      ('Roboto', 'C:/Windows/Fonts/arial.ttf'),
      (
        'MaterialIcons',
        'C:/src/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      if (File(path).existsSync()) {
        final loader = FontLoader(family)
          ..addFont(
            Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
          );
        await loader.load();
      }
    }
  });
  Future<void> visible(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        300,
        maxScrolls: 30,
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
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await visible(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('build/assessment-preview')
        ..createSync(recursive: true);
      File(
        '${dir.path}/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  test(
    'original question grid never treats missing or conflicting evidence as correct',
    () {
      final grid = recordedQuestionGrid([
        {'studentId': 'a', 'questionNumber': 1, 'isCorrect': true},
        {'studentId': 'a', 'questionNumber': 2, 'isCorrect': false},
        {'studentId': 'b', 'questionNumber': 1},
        {'studentId': 'a', 'questionNumber': 3, 'isCorrect': true},
        {'studentId': 'a', 'questionNumber': 3, 'isCorrect': false},
        {'studentId': 'a', 'questionNumber': 3, 'isCorrect': true},
        {
          'studentId': 'a',
          'questionNumber': double.infinity,
          'isCorrect': true,
        },
        {'studentId': 'a', 'questionNumber': 1.5, 'isCorrect': true},
      ]);
      expect(grid['a']![1], isTrue);
      expect(grid['a']![2], isFalse);
      expect(grid['a']![3], isNull);
      expect(grid['a']![4], isNull);
      expect(grid['b'], isNull);
      expect(grid['a']!.length, 3);
    },
  );

  testWidgets(
    'current navigation has no legacy menus and opens account and tutorial in Profile',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = await teachingFixture(MemoryTeachingStorage()),
          key = GlobalKey();
      var account = false;
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: TeachVisionTheme.light,
            home: TeachingWorkspace(
              store: store,
              onAccount: () => account = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.text('Saved scan assessments'), findsNothing);
      await capture(tester, key, 'current-home-phone');
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      await capture(tester, key, 'current-home-desktop');
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tap(tester, find.text('Profile').last);
      await tap(tester, find.byKey(const Key('profile-account')));
      expect(account, isTrue);
      await tap(tester, find.byKey(const Key('profile-tutorial')));
      expect(find.text('Your teaching workflow'), findsOneWidget);
      await capture(tester, key, 'current-tutorial');
      await tap(tester, find.byKey(const Key('tutorial-open-task')));
      expect(find.byType(ClassRosterForm), findsOneWidget);
    },
  );

  testWidgets(
    'bookmark a specific question, assign it to a group and reopen it from Discover',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = await teachingFixture(MemoryTeachingStorage()),
          key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: TeachVisionTheme.light,
            home: TeachingWorkspace(store: store),
          ),
        ),
      );
      await tap(tester, find.text('Discover').last);
      await capture(tester, key, 'current-discover');
      await tap(tester, find.byKey(const Key('discover-topic-2')));
      expect(find.byKey(const Key('material-2.1.1')), findsOneWidget);
      await capture(tester, key, 'current-discover-expanded');
      await tap(tester, find.byKey(const Key('material-2.1.1')));
      await tap(tester, find.byKey(const Key('bookmark-material')));
      expect(store.bookmarks.length, 1);
      await tap(tester, find.byKey(const Key('questions-tab')));
      await tap(tester, find.byKey(const Key('bookmark-question-2')));
      final expected = store.bookmarks.first.pack.questions[2].prompt;
      await tap(tester, find.byKey(const Key('assign-question-2')));
      await tap(tester, find.text('Fraction support'));
      await tap(tester, find.byKey(const Key('confirm-assignment')));
      expect(store.interventions, isEmpty);
      await tap(tester, find.byKey(const Key('dialog-confirm')));
      expect(store.interventions.single.pack.questions.single.prompt, expected);
      expect(store.interventions.single.groupId, 'group');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('discover-bookmarks')));
      expect(find.text(expected), findsOneWidget);
      await capture(tester, key, 'current-bookmarks');
      await tap(tester, find.text(expected));
      await capture(tester, key, 'current-bookmarked-question');
      expect(find.byKey(const Key('assign-question-2')), findsOneWidget);
      expect(find.byKey(const Key('assign-question-0')), findsNothing);
    },
  );

  testWidgets(
    'worksheet builder creates a bank-based editable draft without legacy tools',
    (tester) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = await teachingFixture(MemoryTeachingStorage()),
          key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: TeachVisionTheme.light,
            home: TeachingWorkspace(store: store),
          ),
        ),
      );
      await tap(tester, find.text('Discover').last);
      await tap(tester, find.byKey(const Key('generate-worksheet')));
      await tap(tester, find.text('Fractions, Decimals And Percentages'));
      await tap(tester, find.byKey(const Key('worksheet-skill-2.1.1')));
      await tap(tester, find.byKey(const Key('build-worksheet')));
      expect(store.packs.single.questions.length, 3);
      expect(store.packs.single.sourceNote, contains('question bank'));
      expect(store.packs.single.ready, isFalse);
      await capture(tester, key, 'current-worksheet-draft');
    },
  );
}
