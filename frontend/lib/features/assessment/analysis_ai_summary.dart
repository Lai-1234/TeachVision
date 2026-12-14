import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import '../teaching/cloud_transport.dart';
import '../teaching/class_pages.dart';
import '../teaching/teaching_models.dart';
import 'assessment_models.dart';
import 'assessment_progress.dart';
import 'assessment_marking_page.dart';
import 'curriculum_catalog.dart';
import 'question_generation.dart';
import 'scoped_analysis.dart';

Map<String, dynamic> analysisSummaryInput(
  TeachingStore store,
  ScopedAnalysis data,
  String scope,
) {
  final pupils = data.roster.values.toList();
  return {
    'language': store.settings.language,
    'scope': scope,
    'pupils': [
      for (var i = 0; i < pupils.length; i++)
        {
          'key': 'p${i + 1}',
          'classKey':
              data.exams
                  .where((a) => a.pupils.any((p) => p.id == pupils[i].id))
                  .firstOrNull
                  ?.classId ??
              '',
          'score': data.latest[pupils[i].id]?.$3,
          'unmarked': data.exams
              .where(
                (a) =>
                    a.pupils.any((p) => p.id == pupils[i].id) &&
                    a.result(pupils[i].id).status == ResultStatus.unmarked,
              )
              .length,
          'absent': data.exams
              .where(
                (a) =>
                    a.pupils.any((p) => p.id == pupils[i].id) &&
                    a.result(pupils[i].id).status == ResultStatus.absent,
              )
              .length,
          'photosNeeded': data.exams
              .where(
                (a) =>
                    a.pupils.any((p) => p.id == pupils[i].id) &&
                    a.band(pupils[i].id) == ScoreBand.priority &&
                    a.result(pupils[i].id).files.isEmpty,
              )
              .length,
          'reviewsNeeded': data.pendingReviews
              .where((r) => r.$2.id == pupils[i].id)
              .length,
          'needs': [
            for (final skill in data.needs.entries.where(
              (e) => e.value.contains(pupils[i].id),
            ))
              {
                'skillId': skill.key,
                'note': anonymiseGenerationText(
                  store,
                  data.exams
                      .expand(
                        (a) => a
                            .result(pupils[i].id)
                            .needs
                            .where(
                              (n) =>
                                  n.skillId == skill.key &&
                                  (n.origin != 'scan' ||
                                      a.result(pupils[i].id).stage ==
                                          ScanStage.reviewed),
                            )
                            .map((n) => n.note),
                      )
                      .join(' | '),
                ).characters.take(500).toString(),
              },
          ],
        },
    ],
  };
}

typedef AnalysisSummaryRunner =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> input);

class AnalysisAiSummary extends StatefulWidget {
  const AnalysisAiSummary({
    super.key,
    required this.store,
    required this.data,
    required this.input,
    this.runner,
  });
  final TeachingStore store;
  final ScopedAnalysis data;
  final Map<String, dynamic> input;
  final AnalysisSummaryRunner? runner;
  @override
  State<AnalysisAiSummary> createState() => _AnalysisAiSummaryState();
}

