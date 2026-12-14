import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/assessment/assessment_home.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Use real glyphs for local visual inspection when running on this workspace.
    for (final entry in {
      'Roboto': ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf'],
      'MaterialIcons': [
        'C:/src/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ],
    }.entries) {
      if (entry.value.every((path) => File(path).existsSync())) {
        final loader = FontLoader(entry.key);
        for (final path in entry.value) {
          loader.addFont(
            Future.value(ByteData.sublistView(await File(path).readAsBytes())),
          );
        }
        await loader.load();
      }
    }
  });

  Future<void> size(WidgetTester tester, [double width = 390]) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      final list = find.byType(ListView).last;
      await tester.scrollUntilVisible(
        finder,
        300,
        scrollable: find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> screenshot(
    WidgetTester tester,
    GlobalKey key,
    String name,
  ) async {
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final output = Directory('build/teaching-preview');
      await output.create(recursive: true);
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '${output.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Widget app(TeachingStore store, GlobalKey key) => RepaintBoundary(
    key: key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TeachVisionTheme.light,
      home: TeachingWorkspace(store: store),
    ),
  );

  testWidgets(
    'teacher prepares, reviews, assigns, teaches and records a partial follow-up',
    (tester) async {
      await size(tester);
      final store = await teachingFixture(MemoryTeachingStorage());
      final key = GlobalKey();
      await tester.pumpWidget(app(store, key));
      await screenshot(tester, key, 'today');
      await tap(tester, find.text('Discover').last);
      await screenshot(tester, key, 'teach');
      await tap(tester, find.byKey(const Key('discover-topic-2')));
      await tap(tester, find.byKey(const Key('material-2.1.1')));
      expect(store.packs.length, 1);
      final id = store.packs.single.id;
      await screenshot(tester, key, 'pack');
      await tap(tester, find.text('Edit pack'));
      final title = find.byKey(ValueKey('$id-title'));
      await tester.ensureVisible(title);
      await tester.enterText(title, 'My fraction teaching pack');
      await tester.pumpAndSettle();
      expect(store.packs.single.title, 'My fraction teaching pack');
      expect(store.packs.single.ready, isFalse);
      await tap(tester, find.byTooltip('Preview pack'));
      expect(find.byKey(const Key('pack-reviewed')), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('download-worksheet')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('download-worksheet')))
            .onPressed,
        isNotNull,
      );
      await tap(tester, find.byKey(const Key('use-pack-group')));
      await tap(tester, find.text('Fraction support'));
      await tap(tester, find.byKey(const Key('dialog-confirm')));
      expect(store.interventions.length, 1);
      await tap(tester, find.byKey(const Key('mark-taught')));
      expect(store.interventions.single.deliveredAt, isNotNull);
      await tap(tester, find.byKey(const Key('record-followup')));
      await tap(tester, find.byKey(const ValueKey('result-a')));
      await tap(tester, find.text('Improving').last);
      await tap(tester, find.byKey(const Key('save-followup')));
      expect(store.interventions.single.checkedCount, 1);
      expect(
        store.interventions.single.outcomeFor('b'),
        PupilOutcome.notChecked,
      );
      expect(store.interventions.single.checks.length, 1);
      final list = find.byType(ListView).last;
      await tester.drag(list, const Offset(0, 2500));
      await tester.pumpAndSettle();
      await screenshot(tester, key, 'teaching-record');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Profile').last);
      await tap(tester, find.text('Teaching records and follow-ups'));
      await screenshot(tester, key, 'progress');
      expect(find.text('Fraction support'), findsOneWidget);
    },
  );

  testWidgets(
    'a teacher can create a roster and choose pupils together without scanning',
    (tester) async {
      await size(tester);
      final store = MemoryTeachingStorage().create();
      await store.load();
      final key = GlobalKey();
      await tester.pumpWidget(app(store, key));
      await tap(tester, find.byKey(const Key('nav-group-class')));
      await tap(tester, find.text('Add a class'));
      final className = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Class name',
      );
      await tester.enterText(className, '6 Bestari');
      await tester.enterText(
        find.byKey(const Key('roster-names')),
        'Name\nAina\nBen\nChong',
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Create class'));
      expect(store.classes.single.pupils.length, 3);
      await tap(tester, find.text('6 Bestari'));
      await tap(tester, find.text('Create a teaching group'));
      final groupName = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Group name',
      );
      await tester.enterText(groupName, 'Fraction support');
      await tap(tester, find.text('Add unlike fractions'));
      await tap(tester, find.byType(CheckboxListTile).at(0));
      await tap(tester, find.byType(CheckboxListTile).at(1));
      await tap(tester, find.text('Save group'));
      expect(store.groups.single.pupilIds.length, 2);
      expect(store.groups.single.observation, contains('denominators'));
      await screenshot(tester, key, 'class-groups');
    },
  );

  testWidgets(
    'Snap has visible creation, clickable sections and quiet empty lists on a narrow phone',
    (tester) async {
      await size(tester, 320);
      final store = MemoryTeachingStorage().create();
      await store.load();
      final key = GlobalKey();
      await tester.pumpWidget(app(store, key));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final home = find.byType(AssessmentTodayPage);
      if (find.byKey(const Key('tutorial-offer-skip')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('tutorial-offer-skip')));
        await tester.pumpAndSettle();
      }
      for (final title in [
        'My assessments',
        'What to do next',
        'Assessment drafts',
      ]) {
        final heading = find.descendant(of: home, matching: find.text(title));
        if (heading.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            heading,
            220,
            scrollable: find
                .descendant(of: home, matching: find.byType(Scrollable))
                .first,
          );
        }
        await tester.ensureVisible(heading);
        await tester.pumpAndSettle();
        expect(heading, findsOneWidget);
        final section = find
            .ancestor(of: heading, matching: find.byType(Column))
            .first;
        expect(
          find.descendant(of: section, matching: find.text('—')),
          title == 'What to do next' ? findsNothing : findsOneWidget,
        );
      }
      await tester.drag(
        find.descendant(of: home, matching: find.byType(Scrollable)).first,
        const Offset(0, 10000),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: home, matching: find.byType(ListTile)),
        findsNothing,
      );
      expect(
        find.descendant(of: home, matching: find.byType(FilledButton)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: home,
          matching: find.byKey(const Key('home-applied-packs')),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Start with the class you already marked.'),
        findsNothing,
      );
      expect(find.byKey(const Key('home-create-assessment')), findsOneWidget);
      await screenshot(tester, key, 'home-empty-narrow');
      await tap(tester, find.byKey(const ValueKey('home-section-attention')));
      expect(find.text('What to do next'), findsOneWidget);
      expect(find.text('—'), findsWidgets);
      expect(find.byType(AssessmentTodayPage), findsOneWidget);
      await tap(tester, find.text('Discover').last);
      await screenshot(tester, key, 'teach-narrow');
    },
  );
}
