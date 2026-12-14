import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/teaching/pack_cycle.dart';
import 'package:teachvision/features/teaching/pack_library.dart';
import 'package:teachvision/features/teaching/pack_language.dart';
import 'package:teachvision/features/teaching/pack_lesson_reader.dart';
import 'package:teachvision/features/teaching/pack_module_page.dart';
import 'package:teachvision/features/teaching/pack_module_pdf.dart';
import 'package:teachvision/features/teaching/pack_visual.dart';
import 'package:teachvision/features/teaching/pack_activity.dart';
import 'package:teachvision/features/assessment/assessment_home.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart' show MemoryTeachingStorage;

Map<String, dynamic> editions() => Map<String, dynamic>.from(
  jsonDecode(
        File('assets/teaching_packs/year6/editions.json').readAsStringSync(),
      )
      as Map,
);
TeachingPack source(String language, {String code = '1.1.1'}) =>
    authoredYearSixPack(
      (editions()[language]['packs'] as List)
          .cast<Map<String, dynamic>>()
          .firstWhere((p) => p['code'] == code),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Roboto',
    )..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await loadYearSixPackLibrary();
  });
  test(
    'all 38 language pairs retain marks, skills and question numbers; PDFs use the chosen edition',
    () async {
      final en = await loadYearSixPackLibrary();
      final ms = await loadYearSixPackLibrary(language: 'ms');
      expect((en['packs'] as List).length, 38);
      expect((ms['packs'] as List).length, 38);
      final numbers = RegExp(r'\d+(?:\.\d+)?');
      for (final raw in en['packs'] as List) {
        final first = authoredYearSixPack(
          Map<String, dynamic>.from(raw as Map),
        );
        final second = authoredYearSixPack(
          (ms['packs'] as List).cast<Map<String, dynamic>>().firstWhere(
            (p) => p['code'] == raw['code'],
          ),
        );
        expect(first.skillIds, second.skillIds);
        expect(second.language, 'Bahasa Melayu');
        expect(first.module['reader'], isNotNull);
        expect(second.module['reader'], isNotNull);
        for (final key in [
          'diagnostic',
          'practice',
          'assessment',
          'reassessment',
        ]) {
          final a = componentQuestions(first, key),
              b = componentQuestions(second, key);
          expect(a.length, b.length);
          for (var i = 0; i < a.length; i++) {
            expect(a[i]['marks'], b[i]['marks']);
            for (final field in ['prompt', 'answer']) {
              expect(
                numbers
                    .allMatches(a[i][field] as String)
                    .map((m) => m[0])
                    .toList(),
                numbers
                    .allMatches(b[i][field] as String)
                    .map((m) => m[0])
                    .toList(),
                reason: '${raw['code']} $key $field',
              );
            }
          }
        }
      }
      for (final (code, name) in [
        ('1.1.1', 'place-value'),
        ('2.1.1', 'fractions'),
        ('6.1.1', 'polygon'),
        ('6.2.1', 'circle'),
        ('7.1.1', 'coordinates'),
        ('8.3.1', 'pie'),
      ]) {
        final pack = source('ms', code: code);
        final bytes = await buildPackComponentPdf(
          pack,
          packComponent(pack, 'notes'),
        );
        expect(String.fromCharCodes(bytes.take(4)), '%PDF');
        File('../tmp/pack-bm-$name.pdf').writeAsBytesSync(bytes);
      }
    },
  );

  Future<void> selectLessonStage(WidgetTester tester, int stage) async {
    final menu = find.byKey(const Key('lesson-stage-menu'));
    if (menu.evaluate().isNotEmpty) {
      await tester.ensureVisible(menu);
      await tester.pumpAndSettle();
      await tester.tap(menu);
      await tester.pumpAndSettle();
    }
    final target = find.byKey(ValueKey('lesson-stage-$stage'));
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        target,
        150,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  test(
    'translation receives teaching content only and leaves stored evidence unchanged',
    () async {
      final store = MemoryTeachingStorage().create();
      await store.load();
      final pack = source('en').copyWith(
        module: {
          ...source('en').module,
          'origin': 'ai-generated',
          'editionVersion': 1,
          'editedAt': '2026-12-14',
          'teacherRequest': 'PRIVATE REQUEST',
        },
      );
      await store.putPack(pack);
      final before = jsonEncode(store.packs.single.toJson());
      final translated = await packInLanguage(
        store,
        pack,
        'ms',
        translator: (request) async {
          expect(jsonEncode(request), isNot(contains('PRIVATE REQUEST')));
          return {
            'strings': (request['strings'] as List)
                .map((v) => 'BM $v')
                .toList(),
          };
        },
      );
      expect(translated.language, 'Bahasa Melayu');
      expect(translated.title, startsWith('BM '));
      expect(jsonEncode(store.packs.single.toJson()), before);
      await expectLater(
        packInLanguage(
          store,
          pack,
          'ms',
          translator: (_) async => {
            'strings': ['Incomplete'],
          },
        ),
        throwsStateError,
      );
    },
  );

  for (final (width, scale, language) in [
    (320.0, 2.0, 'en'),
    (390.0, 1.0, 'ms'),
    (1440.0, 1.0, 'en'),
  ]) {
    testWidgets(
      'obvious class action and illustrated pupil flow at $width / $scale / $language',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = MemoryTeachingStorage().create();
        await store.load();
        await store.putSettings(SchoolSettings(language: language));
        await store.putClass(
          const TeachingClass(
            id: 'class',
            name: '6 Amanah',
            pupils: [ClassPupil(id: 'a', name: 'Aina')],
          ),
        );
        final pack = source(language);
        await tester.pumpWidget(
          MaterialApp(
            theme: TeachVisionTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: PackModulePage(store: store, initialPack: pack),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Review and mark ready'), findsNothing);
        expect(find.text('BM explanation:'), findsNothing);
        final use = find.byKey(const Key('pack-use-with-class'));
        await tester.ensureVisible(use);
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(use).onPressed, isNotNull);
        if (const bool.fromEnvironment('PACK_SCREENSHOTS')) {
          await expectLater(
            find.byType(Scaffold).first,
            matchesGoldenFile('../../tmp/pack-preview-$language-$width.png'),
          );
        }
        await tester.tap(use);
        await tester.pumpAndSettle();
        await tester.tap(find.text('6 Amanah'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            language == 'ms' ? 'Gunakan pek ini' : 'Use this pack',
          ),
        );
        await tester.pumpAndSettle();
        expect(store.interventions.length, 1);
        expect(store.assessments.length, 1);
        expect(store.interventions.single.pack.ready, isTrue);
        final start = find.byKey(const Key('pack-start-lesson'));
        await tester.ensureVisible(start);
        await tester.pumpAndSettle();
        await tester.tap(start);
        await tester.pumpAndSettle();
        expect(find.byType(PupilLessonPage), findsOneWidget);
        expect(
          find.text(language == 'ms' ? 'Panduan guru' : 'Teacher guide'),
          findsNothing,
        );
        expect(
          find.text(language == 'ms' ? 'Skema jawapan' : 'Answer scheme'),
          findsNothing,
        );
        if (const bool.fromEnvironment('PACK_SCREENSHOTS')) {
          await expectLater(
            find.byType(Scaffold).first,
            matchesGoldenFile('../../tmp/pupil-lesson-$language-$width.png'),
          );
        }
        await selectLessonStage(tester, 6);
        final finish = find.widgetWithText(
          FilledButton,
          language == 'ms' ? 'Selesai pelajaran' : 'Finish lesson',
        );
        await tester.ensureVisible(finish);
        await tester.pumpAndSettle();
        await tester.tap(finish);
        await tester.pumpAndSettle();
        expect(find.byType(PupilLessonPage), findsNothing);
        final chapter = find.byType(PackLessonReader);
        await tester.scrollUntilVisible(
          chapter,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(PackLessonReader), findsOneWidget);
        await tester.ensureVisible(chapter);
        await tester.pumpAndSettle();
        if (const bool.fromEnvironment('PACK_SCREENSHOTS')) {
          await expectLater(
            find.byType(Scaffold).first,
            matchesGoldenFile('../../tmp/pack-$language-$width.png'),
          );
        }
        await selectLessonStage(tester, 1);
        expect(find.byType(PackVisual), findsWidgets);
        for (var i = 0; i < 7; i++) {
          await selectLessonStage(tester, i);
          expect(tester.takeException(), isNull);
        }
        expect(
          find.text(
            language == 'ms' ? 'Rekod jawapan murid' : 'Record pupil answers',
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets(
    'switching settings changes an already opened pack without changing its saved record',
    (tester) async {
      final store = MemoryTeachingStorage().create();
      await store.load();
      final pack = source('en');
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: PackModulePage(store: store, initialPack: pack),
        ),
      );
      await tester.pumpAndSettle();
      final before = jsonEncode(store.packs.single.toJson());
      await store.putSettings(const SchoolSettings(language: 'ms'));
      await tester.pumpAndSettle();
      expect(find.text(source('ms').title), findsOneWidget);
      expect(find.text(pack.title), findsNothing);
      expect(find.text('Gunakan bersama kelas'), findsOneWidget);
      expect(jsonEncode(store.packs.single.toJson()), before);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'printed stages separate teaching tasks from the graded assessment and fresh reassessment',
    (tester) async {
      final pack = source('en');
      final printed = <Map<String, dynamic>>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PackLessonReader(
                pack: pack,
                language: 'en',
                assigned: true,
                onPrint: printed.add,
                onCheck: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final stage in [3, 4, 5, 6]) {
        await selectLessonStage(tester, stage);
        final button = find.widgetWithText(
          OutlinedButton,
          'Print this stage / PDF',
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        final page = printed.last;
        expect(page['title'], contains('approx.'));
        final questions = (page['questions'] as List).cast<Map>();
        if (stage == 5) {
          expect(questions.length, 2);
          expect(
            questions.fold<num>(0, (sum, q) => sum + (q['marks'] as num)),
            4,
          );
        } else {
          expect(questions.every((q) => !q.containsKey('marks')), isTrue);
        }
        if (stage == 3) expect(page['body'], contains('Pupil A'));
        if (stage == 4) {
          expect(questions.length, 6);
          expect(questions.last['prompt'], startsWith('Optional extra:'));
        }
        if (stage == 6) {
          expect(questions.length, 1);
          expect((page['body'] as String).trim(), isNotEmpty);
          expect(
            questions.single['prompt'],
            isNot(
              packComponent(pack, 'reassessment')['questions'][0]['prompt'],
            ),
          );
        }
      }
    },
  );

  testWidgets('applied packs are reachable from the top of Assessments', (
    tester,
  ) async {
    final store = MemoryTeachingStorage().create();
    await store.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: TeachVisionTheme.light,
        home: Scaffold(body: AssessmentTodayPage(store: store)),
      ),
    );
    await tester.pumpAndSettle();
    final shortcut = find.byKey(const Key('home-applied-packs'));
    expect(shortcut, findsOneWidget);
    expect(tester.getTopLeft(shortcut).dy, lessThan(300));
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(find.byType(TeachingPackActivityPage), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Applied (0)'))
          .selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });
}
