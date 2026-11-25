import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/progress_pages.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
import 'assessment_setup.dart';
import 'assessment_pages.dart';

class AssessmentTodayPage extends StatefulWidget {
  const AssessmentTodayPage({super.key, required this.store});
  final TeachingStore store;
  @override
  State<AssessmentTodayPage> createState() => _AssessmentTodayPageState();
}

class _AssessmentTodayPageState extends State<AssessmentTodayPage> {
  final _expanded = <String>{'assessments', 'drafts'};
  TeachingStore get store => widget.store;
  String t(String en, String ms) => store.text(en, ms);
  Widget section(String id, String title, List<Widget> rows, Color accent) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                key: ValueKey('home-section-$id'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(
                  () => _expanded.contains(id)
                      ? _expanded.remove(id)
                      : _expanded.add(id),
                ),
                child: Semantics(
                  expanded: _expanded.contains(id),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(width: 4, height: 20, color: accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (rows.isNotEmpty)
                          Text(
                            '${rows.length}',
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text('—', style: TextStyle(color: AppColors.muted)),
              )
            else if (_expanded.contains(id))
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, indent: 16, endIndent: 16),
                      rows[i],
                    ],
                  ],
                ),
              ),
          ],
        ),
      );
  Widget examRow(ClassAssessment exam) => LayoutBuilder(
    builder: (context, cs) {
      final due = TextButton.icon(
        key: ValueKey('home-due-${exam.id}'),
        style: TextButton.styleFrom(
          foregroundColor: exam.dueAt?.isBefore(DateTime.now()) == true
              ? AppColors.dangerInk
              : AppColors.brand,
        ),
        icon: const Icon(Icons.event_outlined, size: 16),
        label: Text(
          exam.dueAt == null
              ? t('Set due date', 'Tetapkan tarikh akhir')
              : '${t('Due', 'Tarikh akhir')} ${teachingDateTime(exam.dueAt!)}',
          style: const TextStyle(fontSize: 12),
        ),
        onPressed: () async {
          final date = await pickTeachingDueDate(context, exam.dueAt);
          if (date != null) {
            await store.putAssessment(exam.copyWith(dueAt: date));
          }
        },
      );
      final info = ListTile(
        key: ValueKey(
          'home-${exam.setupComplete ? 'assessment' : 'draft'}-${exam.id}',
        ),
        title: Text(
          exam.name.isEmpty
              ? t('Untitled assessment', 'Pentaksiran tanpa tajuk')
              : exam.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${store.classById(exam.classId)?.name ?? ''}\n${t('Created', 'Dicipta')} ${teachingDateTime(exam.createdAt)}${exam.setupComplete ? '' : ' · ${exam.setupStep + 1}/4'}',
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        onTap: () => assessmentPush(
          context,
          exam.setupComplete
              ? AssessmentDetailPage(store: store, id: exam.id)
              : AssessmentSetupPage(store: store, id: exam.id),
        ),
      );
      return cs.maxWidth < 650
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                info,
                Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 6),
                  child: due,
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: info),
                Flexible(child: due),
                const SizedBox(width: 10),
              ],
            );
    },
  );
  Widget planRow(TeachingIntervention p) => ListTile(
    title: Text(p.groupName),
    subtitle: Text(
      '${p.pack.title}${p.dueAt == null ? '' : '\n${t('Due', 'Tarikh akhir')} ${teachingDateTime(p.dueAt!)}'}',
    ),
    onTap: () =>
        assessmentPush(context, InterventionDetailPage(store: store, id: p.id)),
  );
  @override
  Widget build(BuildContext context) {
    final reviews = <Widget>[
      for (final a in store.assessments.where((a) => a.setupComplete))
        for (final p in a.pupils)
          if (a.result(p.id).stage == ScanStage.awaitingReview ||
              (a.band(p.id) == ScoreBand.priority &&
                  (a.result(p.id).stage != ScanStage.reviewed ||
                      a.result(p.id).reviewedAt == null)))
            ListTile(
              key: ValueKey('home-review-${a.id}-${p.id}'),
              title: Text(p.name),
              subtitle: Text(
                '${a.name} · ${stageLabel(a.result(p.id).stage, store.settings)}',
              ),
              onTap: () => assessmentPush(
                context,
                PupilReviewPage(store: store, examId: a.id, pupilId: p.id),
              ),
            ),
    ];
    final due =
        store.interventions
            .where(
              (i) =>
                  i.deliveredAt != null &&
                  i.checkedCount < i.pupils.length &&
                  i.dueAt != null,
            )
            .toList()
          ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
    return TeachingPageBody(
      title: t('Assessments', 'Pentaksiran'),
      subtitle: '',
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('home-create-assessment'),
            onPressed: () => startAssessment(context, store),
            icon: const Icon(Icons.add),
            label: Text(t('Create assessment', 'Cipta pentaksiran')),
          ),
        ),
        const SizedBox(height: 20),
        section(
          'assessments',
          t('My assessments', 'Pentaksiran saya'),
          store.assessments.where((a) => a.setupComplete).map(examRow).toList(),
          AppColors.brand,
        ),
        section(
          'attention',
          t('Needs attention', 'Perlu perhatian'),
          reviews,
          AppColors.amber,
        ),
        section(
          'plans',
          t('Teaching plans', 'Rancangan pengajaran'),
          store.interventions
              .where((i) => i.deliveredAt == null)
              .map(planRow)
              .toList(),
          AppColors.teal,
        ),
        section(
          'followups',
          t('Due work', 'Tugasan mengikut tarikh akhir'),
          due.map(planRow).toList(),
          AppColors.brandLight,
        ),
        section(
          'drafts',
          t('Assessment drafts', 'Draf pentaksiran'),
          store.assessments
              .where((a) => !a.setupComplete)
              .map(examRow)
              .toList(),
          AppColors.brand,
        ),
      ],
    );
  }
}
