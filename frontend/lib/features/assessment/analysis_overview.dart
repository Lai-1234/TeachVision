import 'assessment_marking_page.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
import 'assessment_progress.dart';
import 'assessment_pages.dart';
import 'curriculum_catalog.dart';
import 'scoped_analysis.dart';
import 'overview_heatmap.dart';
import '../mastery/tp_pages.dart';

enum AnalysisScope { assessment, classRoom, studyGroup }

class AnalysisOverviewPage extends StatefulWidget {
  const AnalysisOverviewPage({super.key, required this.store});
  final TeachingStore store;
  @override
  State<AnalysisOverviewPage> createState() => _AnalysisOverviewPageState();
}

class _AnalysisOverviewPageState extends State<AnalysisOverviewPage> {
  AnalysisScope _scope = AnalysisScope.assessment;
  String? _selected;
  final _scoreDetails = ExpansibleController();
  final _heatmapDetails = ExpansibleController();
  @override
  void dispose() {
    _scoreDetails.dispose();
    _heatmapDetails.dispose();
    super.dispose();
  }

  String t(String en, String ms) => widget.store.text(en, ms);
  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final eligible = s.assessments
        .where((a) => a.setupComplete && s.visibleClass(a.classId))
        .toList();
    final choices = <String, String>{
      if (_scope == AnalysisScope.assessment)
        for (final a in eligible)
          a.id:
              '${s.classById(a.classId)?.name ?? ''}${a.studyGroupName == null ? '' : ' · ${a.studyGroupName}'} · ${a.name}',
      if (_scope == AnalysisScope.classRoom)
        for (final c in s.classes.where((c) => s.visibleClass(c.id)))
          c.id: c.name,
      if (_scope == AnalysisScope.studyGroup)
        for (final g in s.groups.where((g) => s.visibleClass(g.classId)))
          g.id: '${s.classById(g.classId)?.name ?? ''} · ${g.name}',
    };
    final id = choices.containsKey(_selected)
        ? _selected
        : choices.keys.firstOrNull;
    final group = _scope == AnalysisScope.studyGroup
        ? s.groups.where((g) => g.id == id).firstOrNull
        : null;
    final pupilIds =
        group?.pupilIds.toSet() ??
        (_scope == AnalysisScope.classRoom
            ? s.classById(id ?? '')?.pupils.map((p) => p.id).toSet()
            : null);
    final data = ScopedAnalysis(
      id == null
          ? []
          : s.assessments.where((a) => s.visibleClass(a.classId)).toList(),
      classId:
          group?.classId ?? (_scope == AnalysisScope.classRoom ? id : null),
      pupilIds: pupilIds,
      pupils: _scope == AnalysisScope.assessment
          ? (eligible.where((a) => a.id == id).firstOrNull?.pupils ?? [])
          : s.classes
                .where((c) => c.id == (group?.classId ?? id))
                .expand((c) => c.pupils)
                .where((p) => pupilIds?.contains(p.id) ?? false),
      assessmentId: _scope == AnalysisScope.assessment ? id : null,
    );
    final hasData = data.latest.isNotEmpty;
    final required = data.exams.fold<int>(
      0,
      (n, a) =>
          n +
          a.pupils
              .where(
                (p) =>
                    data.roster.containsKey(p.id) &&
                    a.band(p.id) == ScoreBand.priority,
              )
              .length,
    );
    final reviewed = data.exams.fold<int>(
      0,
      (n, a) =>
          n +
          a.pupils
              .where(
                (p) =>
                    data.roster.containsKey(p.id) &&
                    a.band(p.id) == ScoreBand.priority &&
                    a.result(p.id).stage == ScanStage.reviewed &&
                    a.result(p.id).reviewedAt != null,
              )
              .length,
    );
    final pending = data.pendingReviews;
    final rankedNeeds = data.needs.entries.toList()
      ..sort((a, b) {
        final n = b.value.length.compareTo(a.value.length);
        return n == 0 ? a.key.compareTo(b.key) : n;
      });
    void reviewWork() => assessmentPush(
      context,
      Scaffold(
        appBar: AppBar(
          title: Text(t('Work needing review', 'Kerja perlu disemak')),
        ),
        body: ListenableBuilder(
          listenable: s,
          builder: (context, _) {
            final work = pending
                .where(
                  (r) => needsTeacherReview(s.assessment(r.$1.id), r.$2.id),
                )
                .toList();
            final pupils = work.map((r) => r.$2.id).toSet().length;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '$pupils ${t(pupils == 1 ? 'pupil' : 'pupils', 'murid')} · ${work.length} ${t(work.length == 1 ? 'piece of work' : 'pieces of work', 'hasil kerja')}',
                ),
                if (work.isEmpty)
                  Text(
                    t(
                      'No work waiting for review.',
                      'Tiada kerja menunggu semakan.',
                    ),
                  ),
                for (final (a, p) in work)
                  ListTile(
                    title: Text(p.name),
                    subtitle: Text(
                      '${a.name} · ${s.assessment(a.id).band(p.id) == ScoreBand.priority ? t('Required review: below 40%', 'Semakan wajib: bawah 40%') : t('AI draft awaiting review', 'Draf AI menunggu semakan')}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => assessmentPush(
                      context,
                      AssessmentMarkingPage(
                        store: s,
                        examId: a.id,
                        pupilId: p.id,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
    void scoreContext() => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('About these scores', 'Tentang markah ini')),
        content: SingleChildScrollView(
          child: Text(
            '${t('Pupils with marks', 'Murid dengan markah')}: ${data.latest.length}/${data.roster.length}.\n${t('Latest available scored result per pupil, ordered by assessment creation date. Absent and unmarked results are not zero and do not replace an earlier score. Different assessments may have different difficulty.', 'Keputusan bermarkah terkini setiap murid mengikut tarikh pentaksiran dicipta. Tidak hadir dan belum ditanda bukan sifar dan tidak menggantikan markah terdahulu. Kesukaran pentaksiran mungkin berbeza.')}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t('Close', 'Tutup')),
          ),
        ],
      ),
    );
    void supportPupils() => assessmentPush(
      context,
      Scaffold(
        appBar: AppBar(
          title: Text(
            t('Priority support · below 40%', 'Sokongan keutamaan · bawah 40%'),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              t(
                'A score band guides support; it is not a diagnosis or TP.',
                'Jalur markah memandu sokongan; bukan diagnosis atau TP.',
              ),
            ),
            for (final r in data.latest.values.where(
              (r) => r.$4 == ScoreBand.priority,
            ))
              ListTile(
                title: Text(r.$2.name),
                subtitle: Text('${r.$1.name} · ${r.$3.toStringAsFixed(1)}%'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => assessmentPush(
                  context,
                  AssessmentMarkingPage(
                    store: s,
                    examId: r.$1.id,
                    pupilId: r.$2.id,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    Widget needRow(MapEntry<String, Set<String>> entry) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${curriculumSkill(entry.key)!.label(s.settings.language)} (${entry.value.length})',
      ),
      subtitle: Text(
        t('Open recorded pupil evidence', 'Buka bukti murid direkod'),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => showDialog<void>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(curriculumSkill(entry.key)!.label(s.settings.language)),
          children: [
            for (final a in data.exams.reversed)
              for (final p in a.pupils.where((p) => entry.value.contains(p.id)))
                for (final n
                    in a
                        .result(p.id)
                        .needs
                        .where(
                          (n) =>
                              n.skillId == entry.key &&
                              (n.origin != 'scan' ||
                                  a.result(p.id).stage == ScanStage.reviewed),
                        ))
                  ListTile(
                    title: Text('${p.name} · ${a.name}'),
                    subtitle: Text(
                      '${n.origin == 'scan' ? t('Teacher-confirmed scan finding', 'Dapatan imbasan disahkan guru') : t('Teacher remark', 'Catatan guru')}\n${n.note}\n${n.evidence}',
                    ),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () {
                      Navigator.pop(dialogContext);
                      assessmentPush(
                        context,
                        AssessmentMarkingPage(
                          store: s,
                          examId: a.id,
                          pupilId: p.id,
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
    return TeachingPageBody(
      title: t('Analysis', 'Analisis'),
      subtitle: '',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in AnalysisScope.values)
              ChoiceChip(
                key: ValueKey('analysis-scope-${v.name}'),
                selected: _scope == v,
                label: Text(switch (v) {
                  AnalysisScope.assessment => t('Assessment', 'Pentaksiran'),
                  AnalysisScope.classRoom => t('Class', 'Kelas'),
                  AnalysisScope.studyGroup => t(
                    'Study group',
                    'Kumpulan belajar',
                  ),
                }),
                onSelected: (_) => setState(() {
                  _scope = v;
                  _selected = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey('analysis-selector-${_scope.name}-$id'),
          initialValue: id,
          hint: const Text('\u2014'),
          disabledHint: const Text('\u2014'),
          isExpanded: true,
          decoration: InputDecoration(
            labelText: switch (_scope) {
              AnalysisScope.assessment => t('Assessment', 'Pentaksiran'),
              AnalysisScope.classRoom => t('Class', 'Kelas'),
              AnalysisScope.studyGroup => t('Study group', 'Kumpulan belajar'),
            },
          ),
          items: [
            for (final e in choices.entries)
              DropdownMenuItem(
                value: e.key,
                child: Text(e.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: choices.isEmpty
              ? null
              : (v) => setState(() => _selected = v),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final columns = constraints.maxWidth >= 700 && scale <= 1.3
                ? 4
                : constraints.maxWidth >= 300 && scale <= 1.3
                ? 2
                : 1;
            final tiles = [
              _stat(
                t('Average score', 'Purata markah'),
                data.mean == null ? '—' : '${data.mean!.toStringAsFixed(1)}%',
                AppColors.brand,
                scoreContext,
              ),
              _stat(
                t('Pupils with marks', 'Murid dengan markah'),
                '${data.latest.length}/${data.roster.length}',
                AppColors.brand,
                scoreContext,
              ),
              _stat(
                t('Pupils needing review', 'Murid perlu disemak'),
                '${data.pendingPupils}',
                AppColors.amberInk,
                pending.isEmpty ? null : reviewWork,
              ),
              _stat(
                t('Priority support · <40%', 'Sokongan utama · <40%'),
                '${data.count(ScoreBand.priority)}',
                AppColors.dangerInk,
                data.count(ScoreBand.priority) == 0 ? null : supportPupils,
              ),
            ];
            return Column(
              key: const Key('analysis-metrics'),
              children: [
                for (var i = 0; i < tiles.length; i += columns)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (
                            var j = i;
                            j < i + columns && j < tiles.length;
                            j++
                          ) ...[
                            if (j > i) const SizedBox(width: 8),
                            Expanded(child: tiles[j]),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        Text(
          _scope == AnalysisScope.assessment
              ? '${t('Selected assessment', 'Pentaksiran terpilih')} · n=${data.latest.length}'
              : '${t('Latest available marks', 'Markah terkini tersedia')} · n=${data.latest.length}',
          style: const TextStyle(fontSize: 12, color: AppColors.body),
        ),
        const SizedBox(height: 8),
        TeachingCard(
          key: const Key('analysis-review-status'),
          accent: pending.isNotEmpty ? AppColors.amberInk : AppColors.brand,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TeachingStatus(
                pending.isNotEmpty
                    ? '${data.pendingPupils} ${t(data.pendingPupils == 1 ? 'pupil needs review' : 'pupils need review', 'murid perlu disemak')} · ${pending.length} ${t(pending.length == 1 ? 'piece of work' : 'pieces of work', 'hasil kerja')}'
                    : t(
                        data.exams.isEmpty
                            ? 'No assessment data yet'
                            : 'No mandatory reviews waiting',
                        data.exams.isEmpty
                            ? 'Belum ada data pentaksiran'
                            : 'Tiada semakan wajib menunggu',
                      ),
                color: data.exams.isEmpty
                    ? AppColors.body
                    : pending.isNotEmpty
                    ? AppColors.amberInk
                    : AppColors.tealInk,
              ),
              const SizedBox(height: 4),
              Text(
                pending.isNotEmpty || data.optionalUnreviewed > 0
                    ? t(
                        'Some pupil work has not been reviewed. Learning analysis may be incomplete.',
                        'Sebahagian kerja murid belum disemak. Analisis pembelajaran mungkin tidak lengkap.',
                      )
                    : t(
                        'No recorded need does not mean mastery.',
                        'Tiada keperluan direkod bukan bermaksud penguasaan.',
                      ),
              ),
              if (pending.isNotEmpty)
                TextButton.icon(
                  key: const Key('analysis-next-action'),
                  onPressed: reviewWork,
                  icon: const Icon(Icons.rate_review_outlined),
                  label: Text(t('Review pupil work', 'Semak kerja murid')),
                )
              else if (data.exams.isNotEmpty)
                TextButton.icon(
                  key: const Key('analysis-next-action'),
                  onPressed: () => assessmentPush(
                    context,
                    hasData
                        ? AssessmentAnalysisPage(
                            store: s,
                            initialId: data.exams.last.id,
                            pupilIds: data.roster.keys.toSet(),
                          )
                        : AssessmentMarkingPage(store:s,examId:data.exams.last.id,pupilId:data.exams.last.pupils.firstWhere((p)=>data.roster.containsKey(p.id)).id),
                  ),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(
                    hasData
                        ? t(
                            'Open learning needs',
                            'Buka keperluan pembelajaran',
                          )
                        : t('Record marks first', 'Rekod markah dahulu'),
                  ),
                )
              else
                Text(
                  t(
                    'Create an assessment in Assessments to begin.',
                    'Cipta pentaksiran dalam Pentaksiran untuk bermula.',
                  ),
                ),
            ],
          ),
        ),
        ExpansionTile(
          key: const Key('analysis-about'),
          tilePadding: EdgeInsets.zero,
          title: Text(t('About these results', 'Tentang keputusan ini')),
          children: [
            Text(
              t(
                'Marks, learning needs and TP are separate. Unreviewed work limits what can be concluded. No recorded need does not mean mastery. Historical needs may no longer describe the pupil today.',
                'Markah, keperluan pembelajaran dan TP adalah berasingan. Kerja belum disemak mengehadkan kesimpulan. Tiada keperluan direkod bukan bermaksud penguasaan. Keperluan lama mungkin tidak lagi menggambarkan murid hari ini.',
              ),
            ),
            Text(
              '${t('Required reviews completed', 'Semakan wajib selesai')}: $reviewed/$required · ${t('Optional work without a confirmed review', 'Kerja pilihan tanpa semakan disahkan')}: ${data.optionalUnreviewed}',
            ),
            Text(
              t(
                'Optional scans at 40% or above are not mandatory. Common needs count distinct pupils with teacher remarks or teacher-confirmed scan evidence, across this scope.',
                'Imbasan pilihan pada 40% ke atas tidak diwajibkan. Keperluan lazim mengira murid unik dengan catatan guru atau bukti imbasan disahkan guru dalam skop ini.',
              ),
            ),
            TextButton(
              onPressed: scoreContext,
              child: Text(
                t(
                  'Score calculation and missing marks',
                  'Pengiraan dan markah tiada',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TeachingCard(
          accent: AppColors.amber,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              teachingSection(
                t(
                  'Common recorded learning needs',
                  'Keperluan pembelajaran lazim direkod',
                ),
              ),
              Text(
                t(
                  'Teacher-recorded evidence · distinct pupils per skill. Tap to inspect.',
                  'Bukti direkod guru · murid unik setiap kemahiran. Ketik untuk semak.',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              if (data.needs.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    t(
                      'No confirmed learning need recorded. Check review coverage before drawing conclusions.',
                      'Tiada keperluan disahkan direkod. Semak liputan sebelum membuat kesimpulan.',
                    ),
                  ),
                ),
              ...rankedNeeds.take(3).map(needRow),
              if (data.needs.length > 3)
                ExpansionTile(
                  title: Text(
                    '${t('More recorded skills', 'Kemahiran lain direkod')} (${data.needs.length - 3})',
                  ),
                  children: rankedNeeds.skip(3).map(needRow).toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ExpansionTile(
          key: const Key('analysis-heatmap-details'),
          controller: _heatmapDetails,
          title: Text(
            t(
              'Learning-needs heatmap and evidence',
              'Peta haba keperluan dan bukti',
            ),
          ),
          children: [
            OverviewLearningHeatmap(
              key: ValueKey('overview-heatmap-${_scope.name}-$id'),
              store: s,
              data: data,
            ),
          ],
        ),
        ExpansionTile(
          key: const Key('analysis-score-details'),
          controller: _scoreDetails,
          title: Text(t('Score charts and trends', 'Carta markah dan trend')),
          children: [
            Text(
              '${t('Mean available score', 'Purata markah tersedia')}: ${data.mean == null ? '—' : '${data.mean!.toStringAsFixed(1)}%'} · ${t('Assessments', 'Pentaksiran')}: ${data.exams.length}',
            ),
            TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  teachingSection(t('Score bands', 'Jalur markah')),
                  Text(
                    t(
                      'Latest recorded score per pupil, as a percentage. Missing and absent results are excluded from the mean. Bands are support indicators, not official grades or TP.',
                      'Markah terkini setiap murid dalam peratus. Keputusan tiada dan tidak hadir tidak dikira dalam purata. Jalur ialah petunjuk sokongan, bukan gred rasmi atau TP.',
                    ),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 190,
                    child: BarChart(
                      key: const Key('analysis-score-chart'),
                      BarChartData(
                        minY: 0,
                        maxY: hasData ? (data.latest.length + 1).toDouble() : 5,
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(
                          show: true,
                          drawVerticalLine: false,
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: hasData,
                              reservedSize: 30,
                              interval: data.latest.length > 10
                                  ? (data.latest.length / 5).ceilToDouble()
                                  : 1,
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 32,
                              getTitlesWidget: (v, meta) => Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  ['<40%', '40–<70%', '70–100%'][v
                                      .toInt()
                                      .clamp(0, 2)],
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                          ),
                        ),
                        barTouchData: BarTouchData(enabled: hasData),
                        barGroups: [
                          if (hasData)
                            for (var i = 0; i < 3; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: data
                                        .count(ScoreBand.values[i])
                                        .toDouble(),
                                    color: [
                                      AppColors.danger,
                                      AppColors.amber,
                                      AppColors.teal,
                                    ][i],
                                    width: 32,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ],
                              ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 18,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Text(
                          '${['<40%', '40–<70%', '70–100%'][i]}: ${hasData ? data.count(ScoreBand.values[i]) : '\u2014'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            ...[
              const SizedBox(height: 18),
              TeachingCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    teachingSection(
                      t(
                        'Assessment scores over time',
                        'Markah pentaksiran mengikut masa',
                      ),
                    ),
                    Text(
                      t(
                        'Means for available marks in each assessment. Assessments may cover different skills and pupils; this is not a matched improvement measure.',
                        'Purata markah tersedia bagi setiap pentaksiran. Kemahiran dan murid mungkin berbeza; ini bukan ukuran peningkatan yang dipadankan.',
                      ),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 180,
                      child: LineChart(
                        key: const Key('analysis-trend-chart'),
                        LineChartData(
                          minY: 0,
                          maxY: 100,
                          minX: 0,
                          maxX: data.trend.length > 1
                              ? (data.trend.length - 1).toDouble()
                              : 1,
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(
                            show: true,
                            drawVerticalLine: false,
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 35,
                                interval: 25,
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: data.trend.isNotEmpty,
                                interval: 1,
                                getTitlesWidget: (v, meta) => Text(
                                  '${v.toInt() + 1}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            enabled: data.trend.isNotEmpty,
                          ),
                          lineBarsData: [
                            if (data.trend.isNotEmpty)
                              LineChartBarData(
                                spots: [
                                  for (var i = 0; i < data.trend.length; i++)
                                    FlSpot(i.toDouble(), data.trend[i].$2),
                                ],
                                color: AppColors.brand,
                                barWidth: 3,
                                isCurved: false,
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: AppColors.brand.withValues(alpha: .08),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (data.trend.isEmpty) const Center(child: Text('\u2014')),
                    for (var i = 0; i < data.trend.length; i++)
                      Text(
                        '${i + 1}. ${data.trend[i].$1.name}: ${data.trend[i].$2.toStringAsFixed(1)}% (n=${data.trend[i].$3})',
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
          ],
        ),
        for (final classId in {
          ...data.exams.map((a) => a.classId),
          if (_scope == AnalysisScope.classRoom && id != null) id,
          if (group != null) group.classId,
        }) ...[
          const SizedBox(height: 18),
          TpClassPanel(
            store: s,
            classId: classId,
            pupilIds: data.roster.keys.toSet(),
            showAcrossAssessments: true,
          ),
        ],
        const SizedBox(height: 22),
        teachingSection(
          t('Assessment details & heatmaps', 'Butiran pentaksiran & peta haba'),
        ),
        if (data.exams.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('\u2014')),
        for (final a in data.exams.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TeachingCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                key: ValueKey('analysis-detail-${a.id}'),
                title: Text(
                  a.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${teachingDateTime(a.createdAt)}\n${t('Learning needs, pupil reports and suggested groups', 'Keperluan pembelajaran, laporan murid dan cadangan kumpulan')}',
                ),
                onTap: !a.canAnalyse
                    ? null
                    : () => assessmentPush(
                        context,
                        AssessmentAnalysisPage(
                          store: s,
                          initialId: a.id,
                          pupilIds: pupilIds,
                        ),
                      ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _stat(String title, String value, Color color, VoidCallback? onTap) =>
      TeachingActionSurface(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              Text(title, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      );
}
