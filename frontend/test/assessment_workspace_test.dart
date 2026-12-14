import 'pilot_test_helpers.dart' show selectFractionScope;
import 'unified_marking_test.dart' show guide, aiDraft;
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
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
  Future<void> phone(WidgetTester tester, [double width = 390]) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> visible(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      final list = find.byType(AnalysisOverviewPage).evaluate().isNotEmpty
          ? find.byType(AnalysisOverviewPage)
          : find.byType(ListView).last;
      final scroll = find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first;
      await tester.drag(scroll, const Offset(0, 10000));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        finder,
        300,
        scrollable: find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first,
        maxScrolls: 30,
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
      final dir = Directory('build/assessment-preview')
        ..createSync(recursive: true);
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${dir.path}/$name.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });
  }

  Widget app(TeachingStore s, GlobalKey key) => RepaintBoundary(
    key: key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TeachVisionTheme.light,
      home: TeachingWorkspace(store: s),
    ),
  );

  testWidgets(
    'results to required review, cross-band group, teaching and partial follow-up',
    (tester) async {
      await phone(tester);
      final store = await teachingFixture(MemoryTeachingStorage()),
          key = GlobalKey();
      store.marking.runnerOverride = (store, a, r, f) async => r == null
          ? guide
          : {
              ...aiDraft(),
              'needs': [
                {
                  'skillId': curriculumSkills
                      .firstWhere((s) => s.code == '2.1.1')
                      .id,
                  'note': 'Needs to model eighths in three quarters.',
                  'evidence':
                      'Fictional teacher observation and mocked pupil work.',
                },
              ],
            };
      await tester.pumpWidget(app(store, key));
      await screenshot(tester, key, 'home-en');
      await tap(tester, find.byKey(const Key('home-create-assessment')));
      await tester.enterText(
        find.byKey(const Key('exam-name')),
        'Fraction checkpoint',
      );
      await screenshot(tester, key, 'setup-details-en');
      await tap(tester, find.byKey(const Key('assessment-due')));
      await tap(tester, find.text('OK'));
      await tap(tester, find.text('OK'));
      await selectFractionScope(tester);
      await tap(tester, find.byKey(const Key('assessment-setup-next')));
      await screenshot(tester, key, 'setup-question-en');
      await tester.enterText(
        find.byKey(const Key('setup-paper-text')),
        'Q1. 3/4 divided by 1/8',
      );
      await visible(tester, find.byKey(const Key('setup-scheme-text')));
      await screenshot(tester, key, 'setup-scheme-en');
      await tester.enterText(
        find.byKey(const Key('setup-scheme-text')),
        'Q1. 6 pieces, use equal eighths. Maximum 50 marks.',
      );
      await tap(tester, find.byKey(const Key('assessment-setup-next')));
      await screenshot(tester, key, 'setup-check-en');
      await tap(tester, find.byKey(const Key('assessment-setup-next')));
      await tap(tester, find.byKey(const Key('dialog-confirm')));
      final id = store.assessments.single.id;
      await tap(tester, find.byKey(const Key('bulk-marks')));
      await tap(tester, find.byKey(const Key('results-manual')));
      for (final (p, mark) in [('a', '19'), ('b', '30'), ('c', '40')]) {
        final finder = find.byKey(ValueKey('mark-$p'));
        await visible(tester, finder);
        await tester.enterText(finder, mark);
      }
      await tap(tester, find.byKey(const Key('save-marks')));
      expect(store.assessment(id).requiredReviews.length, 1);
      await screenshot(tester, key, 'results-en');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await screenshot(tester, key, 'home-populated-en');
      await tap(tester, find.byKey(ValueKey('home-assessment-$id')));
      await tap(tester, find.text('Ben'));
      final skill = curriculumSkills.firstWhere((s) => s.code == '2.1.1');
      Future<void> completeMarking(String pupil, String note) async {
        final notes = find.byKey(const Key('marking-notes'));
        await visible(tester, notes);
        await tester.enterText(notes, note);
        final correct = find.byKey(const Key('marking-correct'));
        await visible(tester, correct);
        await tester.tap(correct);
        await tester.pumpAndSettle();
        await tester.tap(find.text('1').last);
        await tester.pumpAndSettle();
        final total = find.byKey(const Key('marking-total'));
        await visible(tester, total);
        await tester.enterText(total, '2');
        await tap(tester, find.byKey(const Key('marking-save')));
        await tap(
          tester,
          find.widgetWithText(
            CheckboxListTile,
            'Needs to model eighths in three quarters.',
          ),
        );
        await tap(tester, find.byKey(Key('combined-reviewed-$pupil')));
        await tap(tester, find.byKey(Key('combined-confirm-$pupil')));
      }

      await completeMarking('b', 'Needs to model eighths in three quarters.');
      expect(
        suggestedStudyGroups(store.assessment(id))[skill.id]!.map((p) => p.id),
        ['b'],
      );
      final r = store.assessment(id).result('a');
      await store.putResult(
        id,
        r.copyWith(
          files: const [
            EvidenceFile(
              id: 'test_scan',
              name: 'synthetic-work.jpg',
              mime: 'image/jpeg',
              size: 100,
            ),
          ],
          stage: ScanStage.uploaded,
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const Key('marking-results')));
      await tap(tester, find.byKey(const Key('results-view-analysis')));
      await tap(tester, find.text('Review pupil work'));
      await tap(tester, find.text('Aina'));
      await completeMarking('a', 'Fictional Q1 work needs a fraction model.');
      expect(store.assessment(id).reviewedRequired, 1);
      expect(store.assessment(id).result('a').marks, '19');
      expect(store.tpJudgements.length, 2);
      await tap(tester, find.byKey(const Key('marking-results')));
      await tap(tester, find.byKey(const Key('results-view-analysis')));
      await screenshot(tester, key, 'analysis-en');
      await tap(tester, find.text('Review group and materials'));
      await tap(tester, find.text('Save group'));
      expect(store.groups.last.pupilIds.toSet(), {'a', 'b'});
      await tap(tester, find.text('Open suitable teaching pack'));
      expect(store.packs.single.skillIds, contains(skill.id));
      await tap(tester, find.byKey(const Key('use-pack-group')));
      await tap(tester, find.byKey(const Key('dialog-confirm')));
      await tap(tester, find.byKey(const Key('mark-taught')));
      await tap(tester, find.byKey(const Key('record-followup')));
      await tap(tester, find.byKey(const ValueKey('result-b')));
      await tap(tester, find.text('Improving').last);
      await tap(tester, find.byKey(const Key('save-followup')));
      expect(store.interventions.single.checkedCount, 1);
      expect(
        store.interventions.single.outcomeFor('a'),
        PupilOutcome.notChecked,
      );
      await screenshot(tester, key, 'record-en');
    },
  );
  testWidgets('Malay settings and primary screens fit a narrow phone', (
    tester,
  ) async {
    await phone(tester, 320);
    final store = await teachingFixture(MemoryTeachingStorage()),
        key = GlobalKey();
    await tester.pumpWidget(app(store, key));
    await tap(tester, find.text('Profile').last);
    await tap(tester, find.text('School and language settings'));
    await tap(tester, find.byKey(const Key('settings-language')));
    await tap(tester, find.text('Bahasa Melayu').last);
    await tap(tester, find.byKey(const Key('save-settings')));
    expect(store.settings.language, 'ms');
    await tap(tester, find.text('Pentaksiran').last);
    await screenshot(tester, key, 'home-ms-narrow');
    await tap(tester, find.text('Teroka').last);
    await tap(tester, find.byKey(const Key('discover-topic-2')));
    await tap(tester, find.byKey(const Key('material-2.1.1')));
    expect(store.packs.single.language, 'Bahasa Melayu');
    await screenshot(tester, key, 'pack-ms-narrow');
  });
}
