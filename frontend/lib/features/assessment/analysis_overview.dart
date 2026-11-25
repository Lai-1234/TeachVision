import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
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
    final eligible = s.assessments.where((a) => a.setupComplete).toList();
    final choices = <String, String>{
      if (_scope == AnalysisScope.assessment)
        for (final a in eligible)
          a.id: '${s.classById(a.classId)?.name ?? ''} · ${a.name}',
      if (_scope == AnalysisScope.classRoom)
        for (final c in s.classes) c.id: c.name,
      if (_scope == AnalysisScope.studyGroup)
        for (final g in s.groups)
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
      id == null ? [] : s.assessments,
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
    final pending = <(ClassAssessment, ClassPupil)>[
      for (final a in data.exams)
        for (final p in a.pupils)
          if (data.roster.containsKey(p.id) &&
              a.band(p.id) == ScoreBand.priority &&
              (a.result(p.id).stage != ScanStage.reviewed ||
                  a.result(p.id).reviewedAt == null))
            (a, p),
    ];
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
                        PupilReviewPage(store: s, examId: a.id, pupilId: p.id),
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
        const SizedBox(height: 20),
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
        const SizedBox(height: 16),
        TeachingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _scope == AnalysisScope.assessment
                    ? t(
                        'Selected assessment and its pupil roster',
                        'Pentaksiran terpilih dan senarai muridnya',
                      )
                    : t(
                        'Selected pupils: latest available marks; recorded needs across their assessments.',
                        'Murid terpilih: markah terkini tersedia; keperluan direkod merentas pentaksiran mereka.',
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                '${t('Required reviews outstanding', 'Semakan wajib belum selesai')}: ${required - reviewed}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                t(
                  'Unscanned or unreviewed work has incomplete diagnostic coverage. No recorded need does not mean mastery.',
                  'Kerja belum diimbas atau disemak mempunyai liputan diagnostik tidak lengkap. Tiada keperluan direkod bukan bermaksud penguasaan.',
                ),
              ),
              const SizedBox(height: 12),
              if (pending.isNotEmpty)
                FilledButton.icon(
                  key: const Key('analysis-next-action'),
                  onPressed: () => assessmentPush(
                    context,
                    PupilReviewPage(
                      store: s,
                      examId: pending.first.$1.id,
                      pupilId: pending.first.$2.id,
                    ),
                  ),
                  icon: const Icon(Icons.rate_review_outlined),
                  label: Text(
                    t('Review required pupil work', 'Semak kerja murid wajib'),
                  ),
                )
              else if (data.exams.isNotEmpty)
                FilledButton.icon(
                  key: const Key('analysis-next-action'),
                  onPressed: () => assessmentPush(
                    context,
                    hasData
                        ? AssessmentAnalysisPage(
                            store: s,
                            initialId: data.exams.last.id,
                            pupilIds: data.roster.keys.toSet(),
                          )
                        : ResultsMethodPage(store: s, id: data.exams.last.id),
                  ),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(
                    hasData
                        ? t(
                            'Review needs and suggested groups',
                            'Semak keperluan dan cadangan kumpulan',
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
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _stat(
              t('Pupils with marks', 'Murid dengan markah'),
              hasData
                  ? '${data.latest.length}/${data.roster.length}'
                  : '\u2014',
              AppColors.brand,
            ),
            _stat(
              t('Mean score', 'Purata markah'),
              data.mean == null ? '—' : '${data.mean!.toStringAsFixed(1)}%',
              AppColors.teal,
            ),
            _stat(
              t('Assessments', 'Pentaksiran'),
              data.exams.isEmpty ? '—' : '${data.exams.length}',
              AppColors.amber,
            ),
            _stat(
              t('Required scans reviewed', 'Imbasan wajib disemak'),
              required == 0 ? '\u2014' : '$reviewed/$required',
              AppColors.brandLight,
            ),
          ],
        ),
        const SizedBox(height: 18),
        TeachingCard(
          accent: AppColors.amber,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              teachingSection(
                t('Recorded learning needs', 'Keperluan pembelajaran direkod'),
              ),
              Text(
                t(
                  'Unique pupils per skill across selected assessments. Only teacher-confirmed scan findings and teacher remarks are included. An unrecorded need does not mean mastery.',
                  'Murid unik setiap kemahiran dalam pentaksiran terpilih. Hanya dapatan imbasan disahkan guru dan catatan guru dikira. Tiada rekod keperluan tidak bermaksud penguasaan.',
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
              ...data.needs.entries.take(3).map(needRow),
              if (data.needs.length > 3)
                ExpansionTile(
                  title: Text(
                    '${t('More recorded skills', 'Kemahiran lain direkod')} (${data.needs.length - 3})',
                  ),
                  children: data.needs.entries.skip(3).map(needRow).toList(),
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

  Widget _stat(String title, String value, Color color) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 130),
    child: TeachingCard(
      accent: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );
}
