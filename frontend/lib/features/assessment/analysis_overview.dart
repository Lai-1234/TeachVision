import 'dart:convert';
import 'analysis_ai_summary.dart';
import 'analysis_records.dart';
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
    final choices = <String, (String, String)>{
      if (_scope == AnalysisScope.assessment)
        for (final a in eligible)
          a.id: (
            a.name,
            [
              s.classById(a.classId)?.name ?? '',
              if (a.studyGroupName != null) a.studyGroupName!,
            ].where((v) => v.isNotEmpty).join(' \u00b7 '),
          ),
      if (_scope == AnalysisScope.classRoom)
        for (final c in s.classes.where((c) => s.visibleClass(c.id)))
          c.id: (c.name, ''),
      if (_scope == AnalysisScope.studyGroup)
        for (final g in s.groups.where((g) => s.visibleClass(g.classId)))
          g.id: (g.name, s.classById(g.classId)?.name ?? ''),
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
    void help() => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('Understanding these results', 'Memahami keputusan ini')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t(
                  'Each pupil counts once per skill. Learning needs come from teacher remarks and teacher-confirmed scan findings. An empty record does not establish mastery. Earlier observations may no longer apply.',
                  'Setiap murid dikira sekali bagi setiap kemahiran. Keperluan pembelajaran berdasarkan catatan guru dan dapatan imbasan yang disahkan guru. Rekod kosong tidak membuktikan penguasaan. Pemerhatian terdahulu mungkin sudah berubah.',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t(
                  'Work below 40% requires a photo and teacher review. Photos are optional at 40% and above. Pending reviews count pieces of work. Absences are recorded separately.',
                  'Kerja dengan markah bawah 40% memerlukan foto dan semakan guru. Foto adalah pilihan bagi markah 40% dan ke atas. Semakan tertunda mengira hasil kerja. Ketidakhadiran direkod secara berasingan.',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t(
                  'Scores describe marked work. The teacher records TP separately for the assessed skills.',
                  'Markah menerangkan kerja yang ditanda. Guru merekodkan TP secara berasingan bagi kemahiran yang ditaksir.',
                ),
              ),
              TextButton(
                onPressed: scoreContext,
                child: Text(
                  t('How scores are calculated', 'Cara markah dikira'),
                ),
              ),
            ],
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
    String scopeName(AnalysisScope scope) => switch (scope) {
      AnalysisScope.assessment => t('Assessment', 'Pentaksiran'),
      AnalysisScope.classRoom => t('Class', 'Kelas'),
      AnalysisScope.studyGroup => t('Study group', 'Kumpulan belajar'),
    };
    final input = analysisSummaryInput(s, data, _scope.name);
    Widget needRow(MapEntry<String, Set<String>> entry) {
      final skill = curriculumSkill(entry.key)!;
      return ListTile(
        key: ValueKey('analysis-need-${entry.key}'),
        contentPadding: EdgeInsets.zero,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(skill.code, style: AppType.supporting),
            Text(
              skill.label(s.settings.language).substring(skill.code.length + 3),
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: entry.value.length / data.roster.length,
                    semanticsLabel: t(
                      'Pupils with this recorded need',
                      'Murid dengan keperluan ini',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${entry.value.length}/${data.roster.length} ${t('pupils', 'murid')}',
                  style: AppType.supporting,
                ),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => SimpleDialog(
            title: Text(curriculumSkill(entry.key)!.label(s.settings.language)),
            children: [
              for (final a in data.exams.reversed)
                for (final p in a.pupils.where(
                  (p) => entry.value.contains(p.id),
                ))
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
    }

    final selection = choices[id];
    return TeachingPageBody(
      title: t('Analysis', 'Analisis'),
      subtitle: '',
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final vertical =
                box.maxWidth / MediaQuery.textScalerOf(context).scale(14) < 18;
            return SegmentedButton<AnalysisScope>(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              expandedInsets: vertical ? null : EdgeInsets.zero,
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                minimumSize: const Size(44, 48),
                backgroundColor: AppColors.surface,
                selectedBackgroundColor: AppColors.selected,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              segments: [
                for (final v in AnalysisScope.values)
                  ButtonSegment(
                    value: v,
                    label: Text(
                      scopeName(v),
                      key: ValueKey('analysis-scope-${v.name}'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: _scope == v
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
              ],
              selected: {_scope},
              onSelectionChanged: (values) => setState(() {
                _scope = values.single;
                _selected = null;
              }),
            );
          },
        ),
        const SizedBox(height: 8),
        TeachingCard(
          padding: EdgeInsets.zero,
          child: PopupMenuButton<String>(
            key: ValueKey('analysis-selector-${_scope.name}-$id'),
            enabled: choices.isNotEmpty,
            tooltip: t(
              'Choose ${scopeName(_scope).toLowerCase()}',
              'Pilih ${scopeName(_scope).toLowerCase()}',
            ),
            initialValue: id,
            onSelected: (value) => setState(() => _selected = value),
            itemBuilder: (_) => [
              for (final choice in choices.entries)
                PopupMenuItem(
                  value: choice.key,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(choice.value.$1),
                    subtitle: choice.value.$2.isEmpty
                        ? null
                        : Text(choice.value.$2),
                  ),
                ),
            ],
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 2,
              ),
              title: Text(
                selection?.$1 ?? t('None available', 'Tiada pilihan'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: selection == null || selection.$2.isEmpty
                  ? null
                  : Text(selection.$2, style: AppType.supporting),
              trailing: const Icon(Icons.expand_more, size: 20),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TeachingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                key: const Key('analysis-metrics'),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _stat(
                          t('Average score', 'Purata markah'),
                          data.mean == null
                              ? '—'
                              : '${data.mean!.toStringAsFixed(1)}%',
                          AppColors.brand,
                          scoreContext,
                        ),
                      ),
                      Expanded(
                        child: _stat(
                          t('Marked pupils', 'Murid bermarkah'),
                          '${data.latest.length}/${data.roster.length}',
                          AppColors.ink,
                          scoreContext,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _stat(
                          t('Priority support', 'Sokongan utama'),
                          '${data.count(ScoreBand.priority)}',
                          data.count(ScoreBand.priority) > 0
                              ? AppColors.dangerInk
                              : AppColors.ink,
                          data.count(ScoreBand.priority) > 0
                              ? supportPupils
                              : null,
                          hint: t('Below 40%', 'Bawah 40%'),
                        ),
                      ),
                      Expanded(
                        child: _stat(
                          t('Pending reviews', 'Semakan tertunda'),
                          '${pending.length}',
                          pending.isNotEmpty
                              ? AppColors.amberInk
                              : AppColors.ink,
                          pending.isEmpty ? null : reviewWork,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 16),
              AnalysisRecords(
                key: ValueKey('records-${_scope.name}-$id'),
                store: s,
                data: data,
                reviewWork: reviewWork,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AnalysisAiSummary(
          key: ValueKey(jsonEncode([_scope.name, id, input])),
          store: s,
          data: data,
          input: input,
        ),
        const SizedBox(height: 16),
        TeachingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t('Learning needs', 'Keperluan pembelajaran'),
                      style: AppType.section,
                    ),
                  ),
                  IconButton(
                    tooltip: t(
                      'How learning needs are counted',
                      'Cara keperluan pembelajaran dikira',
                    ),
                    onPressed: help,
                    icon: const Icon(Icons.info_outline, size: 19),
                  ),
                ],
              ),
              if (rankedNeeds.isEmpty)
                Text(
                  t(
                    'No learning needs recorded.',
                    'Tiada keperluan pembelajaran direkodkan.',
                  ),
                ),
              if (rankedNeeds.isNotEmpty) needRow(rankedNeeds.first),
              if (rankedNeeds.length > 1)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    t(
                      'More skills (${rankedNeeds.length - 1})',
                      'Kemahiran lain (${rankedNeeds.length - 1})',
                    ),
                  ),
                  children: rankedNeeds.skip(1).map(needRow).toList(),
                ),
              if (hasData && data.exams.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => assessmentPush(
                      context,
                      AssessmentAnalysisPage(
                        store: s,
                        initialId: data.exams.last.id,
                        pupilIds: data.roster.keys.toSet(),
                      ),
                    ),
                    child: Text(
                      _scope == AnalysisScope.assessment
                          ? t(
                              'View learning needs',
                              'Lihat keperluan pembelajaran',
                            )
                          : t(
                              'View latest assessment',
                              'Lihat pentaksiran terkini',
                            ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        teachingSection(t('Detailed analysis', 'Analisis terperinci')),
        TeachingCard(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              ExpansionTile(
                key: const Key('analysis-heatmap-details'),
                tilePadding: EdgeInsets.zero,
                leading: const Icon(Icons.grid_on_outlined, size: 20),
                controller: _heatmapDetails,
                title: Text(
                  t(
                    'Learning needs heatmap',
                    'Peta haba keperluan pembelajaran',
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
                tilePadding: EdgeInsets.zero,
                leading: const Icon(Icons.show_chart, size: 20),
                controller: _scoreDetails,
                title: Text(t('Score trends', 'Trend markah')),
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
                              maxY: hasData
                                  ? (data.latest.length + 1).toDouble()
                                  : 5,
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
                                        ? (data.latest.length / 5)
                                              .ceilToDouble()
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
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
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
                                        for (
                                          var i = 0;
                                          i < data.trend.length;
                                          i++
                                        )
                                          FlSpot(
                                            i.toDouble(),
                                            data.trend[i].$2,
                                          ),
                                      ],
                                      color: AppColors.brand,
                                      barWidth: 3,
                                      isCurved: false,
                                      belowBarData: BarAreaData(
                                        show: true,
                                        color: AppColors.brand.withValues(
                                          alpha: .08,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (data.trend.isEmpty)
                            const Center(child: Text('\u2014')),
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
              })
                TpClassPanel(
                  store: s,
                  classId: classId,
                  pupilIds: data.roster.keys.toSet(),
                  showAcrossAssessments: true,
                  embedded: true,
                ),
              ExpansionTile(
                key: const Key('analysis-assessment-details'),
                tilePadding: EdgeInsets.zero,
                leading: const Icon(Icons.assignment_outlined, size: 20),
                title: Text(t('Assessment details', 'Butiran pentaksiran')),
                children: [
                  if (data.exams.isEmpty)
                    Text(
                      t(
                        'No assessments in this selection.',
                        'Tiada pentaksiran dalam pilihan ini.',
                      ),
                    ),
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
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            key: const Key('analysis-about'),
            onPressed: help,
            icon: const Icon(Icons.help_outline, size: 17),
            label: Text(
              t('Understanding these results', 'Memahami keputusan ini'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stat(
    String title,
    String value,
    Color color,
    VoidCallback? onTap, {
    String? hint,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.supporting),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          if (hint != null) Text(hint, style: AppType.supporting),
        ],
      ),
    ),
  );
}
