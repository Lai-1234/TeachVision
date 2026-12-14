import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/teaching/pack_visual.dart';
import 'package:teachvision/features/teaching/pack_diagram.dart';
import 'package:teachvision/features/teaching/pack_lesson_plan.dart';
import 'package:teachvision/features/teaching/pack_library.dart';
import 'package:teachvision/features/teaching/pack_module_pdf.dart';
import 'package:teachvision/theme/app_theme.dart';

Map<String, dynamic> data() => Map<String, dynamic>.from(
  jsonDecode(
        File('assets/teaching_packs/year6/editions.json').readAsStringSync(),
      )
      as Map,
);
Map<String, dynamic> visual(String kind, String lang) {
  if (kind == 'steps') {
    return {
      'kind': 'steps',
      'title': lang == 'ms' ? 'Kaedah' : 'Method',
      'labels': lang == 'ms'
          ? [
              'Kenal pasti maklumat diberi',
              'Pilih operasi dan kira',
              'Semak jawapan dengan kaedah songsang',
            ]
          : [
              'Identify the given information',
              'Choose an operation and calculate',
              'Check with an inverse method',
            ],
      'caption': lang == 'ms'
          ? 'Terangkan sebab setiap langkah digunakan.'
          : 'Explain why each step is used.',
      'values': <num>[],
      'denominator': 1,
    };
  }
  return Map<String, dynamic>.from(
    (data()[lang]['packs'] as List)
            .map((p) => p['reader']['visual'])
            .firstWhere((v) => v['kind'] == kind)
        as Map,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Roboto',
    )..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  test(
    'all library lessons have substantive supplements and a 60-minute suggested pace',
    () {
      for (final lang in ['en', 'ms']) {
        for (final p in data()[lang]['packs'] as List) {
          final pack = authoredYearSixPack(Map<String, dynamic>.from(p as Map));
          expect(lessonMinutes(pack), [5, 10, 10, 12, 13, 7, 3]);
          expect(lessonExtraQuestions(pack).length, 10);
          final cycle = lessonCycle(pack);
          expect((cycle['partner']['steps'] as List).length, 3);
          expect((cycle['learnSteps'] as List).length, 3);
          expect((cycle['reflection'] as List).length, 2);
        }
      }
    },
  );
  test(
    'regular polygon has equal sides and chart annotations match the data',
    () {
      final hex = {
        'kind': 'polygon',
        'values': [6],
        'labels': ['Equal sides', 'Equal angles'],
      };
      final svg = packDiagramSvg(hex);
      final text = RegExp(r'points="([^"]+)"').firstMatch(svg)!.group(1)!;
      final points = text
          .split(' ')
          .map((v) => v.split(',').map(double.parse).toList())
          .toList();
      expect(points.length, 6);
      final lengths = [
        for (var i = 0; i < 6; i++)
          math.sqrt(
            math.pow(points[i][0] - points[(i + 1) % 6][0], 2) +
                math.pow(points[i][1] - points[(i + 1) % 6][1], 2),
          ),
      ];
      for (final length in lengths) {
        expect(length, closeTo(85, 0.00001));
      }
      final pie = diagramLabels({
        'kind': 'pie',
        'values': [16, 8, 4, 4],
      });
      expect(pie.map((l) => l.text), ['A', 'B', 'C', 'D']);
      expect(pie.first.x, closeTo(175, .001));
      expect(pie.first.y, closeTo(110, .001));
      final coords = diagramLabels({
        'kind': 'coordinate',
        'values': [1, 2, 5, 5],
      });
      expect(coords.where((l) => l.text == 'x').length, 1);
      expect(coords.where((l) => l.text == 'y').length, 1);
      expect(coords.where((l) => l.text == 'A').single.x, 47);
      expect(coords.where((l) => l.text == 'B').single.y, 101);
    },
  );
  const kinds = [
    'placeValue',
    'fractionBars',
    'numberLine',
    'bars',
    'steps',
    'circle',
    'polygon',
    'coordinate',
    'pie',
  ];
  for (final lang in ['en', 'ms']) {
    for (final kind in kinds) {
      for (final (width, scale) in [
        (320.0, 2.0),
        (390.0, 1.0),
        (1440.0, 1.0),
      ]) {
        testWidgets(
          '$kind visual in $lang at $width and $scale is legible without layout overflow',
          (tester) async {
            tester.view.physicalSize = Size(width, 1300);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final v = visual(kind, lang);
            await tester.pumpWidget(
              MaterialApp(
                theme: TeachVisionTheme.light,
                home: Scaffold(
                  body: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: SingleChildScrollView(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: PackVisual(visual: v, language: lang),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text(v['title'] as String), findsOneWidget);
            if (kind == 'placeValue') {
              final table = tester.widget<Table>(find.byType(Table));
              if (width == 1440) {
                expect(table.children.length, 2);
                final labels = List<String>.from(v['labels'] as List);
                final top = tester.getTopLeft(find.text(labels.first)).dy;
                // Text may have different line counts, but every cell shares one header row.
                final rows = table.children.last.children
                    .map((w) => tester.getTopLeft(find.byWidget(w)).dy)
                    .toList();
                expect(rows.every((y) => (y - rows.first).abs() < .01), isTrue);
                final widths = table.children.first.children
                    .map((w) => tester.getSize(find.byWidget(w)).width)
                    .toList();
                expect(
                  widths.every((w) => (w - widths.first).abs() < .01),
                  isTrue,
                );
                expect(top, isNonNegative);
              } else {
                expect(
                  find.byKey(const ValueKey('place-value-list')),
                  findsOneWidget,
                );
              }
            }
            if (kind == 'numberLine') {
              final axis = tester.getRect(
                find.byKey(const Key('number-line-axis')),
              );
              final marker = tester.getCenter(
                find.byKey(const Key('number-line-marker')),
              );
              final values = (v['values'] as List).cast<num>();
              expect(
                marker.dx,
                closeTo(
                  axis.left +
                      (values[2] - values[0]) /
                          (values[1] - values[0]) *
                          axis.width,
                  .1,
                ),
              );
            }
            if (const bool.fromEnvironment('PACK_SCREENSHOTS')) {
              await expectLater(
                find.byType(Scaffold),
                matchesGoldenFile('../../tmp/visual-$kind-$lang-$width.png'),
              );
            }
          },
        );
      }
    }
  }
  test(
    'PDF visual variants and activity answer keys export using local fonts',
    () async {
      final sources = (data()['en']['packs'] as List)
          .cast<Map<String, dynamic>>();
      for (final lang in ['en', 'ms']) {
        final pack = authoredYearSixPack(
          Map<String, dynamic>.from(data()[lang]['packs'][0] as Map),
        );
        for (final kind in kinds) {
          final component = {
            'key': 'notes',
            'title': kind,
            'body': '',
            'questions': <dynamic>[],
            'activities': <dynamic>[],
            'visuals': [visual(kind, lang)],
          };
          final bytes = await buildPackComponentPdf(pack, component);
          expect(String.fromCharCodes(bytes.take(4)), '%PDF');
          File('../tmp/visual-$kind-$lang.pdf').writeAsBytesSync(bytes);
        }
        final bytes = await buildPackComponentPdf(pack, {
          'key': 'activityAnswers',
          'title': lang == 'ms' ? 'Jawapan aktiviti' : 'Activity answers',
          'body': '',
          'questions': lessonExtraQuestions(pack),
          'activities': <dynamic>[],
          'visuals': <dynamic>[],
        }, answers: true);
        File(
          '../tmp/lesson-activity-answers-$lang.pdf',
        ).writeAsBytesSync(bytes);
      }
      expect(sources.length, 38);
    },
  );
}
