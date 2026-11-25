import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/analysis_overview.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';

Finder analysisScroll() => find
    .descendant(
      of: find.byType(AssessmentAnalysisPage).evaluate().isNotEmpty
          ? find.byType(AssessmentAnalysisPage)
          : find.byType(AnalysisOverviewPage),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> revealPilot(WidgetTester tester, Finder finder) async {
  final scroll = analysisScroll();
  if (finder.evaluate().isEmpty) {
    await tester.drag(scroll, const Offset(0, 10000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: scroll,
      maxScrolls: 70,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> openPilotDetails(WidgetTester tester, String key) async {
  final section = find.byKey(Key(key));
  await revealPilot(tester, section);
  final tile = tester.widget<ExpansionTile>(section);
  if (tile.controller?.isExpanded != true) {
    final header = find
        .descendant(of: section, matching: find.byType(ListTile))
        .first;
    await tester.ensureVisible(header);
    await tester.tap(header);
    await tester.pumpAndSettle();
  }
}
