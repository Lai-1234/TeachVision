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

Future<void> selectFractionScope(WidgetTester tester) async {
  final scroll = find.byType(Scrollable).first;
  Future<void> show(Finder f) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(f, 200, scrollable: scroll);
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
  }

  final section = find.byKey(const Key('assessment-curriculum'));
  await show(section);
  await tester.tap(
    find.descendant(of: section, matching: find.byType(ListTile)).first,
  );
  await tester.pumpAndSettle();
  final topic = find.byKey(const ValueKey('tp-curriculum-2'));
  await show(topic);
  await tester.tap(
    find.descendant(of: topic, matching: find.byType(ListTile)).first,
  );
  await tester.pumpAndSettle();
  final skill = find.byKey(const ValueKey('tp-skill-2.1.1'));
  await show(skill);
  await tester.tap(skill);
  await tester.pumpAndSettle();
}
