import 'pack_visual.dart';
import 'class_pages.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../theme/app_theme.dart';
import '../assessment/assessment_marking_page.dart';
import '../assessment/assessment_pages.dart';
import '../assessment/assessment_models.dart';
import '../assessment/assessment_progress.dart';
import '../assessment/curriculum_catalog.dart';
import 'assignment_pages.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';
import 'pack_cycle.dart';
import 'pack_generation.dart';
import 'pack_module_form.dart';
import 'pack_module_pdf.dart';

class PackModulePage extends StatefulWidget {
  const PackModulePage({
    super.key,
    required this.store,
    required this.initialPack,
    this.assignmentId,
    this.generator,
  });
  final TeachingStore store;
  final TeachingPack initialPack;
  final String? assignmentId;
  final PackGenerator? generator;
  @override
  State<PackModulePage> createState() => _PackModulePageState();
}

class _PackModulePageState extends State<PackModulePage> {
  late TeachingPack _source = widget.initialPack;
  late String? _assignmentId = widget.assignmentId;
  String _tab = 'materials';
  bool _busy = false;
  String? _error;
  TeachingIntervention? _pending;
  TeachingIntervention? get assignment => widget.store.interventions
      .where((i) => i.id == _assignmentId)
      .firstOrNull;
  TeachingPack get pack => assignment?.pack ?? _source;
  bool get editable => assignment == null;
  String t(String en, String ms) => widget.store.text(en, ms);
  @override
  void initState() {
    super.initState();
    if (widget.assignmentId == null) {
      scheduleMicrotask(() async {
        _source = _source.copyWith(
          module: {
            ..._source.module,
            'openedAt': DateTime.now().toIso8601String(),
          },
          ready: _source.ready,
        );
        await widget.store.putPack(_source);
      });
    }
  }

  Future<void> operation(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      setState(() => _error = null);
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            'This change could not be completed. Your saved records are available. Retry when ready.',
            'Perubahan tidak dapat dilengkapkan. Rekod tersimpan tersedia. Cuba semula.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> savePack(TeachingPack value) async {
    _source = value;
    if (!await widget.store.putPack(value)) throw StateError('Save failed');
    if (mounted) setState(() {});
  }

  Future<void> review() async {
    final approved = await teachingConfirm(
      context,
      title: t('Review teaching pack', 'Semak pek pengajaran'),
      message: t(
        'Have you checked every component, the answers and alignment to the selected learning standards?',
        'Adakah semua komponen, jawapan dan penjajaran standard pembelajaran telah disemak?',
      ),
      confirmLabel: t('Mark ready', 'Tandakan sedia'),
    );
    if (approved) {
      await operation(
        () => savePack(
          pack.copyWith(
            ready: true,
            module: {
              ...pack.module,
              'reviewedAt': DateTime.now().toIso8601String(),
            },
          ),
        ),
      );
    }
  }

  Future<void> assignPack() async {
    if (!pack.ready || _busy) return;
    if (_pending == null) {
      final target = await Navigator.push<TeachingTarget>(
        context,
        MaterialPageRoute(
          builder: (_) => SelectAssignmentTargetPage(store: widget.store),
        ),
      );
      if (target == null || !mounted) return;
      final c = widget.store.classById(target.classId)!;
      final g = widget.store.groups
          .where((g) => g.id == target.groupId && g.classId == c.id)
          .firstOrNull;
      final pupils = c.pupils
          .where((p) => g == null || g.pupilIds.contains(p.id))
          .toList();
      if (pupils.isEmpty) return;
      final ok = await teachingConfirm(
        context,
        title: t('Assign reviewed pack', 'Tugaskan pek disemak'),
        message:
            '${pack.title}\n${g?.name ?? c.name} - ${pupils.length} ${t('pupils', 'murid')}',
        confirmLabel: t(
          'Assign and create assessment',
          'Tugaskan dan cipta pentaksiran',
        ),
      );
      if (!ok || !mounted) return;
      _pending = TeachingIntervention(
        id: teachingId('pack-cycle'),
        groupId: g?.id ?? '',
        groupName: g?.name ?? c.name,
        className: c.name,
        classId: c.id,
        observation: t(
          'Teaching pack learning cycle',
          'Kitaran pembelajaran pek',
        ),
        pupils: List.of(pupils),
        pack: TeachingPack.fromJson(pack.toJson()),
        createdAt: DateTime.now(),
        cycle: {'version': 1, 'mastery': <String, dynamic>{}},
      );
    }
    await operation(() async {
      final pending = _pending!;
      final exam = packAssessment(
        pending,
        'assessment',
        widget.store.classById(pending.classId!)!.settings ??
            widget.store.settings,
      );
      final saved = pending.copyWith(assessmentId: exam.id);
      if (!await widget.store.savePackCycle(saved, assessment: exam)) {
        throw StateError('Save failed');
      }
      if (mounted) {
        setState(() {
          _assignmentId = saved.id;
          _pending = null;
          _tab = 'assessment';
        });
      }
    });
  }

