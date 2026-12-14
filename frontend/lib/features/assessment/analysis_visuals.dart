import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'analysis_snapshot.dart';
import 'assessment_models.dart';
import 'curriculum_catalog.dart';

String _date(DateTime at) => '${at.day}/${at.month}/${at.year}';

String _stateLabel(LearningCellState state, TeachingStore store) =>
    switch (state) {
      LearningCellState.notRecorded => store.text('No record', 'Tiada rekod'),
      LearningCellState.pendingReview => store.text(
        'Teacher review pending',
        'Menunggu semakan guru',
      ),
      LearningCellState.needsSupport => store.text(
        'Needs support',
        'Perlu sokongan',
      ),
      LearningCellState.improving => store.text('Improving', 'Bertambah baik'),
      LearningCellState.ready => store.text(
        'Ready for next step',
        'Sedia ke langkah seterusnya',
      ),
    };

Color _stateColor(LearningCellState state) => switch (state) {
  LearningCellState.notRecorded => AppColors.muted,
  LearningCellState.pendingReview => AppColors.amberInk,
  LearningCellState.needsSupport => AppColors.dangerInk,
  LearningCellState.improving || LearningCellState.ready => AppColors.tealInk,
};

IconData _stateIcon(LearningCellState state) => switch (state) {
  LearningCellState.notRecorded => Icons.remove,
  LearningCellState.pendingReview => Icons.help_outline,
  LearningCellState.needsSupport => Icons.priority_high,
  LearningCellState.improving => Icons.trending_up,
  LearningCellState.ready => Icons.check,
};

class AssessmentVisualAnalysis extends StatefulWidget {
  const AssessmentVisualAnalysis({
    super.key,
    required this.store,
    required this.snapshot,
    required this.openPupil,
    required this.openTeaching,
  });
  final TeachingStore store;
  final AnalysisSnapshot snapshot;
  final ValueChanged<String> openPupil;
  final ValueChanged<String> openTeaching;
  @override
  State<AssessmentVisualAnalysis> createState() =>
      _AssessmentVisualAnalysisState();
}

