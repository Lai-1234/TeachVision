import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import 'assessment_marking_page.dart';
import 'assessment_models.dart';
import 'scoped_analysis.dart';

typedef _Work = (ClassAssessment, ClassPupil);

class AnalysisRecords extends StatelessWidget {
  const AnalysisRecords({
    super.key,
    required this.store,
    required this.data,
    required this.reviewWork,
  });
  final TeachingStore store;
  final ScopedAnalysis data;
  final VoidCallback reviewWork;

  @override
  Widget build(BuildContext context) {
    final t = store.text;
    final work = <_Work>[
      for (final a in data.exams)
        for (final p in a.pupils)
          if (data.roster.containsKey(p.id)) (a, p),
    ];
    if (work.isEmpty) {
      return Text(
        t('No assessment records yet.', 'Belum ada rekod pentaksiran.'),
        style: AppType.supporting,
      );
    }
    final unmarked = work
        .where(
          (w) =>
              w.$1.result(w.$2.id).status != ResultStatus.absent &&
              w.$1.band(w.$2.id) == ScoreBand.notAssessed,
        )
        .toList();
    final photos = work
        .where(
          (w) =>
              w.$1.band(w.$2.id) == ScoreBand.priority &&
              w.$1.result(w.$2.id).files.isEmpty,
        )
        .toList();
    final absent = work
        .where((w) => w.$1.result(w.$2.id).status == ResultStatus.absent)
        .toList();
    final pending = data.pendingReviews;
    final missing =
        unmarked.isNotEmpty || photos.isNotEmpty || pending.isNotEmpty;
    void openWork(String title, List<_Work> entries) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ListView.builder(
            itemCount: entries.length,
            itemBuilder: (context, i) {
              final (a, p) = entries[i];
              return ListTile(
                title: Text(p.name),
                subtitle: Text(a.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AssessmentMarkingPage(
                      store: store,
                      examId: a.id,
                      pupilId: p.id,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    Widget row(
      String label,
      List<_Work> entries, {
      VoidCallback? action,
      Key? key,
    }) => ListTile(
      key: key,
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontSize: 14)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${entries.length}'),
          const Icon(Icons.chevron_right, size: 18),
        ],
      ),
      onTap: action ?? () => openWork(label, entries),
    );
    return Container(
      key: const Key('analysis-review-status'),
      child: ExpansionTile(
        key: ValueKey(missing),
        initiallyExpanded: missing,
        tilePadding: EdgeInsets.zero,
        leading: Icon(
          missing ? Icons.pending_actions : Icons.check_circle_outline,
          size: 20,
          color: missing ? AppColors.amberInk : AppColors.tealInk,
        ),
        title: Text(
          missing
              ? t('Records to complete', 'Rekod belum lengkap')
              : t('All required records complete', 'Semua rekod wajib lengkap'),
          style: const TextStyle(fontSize: 14),
        ),
        children: [
          if (unmarked.isNotEmpty)
            row(t('Unmarked work', 'Kerja belum ditanda'), unmarked),
          if (photos.isNotEmpty)
            row(t('Missing photos', 'Foto belum dimuat naik'), photos),
          if (pending.isNotEmpty)
            row(
              t('Review pupil work', 'Semak kerja murid'),
              pending,
              key: const Key('analysis-next-action'),
              action: reviewWork,
            ),
          if (absent.isNotEmpty)
            row(t('Absence records', 'Rekod ketidakhadiran'), absent),
          if (!missing && absent.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  t(
                    'Every assigned pupil has a mark.',
                    'Semua murid yang ditugaskan mempunyai markah.',
                  ),
                  style: AppType.supporting,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