  Future<void> reassess() async {
    final current = assignment!;
    await operation(() async {
      final exam = packAssessment(
        current,
        'reassessment',
        widget.store.classById(current.classId!)!.settings ??
            widget.store.settings,
      );
      if (!await widget.store.savePackCycle(
        current.copyWith(cycle: {...current.cycle, 'reassessmentId': exam.id}),
        assessment: exam,
      )) {
        throw StateError('Save failed');
      }
      if (mounted) setState(() => _tab = 'assessment');
    });
  }

  void openAssessment(ClassAssessment exam) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AssessmentMarkingPage(
        store: widget.store,
        examId: exam.id,
        pupilId: exam.pupils.first.id,
      ),
    ),
  );
  Future<void> export(Map<String, dynamic> component, {bool answers = false}) =>
      operation(() async {
        await Printing.sharePdf(
          bytes: await buildPackComponentPdf(pack, component, answers: answers),
          filename:
              'teachvision_${component['key']}${answers ? '_answers' : ''}.pdf',
        );
      });
  Future<void> regenerate(String key) => operation(() async {
    TeachingTarget? target;
    final classId = pack.module['classId'] as String?;
    if (classId != null && widget.store.classById(classId) != null) {
      target = TeachingTarget(
        classId: classId,
        groupId: pack.module['groupId'] as String?,
      );
    } else {
      target = await Navigator.push<TeachingTarget>(
        context,
        MaterialPageRoute(
          builder: (_) => SelectAssignmentTargetPage(store: widget.store),
        ),
      );
      if (target == null || !mounted) return;
    }
    final request = packGenerationRequest(
      widget.store,
      target,
      pack.skillIds,
      pack.language == 'Bahasa Melayu' ? 'ms' : 'en',
      pack.module['duration'] as int,
      purpose: pack.module['purpose'] as String,
      part: key,
      previous: pack,
      sourceAssessmentId: pack.module['sourceAssessmentId'] as String?,
    );
    final draft =
        await (widget.generator?.call(request) ??
            generateTeachingPack(widget.store, request));
    final replacement = Map<String, dynamic>.from(
      (draft['components'] as List).single as Map,
    );
    final components = [
      for (final c in packComponents(pack)) c['key'] == key ? replacement : c,
    ];
    await replaceComponents(components, target: target);
  });
  Future<void> replaceComponents(
    List<Map<String, dynamic>> components, {
    TeachingTarget? target,
  }) {
    final stems = <String>{};
    for (final c in components) {
      for (final q in c['questions'] as List) {
        if (!stems.add((q['prompt'] as String).trim().toLowerCase())) {
          throw StateError(
            'Use different questions for each component and reassessment.',
          );
        }
      }
    }
    Map<String, dynamic> part(String key) =>
        components.firstWhere((c) => c['key'] == key);
    List<PracticeItem> qs(String key) => [
      for (final q in part(key)['questions'] as List)
        PracticeItem(
          q['prompt'] as String,
          q['answer'] as String,
          skillId: q['skillId'] as String,
        ),
    ];
    return savePack(
      pack.copyWith(
        ready: false,
        explanation: part('notes')['body'] as String,
        example: part('examples')['body'] as String,
        teachingNotes: part('lessonPlan')['body'] as String,
        questions: qs('practice'),
        followUp: qs('reassessment'),
        module: {
          ...pack.module,
          'components': components,
          if (target != null) 'classId': target.classId,
          if (target != null) 'groupId': target.groupId,
          'editedAt': DateTime.now().toIso8601String(),
        },
      ),
    );
  }

  Future<void> edit(Map<String, dynamic> component) async {
    final body = TextEditingController(text: component['body'] as String);
    final questions = [
      for (final q in component['questions'] as List)
        (
          TextEditingController(text: q['prompt'] as String),
          TextEditingController(text: q['answer'] as String),
        ),
    ];
    final activities = [
      for (final a in component['activities'] as List)
        (
          TextEditingController(text: '${a['minutes']}'),
          TextEditingController(text: a['title'] as String),
          TextEditingController(text: a['description'] as String),
        ),
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(t('Edit component', 'Sunting komponen')),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: body,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: t('Teaching content', 'Kandungan pengajaran'),
                ),
              ),
              for (var i = 0; i < questions.length; i++) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: questions[i].$1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: '${t('Question', 'Soalan')} ${i + 1}',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: questions[i].$2,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: t('Answer', 'Jawapan'),
                  ),
                ),
              ],
              for (final a in activities) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: a.$1,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: t('Minutes', 'Minit')),
                ),
                TextField(
                  controller: a.$2,
                  decoration: InputDecoration(
                    labelText: t('Activity', 'Aktiviti'),
                  ),
                ),
                TextField(
                  controller: a.$3,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: t('Description', 'Penerangan'),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t('Cancel', 'Batal')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t('Save', 'Simpan')),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final total = activities.fold<int>(
        0,
        (sum, a) => sum + (int.tryParse(a.$1.text) ?? 0),
      );
      if (body.text.trim().isEmpty ||
          questions.any(
            (q) => q.$1.text.trim().isEmpty || q.$2.text.trim().isEmpty,
          ) ||
          (activities.isNotEmpty &&
              (total != pack.module['duration'] ||
                  activities.any(
                    (a) =>
                        (int.tryParse(a.$1.text) ?? 0) <= 0 ||
                        a.$2.text.trim().isEmpty ||
                        a.$3.text.trim().isEmpty,
                  )))) {
        setState(
          () => _error = t(
            'Complete the content and answers. Lesson activities must match the selected teaching time.',
            'Lengkapkan kandungan dan jawapan. Aktiviti mesti sepadan dengan masa pengajaran.',
          ),
        );
      } else {
        final updated = {
          ...component,
          'body': body.text.trim(),
          'questions': [
            for (var i = 0; i < questions.length; i++)
              {
                ...(component['questions'] as List)[i] as Map,
                'prompt': questions[i].$1.text.trim(),
                'answer': questions[i].$2.text.trim(),
                'expression': '',
                'calculationChecked': false,
              },
          ],
          'activities': [
            for (final a in activities)
              {
                'minutes': int.parse(a.$1.text),
                'title': a.$2.text.trim(),
                'description': a.$3.text.trim(),
              },
          ],
        };
        await operation(
          () => replaceComponents([
            for (final c in packComponents(pack))
              c['key'] == component['key'] ? updated : c,
          ]),
        );
      }
    }
    body.dispose();
    for (final q in questions) {
      q.$1.dispose();
      q.$2.dispose();
    }
    for (final a in activities) {
      a.$1.dispose();
      a.$2.dispose();
      a.$3.dispose();
    }
  }

  Future<void> confirmMastery(ClassAssessment exam, ClassPupil pupil) async {
    final reason = TextEditingController();
    bool independent = false, resolved = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          scrollable: true,
          title: Text(
            t(
              'Confirm skill-group mastery',
              'Sahkan penguasaan kumpulan kemahiran',
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(pupil.name),
              CheckboxListTile(
                value: independent,
                onChanged: (v) => update(() => independent = v!),
                title: Text(
                  t(
                    'Essential skills demonstrated independently',
                    'Kemahiran penting ditunjukkan secara berdikari',
                  ),
                ),
              ),
              CheckboxListTile(
                value: resolved,
                onChanged: (v) => update(() => resolved = v!),
                title: Text(
                  t(
                    'No unresolved major misconception',
                    'Tiada salah faham utama belum diselesaikan',
                  ),
                ),
              ),
              TextField(
                controller: reason,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: t('Evidence and reason', 'Bukti dan sebab'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Cancel', 'Batal')),
            ),
            FilledButton(
              onPressed: independent && resolved
                  ? () => Navigator.pop(ctx, true)
                  : null,
              child: Text(t('Confirm', 'Sahkan')),
            ),
          ],
        ),
      ),
    );
    if (ok == true && reason.text.trim().isNotEmpty && mounted) {
      await operation(() async {
        if (!await recordPackMastery(
          widget.store,
          assignment!.id,
          pupil.id,
          expectedFingerprint: masteryFingerprint(exam, pupil.id),
          reason: reason.text,
          independent: independent,
          resolved: resolved,
        )) {
          throw StateError('Save failed');
        }
      });
    }
    reason.dispose();
  }

  Widget material(Map<String, dynamic> component) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TeachingCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        title: Text(component['title'] as String, style: AppType.section),
        subtitle: component['key'] == 'diagnostic'
            ? Text(
                t(
                  'Optional prior-knowledge check',
                  'Semakan pengetahuan awal pilihan',
                ),
              )
            : (component['questions'] as List).isEmpty
            ? null
            : Text(
                '${(component['questions'] as List).length} ${t('questions', 'soalan')}',
              ),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(component['body'] as String),
                if (component['visualSketch'] is String)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SelectableText(
                        component['visualSketch'] as String,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                for (final image in component['illustrations'] as List? ?? [])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.asset(
                          image['asset'] as String,
                          fit: BoxFit.contain,
                          semanticLabel: component['title'] as String,
                        ),
                        Text(
                          image['caption'] as String,
                          style: AppType.supporting,
                        ),
                      ],
                    ),
                  ),
                for (final v in component['visuals'] as List? ?? [])
                  PackVisual(visual: Map<String, dynamic>.from(v as Map)),
                for (final a in component['activities'] as List)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${a['minutes']} min - ${a['title']}'),
                    subtitle: Text(a['description'] as String),
                  ),
                for (
                  var i = 0;
                  i < (component['questions'] as List).length;
                  i++
                )
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${component['questions'][i]['prompt']} [${component['questions'][i]['marks']} marks]',
                        ),
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(t('Answer scheme', 'Skema jawapan')),
                          children: [
                            Text(component['questions'][i]['answer'] as String),
                          ],
                        ),
                        if (component['questions'][i]['calculationChecked'] ==
                            true)
                          Text(
                            t(
                              'Numerical answer checked',
                              'Jawapan berangka disemak',
                            ),
                            style: AppType.supporting,
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => export(component),
                      icon: const Icon(Icons.print_outlined),
                      label: Text(t('Print / PDF', 'Cetak / PDF')),
                    ),
                    if ((component['questions'] as List).isNotEmpty)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => export(component, answers: true),
                        child: Text(t('With answers', 'Dengan jawapan')),
                      ),
                    if (editable) ...[
                      TextButton(
                        onPressed: _busy ? null : () => edit(component),
                        child: Text(t('Edit', 'Sunting')),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => regenerate(component['key'] as String),
                        child: Text(t('Regenerate', 'Jana semula')),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  Widget assessmentSection() {
    final current = assignment;
    if (current == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t(
              'Assign the reviewed pack to create its assessment.',
              'Tugaskan pek disemak untuk mencipta pentaksiran.',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy || !pack.ready ? null : assignPack,
            icon: const Icon(Icons.send_outlined),
            label: Text(t('Assign pack', 'Tugaskan pek')),
          ),
          for (final i in widget.store.interventions.where(
            (i) => i.pack.id == pack.id,
          ))
            ListTile(
              title: Text('${i.className} - ${i.groupName}'),
              subtitle: Text('${i.pupils.length} ${t('pupils', 'murid')}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => _assignmentId = i.id),
            ),
        ],
      );
    }
    final initial = cycleAssessment(widget.store, current, initial: true),
        latest = cycleAssessment(widget.store, current);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TeachingCard(
          backgroundColor: AppColors.mint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${current.className} - ${current.groupName}',
                style: AppType.section,
              ),
              Text(
                '${current.pupils.length} ${t('assigned pupils', 'murid ditugaskan')}',
              ),
              if (current.deliveredAt == null)
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => operation(() async {
                          if (!await widget.store.savePackCycle(
                            current.copyWith(deliveredAt: DateTime.now()),
                          )) {
                            throw StateError('Save failed');
                          }
                        }),
                  child: Text(t('Record taught', 'Rekod telah diajar')),
                )
              else
                Text(t('Teaching recorded', 'Pengajaran direkod')),
            ],
          ),
        ),
        for (final exam in [
          ?initial,
          if (latest != null && latest.id != initial?.id) latest,
        ])
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exam.name, style: AppType.section),
                  Text(
                    '${exam.scoredCount}/${exam.pupils.length} ${t('marked', 'ditanda')}',
                  ),
                  LinearProgressIndicator(
                    value: AssessmentProgress(exam).fraction,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton(
                        onPressed: () => openAssessment(exam),
                        child: Text(t('Mark pupil work', 'Tanda kerja murid')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AssessmentAnalysisPage(
                              store: widget.store,
                              initialId: exam.id,
                            ),
                          ),
                        ),
                        child: Text(
                          t('Assessment analysis', 'Analisis pentaksiran'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : reassess,
          icon: const Icon(Icons.refresh),
          label: Text(
            t(
              current.cycle['reassessmentId'] == null
                  ? 'Create reassessment'
                  : 'Open reassessment',
              current.cycle['reassessmentId'] == null
                  ? 'Cipta pentaksiran semula'
                  : 'Buka pentaksiran semula',
            ),
          ),
        ),
        TextButton(
          onPressed: () => setState(() {
            _source =
                widget.store.packs
                    .where((p) => p.id == _source.id)
                    .firstOrNull ??
                _source;
            _assignmentId = null;
          }),
          child: Text(t('All pack assignments', 'Semua tugasan pek')),
        ),
      ],
    );
  }

  String scoreLabel(ClassAssessment? exam, String pupilId) {
    final score = packPercent(exam, pupilId);
    return score == null
        ? t('Not assessed', 'Belum ditaksir')
        : '${score.toStringAsFixed(1)}%';
  }

  String learningLabel(String state) => switch (state) {
    'Mastered' => t('Mastered', 'Dikuasai'),
    'Developing' => t('Developing', 'Sedang berkembang'),
    'Needs support' => t('Needs support', 'Perlu sokongan'),
    'Mastery check' => t('Mastery check', 'Semakan penguasaan'),
    'Review work' => t('Review work', 'Semak kerja'),
    _ => t('Not assessed', 'Belum ditaksir'),
  };
  Color learningColor(String state) => switch (state) {
    'Mastered' => AppColors.tealInk,
    'Needs support' => AppColors.dangerInk,
    'Not assessed' => AppColors.body,
    _ => AppColors.amberInk,
  };
  Widget progress() {
    final current = assignment;
    if (current == null) {
      return Text(
        t(
          'Choose an assignment in Assessment to view pupil progress.',
          'Pilih tugasan dalam Pentaksiran untuk melihat kemajuan murid.',
        ),
      );
    }
    final initial = cycleAssessment(widget.store, current, initial: true),
        latest = cycleAssessment(widget.store, current);
    final mastered = current.pupils
        .where((p) => masteryConfirmed(current, latest, p.id))
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$mastered/${current.pupils.length} ${t('mastery confirmed', 'penguasaan disahkan')}',
          style: AppType.section,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: current.pupils.isEmpty ? 0 : mastered / current.pupils.length,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final state in [
              'Mastered',
              'Developing',
              'Needs support',
              'Mastery check',
              'Review work',
              'Not assessed',
            ])
              TeachingStatus(
                '${current.pupils.where((p) => packLearningState(current, latest, p.id) == state).length} - ${learningLabel(state)}',
                color: learningColor(state),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          t(
            'Pack guide: below 50% needs support; 50-79% developing; 80% or above needs a teacher mastery check. TP is recorded in marking.',
            'Panduan pek: bawah 50% perlu sokongan; 50-79% sedang berkembang; 80% ke atas perlu semakan penguasaan guru. TP direkod semasa penandaan.',
          ),
          style: AppType.supporting,
        ),
        for (final p in current.pupils)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: AppType.section),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      Text(
                        '${t('Initial', 'Awal')}: ${scoreLabel(initial, p.id)}',
                      ),
                      Text(
                        '${t('Latest', 'Terkini')}: ${scoreLabel(latest, p.id)}',
                      ),
                    ],
                  ),
                  TeachingStatus(
                    learningLabel(packLearningState(current, latest, p.id)),
                    color: learningColor(
                      packLearningState(current, latest, p.id),
                    ),
                  ),
                  if (latest != null) ...[
                    for (final n in latest.result(p.id).needs)
                      Text(
                        '${curriculumSkill(n.skillId)?.label(widget.store.settings.language) ?? n.skillId}: ${n.note}',
                      ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AssessmentMarkingPage(
                            store: widget.store,
                            examId: latest.id,
                            pupilId: p.id,
                          ),
                        ),
                      ),
                      child: Text(t('Open pupil evidence', 'Buka bukti murid')),
                    ),
                    if ((packPercent(latest, p.id) ?? 0) >= 80 &&
                        !needsTeacherReview(latest, p.id) &&
                        !masteryConfirmed(current, latest, p.id))
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => confirmMastery(latest, p),
                          child: Text(
                            t('Confirm mastery', 'Sahkan penguasaan'),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> prepareIntervention(
    TeachingIntervention current,
    ClassAssessment exam,
    MapEntry<String, Set<String>> need, {
    String purpose = 'intervention',
  }) async {
    final group = await Navigator.push<TeachingGroup>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupFormPage(
          store: widget.store,
          classId: current.classId!,
          initial: TeachingGroup(
            id: teachingId('pack-support'),
            classId: current.classId!,
            name: curriculumSkill(
              need.key,
            )!.label(widget.store.settings.language),
            pupilIds: need.value.toList(),
            observation: t(
              'Recorded need from the pack assessment. Review members before assigning support.',
              'Keperluan direkod daripada pentaksiran pek. Semak ahli sebelum menugaskan sokongan.',
            ),
            skillId: need.key,
            assessmentId: exam.id,
          ),
        ),
      ),
    );
    if (group == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PackModuleForm(
          store: widget.store,
          initialTarget: TeachingTarget(
            classId: current.classId!,
            groupId: group.id,
          ),
          initialSkills: purpose == 'enrichment' ? pack.skillIds : [need.key],
          parent: pack,
          sourceAssessmentId: exam.id,
          purpose: purpose,
        ),
      ),
    );
  }

  Widget support() {
    final current = assignment;
    if (current == null && pack.module['supportGuide'] is String) {
      return TeachingCard(
        backgroundColor: AppColors.mint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            teachingSection(
              t(
                'Teaching support and extension',
                'Sokongan pengajaran dan pengayaan',
              ),
            ),
            Text(pack.module['supportGuide'] as String),
            const SizedBox(height: 12),
            Text(
              t(
                'Assign this pack to record pupil evidence and plan targeted follow-up.',
                'Tugaskan pek ini untuk merekod bukti murid dan merancang susulan.',
              ),
            ),
          ],
        ),
      );
    }
    if (current == null) {
      return Text(
        t(
          'Choose an assignment in Assessment to plan targeted support.',
          'Pilih tugasan dalam Pentaksiran untuk merancang sokongan bersasar.',
        ),
      );
    }
    final latest = cycleAssessment(widget.store, current);
    final initial = cycleAssessment(widget.store, current, initial: true);
    final exam = latest != null && latest.scoredCount > 0 ? latest : initial;
    if (exam == null) return const SizedBox.shrink();
    final enriched = current.pupils
        .where((p) => masteryConfirmed(current, exam, p.id))
        .map((p) => p.id)
        .toSet();
    final needs = <String, Set<String>>{};
    for (final p in current.pupils) {
      final r = exam.result(p.id);
      if (needsTeacherReview(exam, p.id)) continue;
      for (final n in r.needs) {
        if (n.origin == 'scan' &&
            (r.stage != ScanStage.reviewed || r.reviewedAt == null)) {
          continue;
        }
        if (pack.skillIds.contains(n.skillId)) {
          needs.putIfAbsent(n.skillId, () => {}).add(p.id);
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pack.module['supportGuide'] is String)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TeachingCard(
              backgroundColor: AppColors.mint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t(
                      'Teaching support and extension',
                      'Sokongan pengajaran dan pengayaan',
                    ),
                    style: AppType.section,
                  ),
                  const SizedBox(height: 8),
                  Text(pack.module['supportGuide'] as String),
                ],
              ),
            ),
          ),
        teachingSection(
          t(
            'Target the recorded learning gaps',
            'Sasarkan jurang pembelajaran direkod',
          ),
        ),
        if (needs.isEmpty)
          Text(
            t(
              'Review pupil work and record skill needs before generating targeted intervention.',
              'Semak kerja murid dan rekod keperluan kemahiran sebelum menjana intervensi bersasar.',
            ),
          ),
        for (final e in needs.entries)
          TeachingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  curriculumSkill(e.key)!.label(widget.store.settings.language),
                  style: AppType.section,
                ),
                Text(
                  current.pupils
                      .where((p) => e.value.contains(p.id))
                      .map((p) => p.name)
                      .join(', '),
                ),
                Text(
                  e.value.length > 1
                      ? t(
                          'These pupils share a recorded skill need. Consider a temporary study group.',
                          'Murid berkongsi keperluan kemahiran. Pertimbangkan kumpulan sementara.',
                        )
                      : t(
                          'Use individual support for this recorded need.',
                          'Gunakan sokongan individu bagi keperluan ini.',
                        ),
                ),
                for (final note
                    in current.pupils
                        .where((p) => e.value.contains(p.id))
                        .expand(
                          (p) => exam
                              .result(p.id)
                              .needs
                              .where((n) => n.skillId == e.key)
                              .map((n) => n.note),
                        )
                        .toSet()
                        .take(3))
                  Text(note, style: AppType.supporting),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => prepareIntervention(current, exam, e),
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(
                    t('Generate intervention pack', 'Jana pek intervensi'),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (enriched.isNotEmpty)
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => prepareIntervention(
                    current,
                    exam,
                    MapEntry(pack.skillIds.first, enriched),
                    purpose: 'enrichment',
                  ),
            child: Text(t('Generate enrichment pack', 'Jana pek pengayaan')),
          ),
        const SizedBox(height: 12),
        for (final child in widget.store.packs.where(
          (p) => p.module['parentPackId'] == pack.id,
        ))
          ListTile(
            title: Text(child.title),
            subtitle: Text(child.module['purpose'] as String),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PackModulePage(store: widget.store, initialPack: child),
              ),
            ),
          ),
        OutlinedButton.icon(
          onPressed: _busy ? null : reassess,
          icon: const Icon(Icons.refresh),
          label: Text(
            t('Reassess these skills', 'Taksir semula kemahiran ini'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: Text(t('Teaching pack', 'Pek pengajaran'))),
      body: TeachingPageBody(
        title: pack.title,
        subtitle: 'Year 6 Mathematics | ${pack.language}',
        children: [
          TeachingCard(
            backgroundColor: AppColors.mint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (pack.module['origin'] == 'authored-year6-library') ...[
                  Text(
                    t(
                      'From the Year 6 teaching library',
                      'Daripada koleksi pengajaran Tahun 6',
                    ),
                    style: AppType.section,
                  ),
                  Text(
                    pack.module['languageNote'] as String,
                    style: AppType.supporting,
                  ),
                  const SizedBox(height: 8),
                ],
                TeachingStatus(
                  pack.ready
                      ? t('Reviewed and ready', 'Disemak dan sedia')
                      : t(
                          'Draft - teacher review needed',
                          'Draf - perlu semakan guru',
                        ),
                  color: pack.ready ? AppColors.tealInk : AppColors.amberInk,
                ),
                Text('${pack.module['duration']} min'),
                for (final skill in pack.skillIds)
                  Text(
                    curriculumSkill(
                      skill,
                    )!.label(widget.store.settings.language),
                    style: AppType.supporting,
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (editable && !pack.ready)
                      OutlinedButton(
                        onPressed: _busy ? null : review,
                        child: Text(
                          t(
                            'Review and mark ready',
                            'Semak dan tandakan sedia',
                          ),
                        ),
                      ),
                    if (editable && pack.ready)
                      FilledButton.icon(
                        onPressed: _busy || !pack.ready ? null : assignPack,
                        icon: const Icon(Icons.send_outlined),
                        label: Text(t('Assign pack', 'Tugaskan pek')),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (pack.module['preparation'] != null)
            ExpansionTile(
              title: Text(
                t('Preparation and source scope', 'Persediaan dan skop sumber'),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(pack.module['preparation'] as String),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tab in [
                ('materials', t('Teaching materials', 'Bahan pengajaran')),
                ('assessment', t('Assessment', 'Pentaksiran')),
                ('progress', t('Pupil progress', 'Kemajuan murid')),
                ('support', t('Intervention', 'Intervensi')),
              ])
                ChoiceChip(
                  selected: _tab == tab.$1,
                  label: Text(tab.$2),
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _tab = tab.$1),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_busy) ...[
            const LinearProgressIndicator(),
            Text(
              t(
                'Working... Your saved records are available.',
                'Sedang diproses... Rekod tersimpan tersedia.',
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
          if (_tab == 'materials') ...packComponents(pack).map(material),
          if (_tab == 'assessment') assessmentSection(),
          if (_tab == 'progress') progress(),
          if (_tab == 'support') support(),
        ],
      ),
    ),
  );
}