class _AnalysisAiSummaryState extends State<AnalysisAiSummary> {
  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _summary;
  String t(String en, String ms) => widget.store.text(en, ms);
  List<Map<String, dynamic>> get pupils =>
      (widget.input['pupils'] as List).cast<Map<String, dynamic>>();
  String names(List<dynamic> keys) => keys
      .map((key) {
        final index = pupils.indexWhere((p) => p['key'] == key);
        return index < 0 ? '' : widget.data.roster.values.elementAt(index).name;
      })
      .where((n) => n.isNotEmpty)
      .join(', ');
  Future<void> generate() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final transport = CloudTransport(widget.store.scope);
    try {
      final result =
          await (widget.runner?.call(widget.input) ??
              transport.request('/analysis-summary/', body: widget.input));
      if (mounted) setState(() => _summary = result);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            'AI summary unavailable. Check your connection and try again.',
            'Ringkasan AI tidak tersedia. Semak sambungan dan cuba semula.',
          ),
        );
      }
    } finally {
      transport.client.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  void openPupil(int index) {
    final p = widget.data.roster.values.elementAt(index);
    final work = widget.data.exams
        .where((a) => a.pupils.any((r) => r.id == p.id))
        .toList();
    work.sort((a, b) {
      int priority(a) => needsTeacherReview(a, p.id)
          ? 0
          : a.result(p.id).status == ResultStatus.unmarked
          ? 1
          : 2;
      return priority(a).compareTo(priority(b));
    });
    if (work.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AssessmentMarkingPage(
            store: widget.store,
            examId: work.first.id,
            pupilId: p.id,
          ),
        ),
      );
    }
  }

  void reviewGroup(Map group) {
    final keys = group['pupilKeys'] as List;
    final members = [
      for (var i = 0; i < pupils.length; i++)
        if (keys.contains(pupils[i]['key']))
          widget.data.roster.values.elementAt(i),
    ];
    final classId = widget.data.exams
        .firstWhere((a) => a.pupils.any((p) => p.id == members.first.id))
        .classId;
    final skill = group['skillId'] as String;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupFormPage(
          store: widget.store,
          classId: classId,
          initial: TeachingGroup(
            id: teachingId('group'),
            classId: classId,
            name: curriculumSkill(skill)!.label(widget.store.settings.language),
            pupilIds: members.map((p) => p.id).toList(),
            observation: group['reason'] as String,
            skillId: skill,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = pupils;
    final marked = rows.where((p) => p['score'] != null).length;
    final attention = rows
        .where(
          (p) =>
              p['reviewsNeeded'] > 0 ||
              p['unmarked'] > 0 ||
              p['photosNeeded'] > 0 ||
              (p['score'] != null && p['score'] < 40) ||
              (p['needs'] as List).isNotEmpty,
        )
        .toList();
    final summary = _summary;
    final focus = (summary?['focus'] as List? ?? []).cast<Map>();
    final group = summary?['grouping'] as Map?;
    Widget heading(IconData icon, String title) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.brand),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: AppType.section)),
        ],
      ),
    );
    return TeachingCard(
      backgroundColor: AppColors.mint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          teachingSection(t('AI teaching summary', 'Ringkasan pengajaran AI')),
          Text(
            t(
              'See who needs help and choose your next action.',
              'Lihat murid yang perlukan bantuan dan pilih tindakan seterusnya.',
            ),
          ),
          const SizedBox(height: 12),
          if (rows.isNotEmpty)
            Semantics(
              label: t(
                '$marked of ${rows.length} pupils have marks',
                '$marked daripada ${rows.length} murid mempunyai markah',
              ),
              child: LinearProgressIndicator(
                value: rows.isEmpty ? 0 : marked / rows.length,
                minHeight: 6,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            t(
              '$marked/${rows.length} pupils have marks',
              '$marked/${rows.length} murid mempunyai markah',
            ),
            style: AppType.supporting,
          ),
          heading(
            Icons.checklist,
            t('What is missing?', 'Apa yang belum lengkap?'),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final item in [
                ('unmarked', t('Unmarked work', 'Kerja belum ditanda')),
                ('photosNeeded', t('Photos needed', 'Foto diperlukan')),
                ('reviewsNeeded', t('Teacher reviews', 'Semakan guru')),
                ('absent', t('Absent records', 'Rekod tidak hadir')),
              ])
                TeachingStatus(
                  '${rows.fold<int>(0, (n, p) => n + (p[item.$1] as int))} \u00b7 ${item.$2}',
                  color: rows.any((p) => p[item.$1] > 0)
                      ? AppColors.amberInk
                      : AppColors.tealInk,
                ),
            ],
          ),
          Text(
            t(
              'Photos are required below 40%. Absent work stays separate from marks.',
              'Foto diwajibkan bawah 40%. Kerja tidak hadir berasingan daripada markah.',
            ),
            style: AppType.supporting,
          ),
          if (attention.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                t(
                  'Who needs attention? (${attention.length})',
                  'Siapa perlu perhatian? (${attention.length})',
                ),
                style: AppType.section,
              ),
              children: [
                for (final p in attention)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(names([p['key']])),
                    subtitle: Text(
                      [
                        if (p['unmarked'] > 0)
                          t(
                            '${p['unmarked']} unmarked',
                            '${p['unmarked']} belum ditanda',
                          ),
                        if (p['photosNeeded'] > 0)
                          t('Add work photo', 'Tambah foto kerja'),
                        if (p['reviewsNeeded'] > 0)
                          t('Review work', 'Semak kerja'),
                        if (p['score'] != null && p['score'] < 40)
                          t('Score below 40%', 'Markah bawah 40%'),
                        if ((p['needs'] as List).isNotEmpty)
                          t(
                            'Recorded skill needs',
                            'Keperluan kemahiran direkod',
                          ),
                      ].join(' \u00b7 '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openPupil(rows.indexOf(p)),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('generate-analysis-summary'),
            onPressed: _busy || rows.isEmpty ? null : generate,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: Text(
              _busy
                  ? t('Summarising...', 'Meringkaskan...')
                  : summary == null
                  ? t('Generate AI summary', 'Jana ringkasan AI')
                  : t('Refresh AI summary', 'Kemas kini ringkasan AI'),
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
            Semantics(
              liveRegion: true,
              child: Text(
                t(
                  'AI is reading this selection. You can keep viewing the results.',
                  'AI sedang membaca pilihan ini. Anda boleh terus melihat keputusan.',
                ),
                style: AppType.supporting,
              ),
            ),
          ],
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.dangerInk),
              ),
            ),
          if (summary != null) ...[
            heading(Icons.insights_outlined, t('Conclusion', 'Kesimpulan')),
            Text(summary['conclusion'] as String),
            Text(summary['limitation'] as String, style: AppType.supporting),
            heading(
              Icons.track_changes,
              t('Focus and next steps', 'Fokus dan langkah seterusnya'),
            ),
            if (focus.isEmpty)
              Text(
                t(
                  'Review work or add observations to identify a skill to focus on.',
                  'Semak kerja atau tambah pemerhatian untuk mengenal pasti fokus kemahiran.',
                ),
              ),
            for (final f in focus)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      curriculumSkill(
                        f['skillId'] as String,
                      )!.label(widget.store.settings.language),
                      style: AppType.section,
                    ),
                    Text(
                      names(f['pupilKeys'] as List),
                      style: AppType.supporting,
                    ),
                    Text(f['reason'] as String),
                    for (final step in f['steps'] as List)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.arrow_right, size: 20),
                            Expanded(child: Text(step as String)),
                          ],
                        ),
                      ),
                    Text(
                      '${t('Check learning', 'Semak pembelajaran')} \u00b7 ${f['check']}',
                      style: AppType.supporting,
                    ),
                  ],
                ),
              ),
            if (group != null) ...[
              heading(
                Icons.groups_outlined,
                t(
                  'Would a study group help?',
                  'Adakah kumpulan belajar membantu?',
                ),
              ),
              TeachingStatus(switch (group['decision']) {
                'suggest' => t(
                  'Consider a temporary group',
                  'Pertimbangkan kumpulan sementara',
                ),
                'use_existing' => t(
                  'Use this study group',
                  'Gunakan kumpulan ini',
                ),
                'review_first' => t(
                  'Review evidence first',
                  'Semak bukti dahulu',
                ),
                _ => t(
                  'A new group is not needed now',
                  'Kumpulan baharu tidak diperlukan sekarang',
                ),
              }, color: AppColors.brand),
              if ((group['pupilKeys'] as List).isNotEmpty)
                Text(
                  names(group['pupilKeys'] as List),
                  style: AppType.supporting,
                ),
              Text(group['reason'] as String),
              if (group['decision'] == 'suggest')
                OutlinedButton.icon(
                  onPressed: () => reviewGroup(group),
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(
                    t('Review group suggestion', 'Semak cadangan kumpulan'),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Text(
              t(
                'AI suggestion \u00b7 teacher review required',
                'Cadangan AI \u00b7 semakan guru diperlukan',
              ),
              style: AppType.supporting,
            ),
          ],
        ],
      ),
    );
  }
}
