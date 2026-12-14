import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'package:teachvision/features/teaching/teaching_workspace.dart';
import 'package:teachvision/features/teaching/tutorial_page.dart';
import 'package:teachvision/theme/app_theme.dart';
import 'analysis_visuals_test.dart' show analysisFixture;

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
  testWidgets('fictional dashboard baseline and refreshed viewport evidence', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = await analysisFixture();
    store.tutorialOfferVersion = teachingTutorialVersion;
    final boundaryKey = GlobalKey();
    final phase = Platform.environment['HCI_PHASE'] ?? 'after';
    final directory = Directory('../output/hci-2026-12-13/$phase')
      ..createSync(recursive: true);
    Future<void> capture(String name) async {
      await tester.runAsync(() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final picture = await boundary.toImage(pixelRatio: 1);
        final data = await picture.toByteData(format: ui.ImageByteFormat.png);
        File(
          '${directory.path}/$name.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        picture.dispose();
      });
    }

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: TeachVisionTheme.light,
          home: TeachingWorkspace(store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture('assessments-390');
    if (phase != 'before') {
      final search = tester.getRect(
        find.byKey(const Key('assessment-search-toggle')),
      );
      final filter = tester.getRect(
        find.byKey(const Key('assessment-filters')),
      );
      final pack = tester.getRect(find.byKey(const Key('home-applied-packs')));
      final row = tester.getRect(find.byKey(const Key('home-assessment-exam')));
      expect(pack.left, row.left);
      expect(pack.right, row.right);
      expect(pack.height, greaterThanOrEqualTo(48));
      expect(search.top - pack.bottom, greaterThanOrEqualTo(8));
      expect(filter.left - search.right, greaterThanOrEqualTo(8));
      expect((filter.center.dy - search.center.dy).abs(), lessThan(1));
      expect(find.byKey(const Key('assessment-search')), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
    }
    final home = find.byKey(const ValueKey('home-assessment-exam'));
    if (home.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        home,
        150,
        scrollable: find.byType(Scrollable).first,
      );
    }
    final firstTop = tester.getTopLeft(home).dy;
    final firstBottom = tester.getBottomRight(home).dy;
    if (phase != 'before') {
      expect(
        firstBottom,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('workspace-navigation'))).dy,
        ),
      );
    }
    await tester.ensureVisible(home);
    await tester.pumpAndSettle();
    final homeScroll = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    await tester.tap(find.text('Analysis').last);
    await tester.pumpAndSettle();
    await capture('analysis-390');
    final metric = find.text('Pupils with marks');
    if (metric.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        metric,
        150,
        scrollable: find
            .descendant(
              of: find.byType(AnalysisOverviewPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    final metricTop = tester.getTopLeft(metric).dy;
    final reviewBottom = phase == 'before'
        ? null
        : tester
              .getBottomRight(find.byKey(const Key('analysis-review-status')))
              .dy;
    if (phase != 'before') {
      expect(
        reviewBottom!,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('workspace-navigation'))).dy,
        ),
      );
    }
    await tester.ensureVisible(metric);
    await tester.pumpAndSettle();
    final analysisScroll = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(AnalysisOverviewPage),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    File('${directory.path}/measurements.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'fixture':
            'analysisFixture fictional 4 pupils, same source fixture before and after',
        'viewport': '390x844, default text, guide dismissed',
        'app_bar_height': tester.getSize(find.byType(AppBar)).height,
        'first_assessment_top_before_ensure_visible': firstTop,
        'first_assessment_bottom': firstBottom,
        'scroll_to_first_assessment': homeScroll,
        'marks_metric_top_before_ensure_visible': metricTop,
        'scroll_to_marks_metric': analysisScroll,
        'review_status_bottom': reviewBottom,
        'scroll_measurement_note':
            'ensureVisible alignment probe, not minimum scrolling required by a teacher; compare initial content positions and screenshots instead',
        'scope':
            'Flutter widget rendering only; not physical iPhone or browser accessibility evidence',
      }),
    );
    expect(tester.takeException(), isNull);
  });
}
