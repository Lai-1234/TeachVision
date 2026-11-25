import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'analysis_snapshot.dart';
import 'assessment_models.dart';
import 'assessment_pages.dart';
import 'curriculum_catalog.dart';
import 'scoped_analysis.dart';

class OverviewEvidence {
  const OverviewEvidence(this.exam, this.pupil, this.skill, this.cell);
  final ClassAssessment exam;
  final ClassPupil pupil;
  final CurriculumSkill skill;
  final LearningCell cell;
}

/// Keeps learning evidence separate from dated follow-up observations.
/// A later assessment without a recorded finding never fabricates mastery.
class OverviewEvidenceMap {
  OverviewEvidenceMap(ScopedAnalysis data, TeachingStore store) {
    for (final exam in data.exams) {
      final snapshot = AnalysisSnapshot(
        exam: exam,
        groups: store.groups,
        interventions: store.interventions,
      );
      for (final p in exam.pupils.where((p) => data.roster.containsKey(p.id))) {
        for (final skill in snapshot.recordedSkills) {
          final cell = snapshot.cell(p.id, skill.id), key = (p.id, skill.id);
          final entry = OverviewEvidence(exam, p, skill, cell);
          if (cell.needs.isNotEmpty || cell.pending.isNotEmpty) {
            learning[key] = entry;
          }
          if (cell.followUp != null &&
              (followUp[key]?.cell.followUp == null ||
                  cell.followUp!.check.at.isAfter(
                    followUp[key]!.cell.followUp!.check.at,
                  ))) {
            followUp[key] = entry;
          }
        }
      }
    }
  }
  final learning = <(String, String), OverviewEvidence>{};
  final followUp = <(String, String), OverviewEvidence>{};
}

class OverviewLearningHeatmap extends StatefulWidget {
  const OverviewLearningHeatmap({
    super.key,
    required this.store,
    required this.data,
  });
  final TeachingStore store;
  final ScopedAnalysis data;
  @override
  State<OverviewLearningHeatmap> createState() =>
      _OverviewLearningHeatmapState();
}

class _OverviewLearningHeatmapState extends State<OverviewLearningHeatmap> {
  bool _followUp = false;
  String _topic = '';
  String t(String en, String ms) => widget.store.text(en, ms);
  LearningCellState state(List<OverviewEvidence> entries) {
    final states = entries
        .map((e) => _followUp ? e.cell.followUpState : e.cell.learningState)
        .toSet();
    for (final candidate in [
      LearningCellState.needsSupport,
      LearningCellState.pendingReview,
      LearningCellState.improving,
      LearningCellState.ready,
    ]) {
      if (states.contains(candidate)) return candidate;
    }
    return LearningCellState.notRecorded;
  }

