import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/teaching/pack_library.dart';
import 'package:teachvision/features/teaching/pack_cycle.dart';
import 'package:teachvision/features/teaching/pack_module_page.dart';
import 'package:teachvision/features/teaching/pack_module_pdf.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'teaching_workflow_test.dart' show MemoryTeachingStorage;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'all authored packs load as valid assignable cycles with exact saved questions',
    () async {
      final data = await loadYearSixPackLibrary();
      final sources = (data['packs'] as List).cast<Map<String, dynamic>>();
      expect(sources.length, 38);
      final memory = MemoryTeachingStorage();
      final store = memory.create();
      await store.load();
      await store.putClass(
        const TeachingClass(
          id: 'c',
          name: '6 Amanah',
          pupils: [ClassPupil(id: 'p', name: 'Pupil')],
        ),
      );
      for (final source in sources) {
        final pack = authoredYearSixPack(source);
        expect(pack.valid, isTrue);
        expect(pack.ready, isFalse);
        expect(pack.language, 'English');
        expect(packComponents(pack).length, 8);
        expect(pack.skillIds.length, 1);
        await store.putPack(pack.copyWith(ready: true));
        final assignment = TeachingIntervention(
          id: 'assign-${source['code']}',
          classId: 'c',
          groupId: '',
          groupName: '6 Amanah',
          className: '6 Amanah',
          observation: '',
          pupils: store.classes.single.pupils,
          pack: pack.copyWith(ready: true),
          createdAt: DateTime.now(),
          cycle: const {'version': 1},
        );
        final exam = packAssessment(assignment, 'assessment', store.settings);
        expect(exam.maximum, '4');
        expect(exam.pupils.length, 1);
        expect(exam.hasPaper, isTrue);
        expect(exam.hasScheme, isTrue);
        expect(exam.paperText, isNot(contains('Suggested lesson scoring')));
        expect(
          await store.savePackCycle(
            assignment.copyWith(assessmentId: exam.id),
            assessment: exam,
          ),
          isTrue,
        );
      }
      final reload = memory.create();
      await reload.load();
      expect(reload.loadError, isNull);
      expect(reload.packs.length, 38);
      expect(reload.interventions.length, 38);
      expect(reload.assessments.length, 38);
      final fraction = authoredYearSixPack(
        sources.firstWhere((s) => s['code'] == '2.1.1'),
      );
      final bytes = await buildPackComponentPdf(
        fraction,
        packComponent(fraction, 'notes'),
      );
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      File('../tmp/imported-fraction-notes.pdf').writeAsBytesSync(bytes);
    },
  );
  for (final width in [320.0, 1440.0]) {
    testWidgets('library search opens a saved pack and reuses it at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryTeachingStorage().create();
      await store.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: TeachVisionTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(width == 320 ? 2 : 1)),
            child: child!,
          ),
          home: YearSixPackLibraryPage(
            store: store,
            library: Future.value(
              Map<String, dynamic>.from(
                jsonDecode(
                      File(
                        'assets/teaching_packs/year6/editions.json',
                      ).readAsStringSync(),
                    )['en']
                    as Map,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('library-pack-search')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('library-pack-search')));
      await tester.enterText(
        find.byKey(const Key('library-pack-search')),
        '2.1.1',
      );
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('library-pack-2.1.1'));
      if (row.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          row,
          200,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(PackModulePage), findsOneWidget);
      expect(store.packs.single.module['libraryCode'], '2.1.1');
      expect(store.packs.single.module['openedAt'], isNotNull);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      if (row.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          row,
          200,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(store.packs.length, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