class _AssessmentVisualAnalysisState extends State<AssessmentVisualAnalysis> {
  final _horizontal = ScrollController();
  final _heading = GlobalKey();
  bool _followUp = false, _allSkills = false;
  String _topic = '', _search = '';
  TeachingStore get s => widget.store;
  AnalysisSnapshot get data => widget.snapshot;
  String t(String en, String ms) => s.text(en, ms);

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  void _details(ClassPupil pupil, CurriculumSkill skill, LearningCell cell) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .88,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: ListView(
            children: [
              Text(
                pupil.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                skill.label(data.exam.settings.language),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                skill.source,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 20),
              teachingSection(
                t('Recorded learning needs', 'Keperluan pembelajaran direkod'),
              ),
              if (cell.needs.isEmpty)
                Text(
                  t(
                    'No confirmed need recorded for this skill. This does not establish mastery.',
                    'Tiada keperluan disahkan bagi kemahiran ini. Ini bukan bukti penguasaan.',
                  ),
                ),
              for (final need in cell.needs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TeachingCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TeachingTag(
                          need.origin == 'scan'
                              ? t(
                                  'Teacher-reviewed scan',
                                  'Imbasan disemak guru',
                                )
                              : t('Teacher observation', 'Pemerhatian guru'),
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 8),
                        Text(need.note),
                        if (need.evidence.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(need.evidence),
                        ],
                      ],
                    ),
                  ),
                ),
              if (cell.pending.isNotEmpty) ...[
                const SizedBox(height: 8),
                teachingSection(
                  t(
                    'AI findings awaiting your decision',
                    'Dapatan AI menunggu keputusan anda',
                  ),
                ),
                for (final finding in cell.pending)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TeachingCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TeachingTag(
                            '${finding.question} · ${t('Image', 'Imej')} ${finding.page}',
                            color: AppColors.amber,
                          ),
                          const SizedBox(height: 8),
                          Text(finding.observed),
                          const SizedBox(height: 6),
                          Text(finding.interpretation),
                          if (finding.alternative.isNotEmpty)
                            Text(
                              '${t('Alternative', 'Alternatif')}: ${finding.alternative}',
                            ),
                          if (finding.check.isNotEmpty)
                            Text(
                              '${t('Suggested check', 'Semakan dicadangkan')}: ${finding.check}',
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 14),
              teachingSection(
                t('Latest target follow-up', 'Susulan sasaran terkini'),
              ),
              if (cell.followUp == null)
                Text(
                  t(
                    'No checked follow-up recorded for this teaching target.',
                    'Tiada susulan disemak direkodkan bagi sasaran pengajaran ini.',
                  ),
                ),
              if (cell.followUp case final follow?) ...[
                TeachingTag(
                  _stateLabel(cell.followUpState, s),
                  color: _stateColor(cell.followUpState),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_date(follow.check.at)} · ${follow.intervention.groupName}',
                ),
                Text(follow.intervention.pack.title),
                if (follow.check.note.isNotEmpty) Text(follow.check.note),
                const SizedBox(height: 8),
                Text(
                  t(
                    'This is a teacher judgement for the teaching target, not an automatic mastery score.',
                    'Ini pertimbangan guru bagi sasaran pengajaran, bukan skor penguasaan automatik.',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    widget.openTeaching(follow.intervention.id);
                  },
                  icon: const Icon(Icons.history),
                  label: Text(
                    t('Open teaching record', 'Buka rekod pengajaran'),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('heatmap-open-pupil'),
                onPressed: () {
                  Navigator.pop(sheetContext);
                  widget.openPupil(pupil.id);
                },
                icon: const Icon(Icons.person_outline),
                label: Text(t('Open pupil review', 'Buka semakan murid')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legend(LearningCellState state) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(_stateIcon(state), size: 17, color: _stateColor(state)),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          _stateLabel(state, s),
          style: const TextStyle(fontSize: 11),
        ),
      ),
    ],
  );

  Widget _cell(ClassPupil pupil, CurriculumSkill skill) {
    final cell = data.cell(pupil.id, skill.id);
    final state = _followUp ? cell.followUpState : cell.learningState;
    final color = _stateColor(state);
    final label = '${pupil.name}, ${skill.code}: ${_stateLabel(state, s)}';
    return SizedBox(
      width: 84,
      height: 52,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Semantics(
          label: label,
          button: true,
          child: Tooltip(
            message: label,
            child: Material(
              color: state == LearningCellState.notRecorded
                  ? AppColors.background
                  : color,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                key: ValueKey('heatmap-${pupil.id}-${skill.code}'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => _details(pupil, skill, cell),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      _stateIcon(state),
                      color: state == LearningCellState.notRecorded
                          ? AppColors.muted
                          : Colors.white,
                      size: 23,
                    ),
                    if (!_followUp &&
                        cell.needs.isNotEmpty &&
                        cell.pending.isNotEmpty)
                      const Positioned(
                        right: 3,
                        top: 3,
                        child: Icon(
                          Icons.help,
                          size: 13,
                          color: AppColors.gold,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _matrix(List<CurriculumSkill> skills) {
    final pupils = data.exam.pupils
        .where((p) => p.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    if (pupils.isEmpty) {
      return Text(
        t('No pupils match this search.', 'Tiada murid sepadan dengan carian.'),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Column(
            children: [
              SizedBox(
                height: 88,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    t('Pupil / mark', 'Murid / markah'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              for (final p in pupils)
                SizedBox(
                  height: 52,
                  child: InkWell(
                    key: ValueKey('heatmap-pupil-${p.id}'),
                    onTap: () => widget.openPupil(p.id),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              data.exam.band(p.id) == ScoreBand.notAssessed
                                  ? data.exam.result(p.id).status ==
                                            ResultStatus.absent
                                        ? t('Absent', 'Tidak hadir')
                                        : t('Unmarked', 'Belum ditanda')
                                  : '${data.exam.result(p.id).marks}/${data.exam.maximum}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        Expanded(
          child: Scrollbar(
            controller: _horizontal,
            thumbVisibility: true,
            child: SingleChildScrollView(
              key: const Key('heatmap-horizontal-scroll'),
              controller: _horizontal,
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        for (final skill in skills)
                          SizedBox(
                            width: 84,
                            height: 88,
                            child: Tooltip(
                              message: skill.label(data.exam.settings.language),
                              child: Padding(
                                padding: const EdgeInsets.all(5),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      skill.code,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.brand,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      data.exam.settings.language == 'ms'
                                          ? skill.ms
                                          : skill.en,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    for (final p in pupils)
                      Row(
                        children: [for (final skill in skills) _cell(p, skill)],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final topics = <String, String>{};
    for (final skill in curriculumSkills) {
      topics[skill.topicEn] = data.exam.settings.language == 'ms'
          ? skill.topicMs
          : skill.topicEn;
    }
    final skills = (_allSkills ? curriculumSkills : data.recordedSkills)
        .where((skill) => _topic.isEmpty || skill.topicEn == _topic)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeyedSubtree(
          key: _heading,
          child: teachingSection(
            t('Learning-needs heatmap', 'Peta haba keperluan pembelajaran'),
          ),
        ),
        Text(
          t(
            'See patterns across pupils and skills. Tap a cell for evidence or a pupil name to open their review.',
            'Lihat pola mengikut murid dan kemahiran. Ketik petak untuk bukti atau nama murid untuk semakan.',
          ),
        ),
        const SizedBox(height: 14),
        SegmentedButton<bool>(
          key: const Key('heatmap-view'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: false,
              label: Text(t('Learning needs', 'Keperluan')),
            ),
            ButtonSegment(value: true, label: Text(t('Follow-up', 'Susulan'))),
          ],
          selected: {_followUp},
          onSelectionChanged: (value) =>
              setState(() => _followUp = value.single),
        ),
        const SizedBox(height: 12),
        Text(
          _followUp
              ? t(
                  'Latest checked outcome for each teaching target. Learning needs and original marks stay unchanged.',
                  'Hasil semakan terkini bagi setiap sasaran pengajaran. Keperluan dan markah asal dikekalkan.',
                )
              : t(
                  'Red is a recorded need; amber is an AI suggestion awaiting teacher review. Grey means no evidence recorded.',
                  'Merah ialah keperluan direkod; kuning ialah cadangan AI menunggu semakan guru. Kelabu bermaksud tiada bukti direkod.',
                ),
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: ValueKey('heatmap-topic-$_topic'),
          initialValue: _topic,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t('Topic filter', 'Tapis topik'),
          ),
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(t('All topics', 'Semua topik')),
            ),
            for (final topic in topics.entries)
              DropdownMenuItem(
                value: topic.key,
                child: Text(
                  topic.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => setState(() => _topic = value ?? ''),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              key: const Key('heatmap-all-skills'),
              selected: _allSkills,
              label: Text(
                t('All 38 curriculum skills', 'Semua 38 kemahiran kurikulum'),
              ),
              onSelected: (value) => setState(() => _allSkills = value),
            ),
            Text(
              '${skills.length} ${t('skills shown', 'kemahiran dipaparkan')}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
        if (data.exam.pupils.length > 8) ...[
          const SizedBox(height: 10),
          TextField(
            decoration: InputDecoration(
              labelText: t('Find pupil', 'Cari murid'),
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _search = value),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            for (final state
                in _followUp
                    ? [
                        LearningCellState.needsSupport,
                        LearningCellState.improving,
                        LearningCellState.ready,
                        LearningCellState.notRecorded,
                      ]
                    : [
                        LearningCellState.needsSupport,
                        LearningCellState.pendingReview,
                        LearningCellState.notRecorded,
                      ])
              _legend(state),
          ],
        ),
        const SizedBox(height: 12),
        if (skills.isEmpty)
          TeachingEmpty(
            icon: Icons.grid_on,
            title: t(
              'No skill evidence in this view yet',
              'Belum ada bukti kemahiran dalam paparan ini',
            ),
            body: t(
              'Add weakness remarks or review scanned work. Overall marks cannot identify individual skills.',
              'Tambah catatan kelemahan atau semak imbasan. Markah keseluruhan tidak mengenal pasti kemahiran individu.',
            ),
          )
        else
          TeachingCard(
            padding: const EdgeInsets.all(10),
            child: _matrix(skills),
          ),
        const SizedBox(height: 8),
        Text(
          t(
            'Swipe the grid sideways for more skills. A green follow-up is a recorded teacher judgement, not proof of mastery.',
            'Leret grid ke sisi untuk kemahiran lain. Susulan hijau ialah pertimbangan guru direkod, bukan bukti penguasaan.',
          ),
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        if (data.unmappedPending > 0) ...[
          const SizedBox(height: 8),
          Text(
            t(
              'AI findings without a skill mapping: ${data.unmappedPending}. Open the pupil reviews to resolve them.',
              'Dapatan AI tanpa padanan kemahiran: ${data.unmappedPending}. Buka semakan murid untuk menyemaknya.',
            ),
            style: const TextStyle(color: AppColors.amberInk),
          ),
        ],
        const SizedBox(height: 24),
        teachingSection(t('Recorded topic patterns', 'Pola topik direkod')),
        Text(
          t(
            'Counts are unique pupils with recorded needs, not whole-class mastery rates. A pupil can appear in both counts.',
            'Bilangan ialah murid unik dengan keperluan direkod, bukan kadar penguasaan kelas. Murid boleh muncul dalam kedua-dua kiraan.',
          ),
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (data.topics.isEmpty)
          Text(
            t(
              'Record learning needs to see topic patterns.',
              'Rekod keperluan pembelajaran untuk melihat pola topik.',
            ),
          ),
        for (final topic in data.topics)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    data.exam.settings.language == 'ms'
                        ? topic.topicMs
                        : topic.topicEn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${topic.needCount}/${data.exam.pupils.length} ${t('pupils with recorded needs', 'murid dengan keperluan direkod')}',
                    style: const TextStyle(color: AppColors.dangerInk),
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: data.exam.pupils.isEmpty
                        ? 0
                        : topic.needCount / data.exam.pupils.length,
                    color: AppColors.danger,
                    backgroundColor: AppColors.background,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${t('Pupils awaiting teacher review', 'Murid menunggu semakan guru')}: ${topic.pendingCount}',
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _topic = topic.topicEn;
                          _followUp = false;
                        });
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted || _heading.currentContext == null) {
                            return;
                          }
                          Scrollable.ensureVisible(
                            _heading.currentContext!,
                            duration: const Duration(milliseconds: 250),
                          );
                        });
                      },
                      icon: const Icon(Icons.filter_alt_outlined, size: 18),
                      label: Text(
                        t('Show in heatmap', 'Papar dalam peta haba'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class AssessmentFollowUpPanel extends StatelessWidget {
  const AssessmentFollowUpPanel({
    super.key,
    required this.store,
    required this.snapshot,
    required this.openTeaching,
  });
  final TeachingStore store;
  final AnalysisSnapshot snapshot;
  final ValueChanged<String> openTeaching;
  @override
  Widget build(BuildContext context) {
    String t(String en, String ms) => store.text(en, ms);
    final plans = snapshot.linkedInterventions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        teachingSection(
          t(
            'Teaching and follow-up progress',
            'Kemajuan pengajaran dan susulan',
          ),
        ),
        Text(
          t(
            'Teaching plans linked to this assessment. Check target outcomes using the Follow-up heatmap view.',
            'Rancangan pengajaran berkaitan pentaksiran ini. Semak hasil sasaran melalui paparan peta haba Susulan.',
          ),
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        TeachingCard(
          child: Wrap(
            spacing: 22,
            runSpacing: 12,
            children: [
              for (final (value, label) in [
                (plans.length, t('Plans', 'Rancangan')),
                (
                  plans.where((p) => p.deliveredAt != null).length,
                  t('Taught', 'Telah diajar'),
                ),
                (snapshot.checkedPupils, t('Pupils checked', 'Murid disemak')),
              ])
                SizedBox(
                  width: 110,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$value',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand,
                        ),
                      ),
                      Text(
                        label,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (plans.isEmpty) ...[
          const SizedBox(height: 10),
          Text(
            t(
              'Confirm a study group, review its materials and use the pack with the group to create a teaching plan.',
              'Sahkan kumpulan belajar, semak bahan dan gunakan pek bersama kumpulan untuk mencipta rancangan pengajaran.',
            ),
          ),
        ],
        for (final plan in plans)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: TeachingCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  plan.groupName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${plan.pack.title}\n${plan.deliveredAt == null ? t('Planned', 'Dirancang') : '${t('Taught', 'Diajar')} ${_date(plan.deliveredAt!)}'}',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openTeaching(plan.id),
              ),
            ),
          ),
      ],
    );
  }
}