  String label(LearningCellState state) => switch (state) {
    LearningCellState.notRecorded => t('No record', 'Tiada rekod'),
    LearningCellState.pendingReview => t('Review pending', 'Menunggu semakan'),
    LearningCellState.needsSupport => t('Needs support', 'Perlu sokongan'),
    LearningCellState.improving => t('Improving', 'Bertambah baik'),
    LearningCellState.ready => t(
      'Ready for next step',
      'Sedia ke langkah seterusnya',
    ),
  };
  Color color(LearningCellState state) => switch (state) {
    LearningCellState.needsSupport => AppColors.dangerInk,
    LearningCellState.pendingReview => AppColors.amberInk,
    LearningCellState.improving || LearningCellState.ready => AppColors.tealInk,
    _ => AppColors.muted,
  };
  String symbol(LearningCellState state) => switch (state) {
    LearningCellState.needsSupport => '!',
    LearningCellState.pendingReview => '?',
    LearningCellState.improving => '↑',
    LearningCellState.ready => '✓',
    _ => '—',
  };
  void details(String pupil, String heading, List<OverviewEvidence> entries) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => FractionallySizedBox(
        heightFactor: .8,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ListView(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      pupil,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: t('Close', 'Tutup'),
                    onPressed: () => Navigator.pop(sheet),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(heading, style: const TextStyle(color: AppColors.muted)),
              for (final e in entries)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: TeachingCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.skill.label(widget.store.settings.language),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          e.exam.name,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        Text(
                          label(
                            _followUp
                                ? e.cell.followUpState
                                : e.cell.learningState,
                          ),
                          style: TextStyle(
                            color: color(
                              _followUp
                                  ? e.cell.followUpState
                                  : e.cell.learningState,
                            ),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (_followUp && e.cell.followUp != null) ...[
                          Text(teachingDateTime(e.cell.followUp!.check.at)),
                          if (e.cell.followUp!.check.note.isNotEmpty)
                            Text(e.cell.followUp!.check.note),
                        ] else ...[
                          for (final n in e.cell.needs) Text(n.note),
                          for (final f in e.cell.pending)
                            Text(f.interpretation),
                        ],
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: () {
                            Navigator.pop(sheet);
                            assessmentPush(
                              context,
                              AssessmentAnalysisPage(
                                store: widget.store,
                                initialId: e.exam.id,
                                pupilIds: widget.data.roster.keys.toSet(),
                              ),
                            );
                          },
                          child: Text(
                            t(
                              'Open assessment analysis',
                              'Buka analisis pentaksiran',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topics = curriculumSkills.map((s) => s.topicEn).toSet().toList();
    final map = OverviewEvidenceMap(widget.data, widget.store);
    final records = (_followUp ? map.followUp : map.learning).values.toList();
    // All-topics mode uses topic columns; selecting a topic reveals its standards.
    final columns = _topic.isEmpty
        ? [
            for (var i = 0; i < topics.length; i++)
              (
                '${i + 1}',
                topics[i],
                curriculumSkills
                    .where((s) => s.topicEn == topics[i])
                    .map((s) => s.id)
                    .toSet(),
              ),
          ]
        : [
            for (final s in curriculumSkills.where((s) => s.topicEn == _topic))
              (s.code, s.label(widget.store.settings.language), {s.id}),
          ];
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final nameWidth = narrow ? 100.0 : 150.0, cellWidth = narrow ? 60.0 : 68.0;
    final pupils = widget.data.roster.values.toList();
    final rowCount = pupils.isEmpty ? 4 : pupils.length;
    Widget box(
      String text, {
      double? width,
      Color? ink,
      Color? background,
      bool bold = false,
      bool checked = false,
    }) => Container(
      width: width ?? cellWidth,
      height: 42,
      margin: const EdgeInsets.all(3),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: background ?? AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(7),
      ),
      child: checked
          ? Icon(Icons.check, size: 18, color: ink)
          : Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: ink ?? AppColors.ink,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
    );
    return TeachingCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          teachingSection(
            t('Pupil learning heatmap', 'Peta haba pembelajaran murid'),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('overview-learning-view'),
                selected: !_followUp,
                label: Text(t('Learning needs', 'Keperluan pembelajaran')),
                onSelected: (_) => setState(() => _followUp = false),
              ),
              ChoiceChip(
                key: const Key('overview-followup-view'),
                selected: _followUp,
                label: Text(t('Follow-up', 'Susulan')),
                onSelected: (_) => setState(() => _followUp = true),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const Key('overview-heatmap-topic'),
            initialValue: _topic,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: t(
                'Topic / learning standards',
                'Topik / standard pembelajaran',
              ),
            ),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(t('All topics', 'Semua topik')),
              ),
              for (final topic in topics)
                DropdownMenuItem(
                  value: topic,
                  child: Text(
                    widget.store.settings.language == 'ms'
                        ? curriculumSkills
                              .firstWhere((s) => s.topicEn == topic)
                              .topicMs
                        : topic,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _topic = v!),
          ),
          const SizedBox(height: 16),
          Text(
            t(
              'Latest recorded evidence per pupil and skill. Grey means no record; it does not mean mastery. Tap a coloured cell for its evidence.',
              'Bukti terkini direkod bagi setiap murid dan kemahiran. Kelabu bermaksud tiada rekod, bukan penguasaan. Tekan sel berwarna untuk bukti.',
            ),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            key: const Key('overview-heatmap-scroll'),
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: nameWidth + 6 + columns.length * (cellWidth + 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      box(t('Pupil', 'Murid'), width: nameWidth, bold: true),
                      for (final c in columns)
                        Tooltip(message: c.$2, child: box(c.$1, bold: true)),
                    ],
                  ),
                  SizedBox(
                    height: math.min(rowCount * 48.0, 288),
                    child: ListView.builder(
                      key: const Key('overview-heatmap-rows'),
                      primary: false,
                      itemCount: rowCount,
                      itemBuilder: (context, i) {
                        final p = pupils.isEmpty ? null : pupils[i];
                        return Row(
                          children: [
                            Tooltip(
                              message: p?.name ?? '—',
                              child: box(
                                p?.name ?? '—',
                                width: nameWidth,
                                bold: true,
                                background: AppColors.surface,
                              ),
                            ),
                            for (final c in columns)
                              Builder(
                                builder: (context) {
                                  final entries = p == null
                                      ? <OverviewEvidence>[]
                                      : records
                                            .where(
                                              (e) =>
                                                  e.pupil.id == p.id &&
                                                  c.$3.contains(e.skill.id),
                                            )
                                            .toList();
                                  final value = state(entries);
                                  return Semantics(
                                    label:
                                        '${p?.name ?? '—'}, ${c.$2}: ${label(value)}',
                                    child: Tooltip(
                                      message: label(value),
                                      child: InkWell(
                                        key: ValueKey(
                                          'overview-cell-${p?.id ?? 'empty-$i'}-${c.$1}',
                                        ),
                                        onTap: entries.isEmpty
                                            ? null
                                            : () => details(
                                                p!.name,
                                                c.$2,
                                                entries,
                                              ),
                                        child: box(
                                          '${symbol(value)}${entries.length > 1 ? ' ${entries.length}' : ''}',
                                          checked:
                                              value == LearningCellState.ready,
                                          ink: color(value),
                                          background:
                                              value ==
                                                  LearningCellState.notRecorded
                                              ? AppColors.border.withValues(
                                                  alpha: .55,
                                                )
                                              : color(
                                                  value,
                                                ).withValues(alpha: .12),
                                          bold: true,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              for (final value in [
                LearningCellState.notRecorded,
                LearningCellState.needsSupport,
                if (_followUp) ...[
                  LearningCellState.improving,
                  LearningCellState.ready,
                ] else
                  LearningCellState.pendingReview,
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (value == LearningCellState.ready)
                      Icon(Icons.check, size: 14, color: color(value))
                    else
                      Text(
                        symbol(value),
                        style: TextStyle(fontSize: 11, color: color(value)),
                      ),
                    const SizedBox(width: 4),
                    Text(
                      label(value),
                      style: TextStyle(fontSize: 11, color: color(value)),
                    ),
                  ],
                ),
            ],
          ),
          if (_topic.isEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (var i = 0; i < topics.length; i++)
                  Text(
                    '${i + 1}. ${widget.store.settings.language == 'ms' ? curriculumSkills.firstWhere((s) => s.topicEn == topics[i]).topicMs : topics[i]}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
