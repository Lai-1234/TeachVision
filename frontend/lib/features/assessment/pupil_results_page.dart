import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
import 'assessment_pages.dart';
import 'combined_review_card.dart';

class PupilResultsPage extends StatelessWidget {
  const PupilResultsPage({
    super.key,
    required this.store,
    required this.examId,
    this.focusPupilId,
  });
  final TeachingStore store;
  final String examId;
  final String? focusPupilId;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final a = store.assessment(examId), t = store.text;
      final scores = [
        for (final p in a.pupils)
          if (a.band(p.id) != ScoreBand.notAssessed)
            ExactMark.parse(a.result(p.id).marks!).value /
                ExactMark.parse(a.maximum).value *
                100,
      ];
      return Scaffold(
        appBar: AppBar(title: Text(t('Pupil results', 'Keputusan murid'))),
        body: TeachingPageBody(
          title: a.name,
          subtitle:
              '${store.classById(a.classId)?.name ?? ''} / ${a.pupils.length} ${t('pupils', 'murid')}',
          children: [
            TeachingCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('Average score', 'Purata markah'),
                          style: AppType.supporting,
                        ),
                        Text(
                          scores.isEmpty
                              ? '-'
                              : '${(scores.reduce((a, b) => a + b) / scores.length).toStringAsFixed(1)}%',
                          style: AppType.page,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('Marked pupils', 'Murid bermarkah'),
                          style: AppType.supporting,
                        ),
                        Text(
                          '${scores.length}/${a.pupils.length}',
                          style: AppType.page,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('results-view-analysis'),
              onPressed: a.canAnalyse
                  ? () => assessmentPush(
                      context,
                      AssessmentAnalysisPage(store: store, initialId: a.id),
                    )
                  : null,
              icon: const Icon(Icons.bar_chart),
              label: Text(t('View analysis', 'Lihat analisis')),
            ),
            const SizedBox(height: 12),
            TeachingCard(
              child: Column(
                children: [
                  for (var i = 0; i < a.pupils.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    CombinedReviewCard(
                      key: ValueKey('result-${a.pupils[i].id}'),
                      store: store,
                      examId: a.id,
                      pupilId: a.pupils[i].id,
                      expanded: a.pupils[i].id == focusPupilId,
                      embedded: true,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
