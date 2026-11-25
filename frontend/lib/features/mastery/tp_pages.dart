import 'package:flutter/material.dart';
import '../assessment/curriculum_catalog.dart';
import '../assessment/evidence_repository.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'tp_curriculum.dart';
import 'tp_evidence.dart';
import 'tp_models.dart';
import 'tp_widgets.dart';

class TpClassPanel extends StatelessWidget {
  const TpClassPanel({
    super.key,
    required this.store,
    required this.classId,
    this.pupilIds,
    this.showAcrossAssessments = false,
  });
  final TeachingStore store;
  final String classId;
  final Set<String>? pupilIds;
  final bool showAcrossAssessments;
  @override
  Widget build(BuildContext context) {
    final classroom = store.classById(classId);
    if (classroom == null) return const SizedBox.shrink();
    final language = store.settings.language;
    return TeachingCard(
      child: ExpansionTile(
        key: ValueKey('tp-class-$classId'),
        tilePadding: EdgeInsets.zero,
        title: Text(store.text('Teacher-recorded TP', 'TP direkod guru')),
        subtitle: Text(
          '${classroom.name} · ${store.text('Separate from marks and learning needs', 'Berasingan daripada markah dan keperluan pembelajaran')}',
        ),
        children: [
          if (showAcrossAssessments)
            Text(
              store.text(
                'Latest TP judgements across assessments for these pupils; not TP for this assessment or an average.',
                'Pertimbangan TP terkini merentas pentaksiran bagi murid ini; bukan TP pentaksiran ini atau purata.',
              ),
            ),
          for (final pupil in classroom.pupils.where(
            (p) => pupilIds?.contains(p.id) ?? true,
          ))
            ListTile(
              key: ValueKey('tp-pupil-${pupil.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(pupil.name),
              subtitle: Text(_summary(store, classId, pupil.id, language)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TpPupilPage(
                    store: store,
                    classId: classId,
                    pupilId: pupil.id,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _summary(
    TeachingStore store,
    String classId,
    String pupilId,
    String language,
  ) {
    final records = store.latestTp(classId, pupilId);
    final overall = records
        .where((j) => j.scope == TpScope.overall)
        .firstOrNull;
    return [
      '${store.text('Overall mathematics', 'Matematik keseluruhan')}: ${overall == null ? store.text('No judgement recorded', 'Belum ada pertimbangan direkod') : tpLevelLabel(overall.level, language)}',
      if (overall != null)
        '${overall.teacherName} · ${teachingDateTime(overall.at)}',
      for (final j in records.where((j) => j.scope == TpScope.topic))
        '${tpScopeLabel(j.topicCode, j.skillIds, language)}: ${tpLevelLabel(j.level, language)} · ${teachingDateTime(j.at)}',
    ].join('\n');
  }
}

class TpPupilPage extends StatelessWidget {
  const TpPupilPage({
    super.key,
    required this.store,
    required this.classId,
    required this.pupilId,
  });
  final TeachingStore store;
  final String classId, pupilId;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final pupil = store
          .classById(classId)!
          .pupils
          .firstWhere((p) => p.id == pupilId);
      final latest = store.latestTp(classId, pupilId);
      final history = store.tpHistory(classId, pupilId);
      return Scaffold(
        appBar: AppBar(title: Text('${pupil.name} · TP')),
        body: TeachingPageBody(
          title: store.text('Teacher TP records', 'Rekod TP guru'),
          subtitle: pupil.name,
          children: [
            TpInformation(language: store.settings.language),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('record-tp'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TpReviewPage(
                    store: store,
                    classId: classId,
                    pupilId: pupilId,
                  ),
                ),
              ),
              icon: const Icon(Icons.rate_review_outlined),
              label: Text(
                store.text('Review and record TP', 'Semak dan rekod TP'),
              ),
            ),
            const SizedBox(height: 20),
            teachingSection(
              store.text(
                'Latest judgement for each scope',
                'Pertimbangan terkini bagi setiap skop',
              ),
            ),
            if (latest.isEmpty)
              Text(
                store.text(
                  'No judgement recorded',
                  'Belum ada pertimbangan direkod',
                ),
              ),
            for (final record in latest)
              _TpRecordCard(store: store, record: record),
            const SizedBox(height: 20),
            ExpansionTile(
              key: const Key('tp-history'),
              tilePadding: EdgeInsets.zero,
              title: Text(
                '${store.text('Judgement history', 'Sejarah pertimbangan')} (${history.length})',
              ),
              children: [
                for (final record in history)
                  _TpRecordCard(store: store, record: record),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _TpRecordCard extends StatelessWidget {
  const _TpRecordCard({required this.store, required this.record});
  final TeachingStore store;
  final TpJudgement record;
  @override
  Widget build(BuildContext context) {
    final language = store.settings.language;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TeachingCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TeachingTag(tpLevelLabel(record.level, language)),
            const SizedBox(height: 10),
            Text(
              tpScopeLabel(record.topicCode, record.skillIds, language),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text('${record.teacherName} · ${teachingDateTime(record.at)}'),
            if (record.previousId != null)
              Text(
                store.text(
                  'Reconsidered judgement; previous record retained',
                  'Pertimbangan disemak semula; rekod terdahulu dikekalkan',
                ),
              ),
            const SizedBox(height: 8),
            Text(record.reason),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                store.text(
                  'Descriptor and supporting evidence',
                  'Deskriptor dan bukti sokongan',
                ),
              ),
              children: [
                if (record.descriptor.isNotEmpty) Text(record.descriptor),
                Text(record.curriculumReference),
                for (final evidence in record.evidence)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(evidence.description),
                    subtitle: Text(
                      '${_kindLabel(evidence.kind, language)} · ${teachingDateTime(evidence.at)}',
                    ),
                    trailing: evidence.attachmentIds.isEmpty
                        ? null
                        : IconButton(
                            tooltip: store.text(
                              'View saved work',
                              'Lihat kerja tersimpan',
                            ),
                            icon: const Icon(Icons.image_outlined),
                            onPressed: () => _viewFiles(
                              context,
                              store,
                              evidence.attachmentIds,
                            ),
                          ),
                  ),
                if (record.evidence.isEmpty)
                  Text(
                    store.text(
                      'No evidence selected; TP not yet determined.',
                      'Tiada bukti dipilih; TP belum ditentukan.',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _kindLabel(TpEvidenceKind kind, String language) => language != 'ms'
    ? switch (kind) {
        TpEvidenceKind.written => 'Written work',
        TpEvidenceKind.observation => 'Teacher observation',
        TpEvidenceKind.oral => 'Oral response',
        TpEvidenceKind.followUp => 'Follow-up',
        TpEvidenceKind.project => 'Project',
      }
    : switch (kind) {
        TpEvidenceKind.written => 'Kerja bertulis',
        TpEvidenceKind.observation => 'Pemerhatian guru',
        TpEvidenceKind.oral => 'Respons lisan',
        TpEvidenceKind.followUp => 'Susulan',
        TpEvidenceKind.project => 'Projek',
      };

Future<void> _viewFiles(
  BuildContext context,
  TeachingStore store,
  List<String> ids,
) async {
  final repository = createEvidenceRepository();
  for (final id in ids) {
    final bytes = await repository.get(store.scope, id);
    if (!context.mounted) return;
    if (bytes == null) {
      teachingMessage(
        context,
        store.text(
          'Saved work is unavailable on this device.',
          'Kerja tersimpan tiada pada peranti ini.',
        ),
      );
      continue;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(
                  bytes,
                  errorBuilder: (_, _, _) => const Text('Image unavailable'),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(store.text('Close', 'Tutup')),
            ),
          ],
        ),
      ),
    );
  }
}

class TpReviewPage extends StatefulWidget {
  const TpReviewPage({
    super.key,
    required this.store,
    required this.classId,
    required this.pupilId,
    this.initialSkillIds = const [],
  });
  final TeachingStore store;
  final String classId, pupilId;
  final List<String> initialSkillIds;
  @override
  State<TpReviewPage> createState() => _TpReviewPageState();
}

class _TpReviewPageState extends State<TpReviewPage> {
  TpScope _scope = TpScope.topic;
  String _topicCode = '1';
  List<String> _skills = [];
  int? _level;
  final _reason = TextEditingController(),
      _descriptor = TextEditingController(),
      _teacher = TextEditingController(),
      _reference = TextEditingController(),
      _observation = TextEditingController();
  final _selectedEvidence = <String>{};
  final _addedEvidence = <TpEvidence>[];
  TpEvidenceKind _kind = TpEvidenceKind.observation;
  DateTime _evidenceDate = DateTime.now();
  bool _reviewed = false, _busy = false;
  bool _topicChosen = true;
  String? _error;
  String t(String en, String ms) => widget.store.text(en, ms);
  String get language => widget.store.settings.language;
  @override
  void initState() {
    super.initState();
    final first = widget.initialSkillIds
        .map(curriculumSkill)
        .whereType<CurriculumSkill>()
        .firstOrNull;
    _topicCode = first?.code.split('.').first ?? '1';
    _topicChosen =
        widget.initialSkillIds
            .map(curriculumSkill)
            .whereType<CurriculumSkill>()
            .map((s) => s.code.split('.').first)
            .toSet()
            .length <=
        1;
    _skills = (_topicChosen ? widget.initialSkillIds : <String>[])
        .where((id) => tpTopic(_topicCode)!.skills.any((s) => s.id == id))
        .toList();
    _teacher.text = widget.store.currentTeacherName.isNotEmpty
        ? widget.store.currentTeacherName
        : widget.store.teacherProfile?.name ?? '';
    _reference.text = tpTopic(_topicCode)!.reference;
  }

  @override
  void dispose() {
    for (final controller in [
      _reason,
      _descriptor,
      _teacher,
      _reference,
      _observation,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _resetScope() {
    _level = null;
    _reviewed = false;
    _descriptor.clear();
    _reference.text = _scope == TpScope.overall
        ? overallTpReference
        : tpTopic(_topicCode)!.reference;
    // Evidence must be explicitly reconsidered for the changed scope.
    _selectedEvidence.clear();
  }

  void _addObservation() {
    if (_observation.text.trim().isEmpty) {
      setState(
        () => _error = t(
          'Describe the actual evidence first.',
          'Huraikan bukti sebenar dahulu.',
        ),
      );
      return;
    }
    final evidence = TpEvidence(
      id: teachingId('tpEvidence'),
      kind: _kind,
      description: _observation.text.trim(),
      at: _evidenceDate,
    );
    setState(() {
      _addedEvidence.add(evidence);
      _selectedEvidence.add(evidence.id);
      _observation.clear();
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_observation.text.trim().isNotEmpty) {
      setState(
        () => _error = t(
          'Add the evidence note before saving.',
          'Tambah catatan bukti sebelum menyimpan.',
        ),
      );
      return;
    }
    final options = [
      ...tpEvidenceOptions(widget.store, widget.classId, widget.pupilId),
      ..._addedEvidence,
    ];
    final evidence = options
        .where((e) => _selectedEvidence.contains(e.id))
        .toList();
    if ((_scope == TpScope.topic && !_topicChosen) ||
        _teacher.text.trim().isEmpty ||
        _reason.text.trim().isEmpty ||
        _reference.text.trim().isEmpty ||
        (_level != null &&
            (_descriptor.text.trim().isEmpty ||
                !_reviewed ||
                evidence.isEmpty))) {
      setState(
        () => _error = t(
          'Enter the teacher, reason and reference. For TP1–TP6, review the descriptor, select supporting evidence and confirm your judgement.',
          'Masukkan guru, sebab dan rujukan. Bagi TP1–TP6, semak deskriptor, pilih bukti sokongan dan sahkan pertimbangan.',
        ),
      );
      return;
    }
    final confirmed = await teachingConfirm(
      context,
      title: t('Save teacher TP judgement?', 'Simpan pertimbangan TP guru?'),
      message:
          '${tpScopeLabel(_scope == TpScope.overall ? null : _topicCode, _scope == TpScope.overall ? [] : _skills, language)}\n${tpLevelLabel(_level, language)}\n${t('Earlier judgements and original marks will be preserved.', 'Pertimbangan terdahulu dan markah asal dikekalkan.')}',
      confirmLabel: t('Save judgement', 'Simpan pertimbangan'),
      cancelLabel: t('Cancel', 'Batal'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final saved = await widget.store.recordTp(
        classId: widget.classId,
        pupilId: widget.pupilId,
        tpScope: _scope,
        topicCode: _scope == TpScope.overall ? null : _topicCode,
        skillIds: _scope == TpScope.overall ? [] : _skills,
        level: _level,
        descriptor: _descriptor.text,
        curriculumReference: _reference.text,
        reason: _reason.text,
        teacherName: _teacher.text,
        learningReviewed: _reviewed,
        evidence: evidence,
      );
      if (!mounted) return;
      if (saved) {
        Navigator.pop(context);
      } else {
        setState(
          () => _error =
              widget.store.saveError ??
              t('Retry saving.', 'Cuba simpan semula.'),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pupil = widget.store
        .classById(widget.classId)!
        .pupils
        .firstWhere((p) => p.id == widget.pupilId);
    final topic = tpTopic(_topicCode)!;
    final options = [
      ...tpEvidenceOptions(widget.store, widget.classId, widget.pupilId),
      ..._addedEvidence,
    ];
    final previous = widget.store.latestTp(widget.classId, widget.pupilId);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t('Review and record TP', 'Semak dan rekod TP')),
        ),
        body: AbsorbPointer(
          absorbing: _busy,
          child: TeachingPageBody(
            title: pupil.name,
            subtitle: widget.store.classById(widget.classId)!.name,
            children: [
              TpInformation(language: language),
              const SizedBox(height: 18),
              DropdownButtonFormField<TpScope>(
                key: const Key('tp-scope'),
                initialValue: _scope,
                decoration: InputDecoration(
                  labelText: t('Judgement scope', 'Skop pertimbangan'),
                ),
                items: [
                  DropdownMenuItem(
                    value: TpScope.topic,
                    child: Text(
                      t('Topic / skill grouping', 'Topik / kelompok kemahiran'),
                    ),
                  ),
                  DropdownMenuItem(
                    value: TpScope.overall,
                    child: Text(
                      t('Overall mathematics', 'Matematik keseluruhan'),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() {
                  _scope = value!;
                  _resetScope();
                }),
              ),
              if (_scope == TpScope.topic && !_topicChosen)
                Text(
                  t(
                    'This assessment covers several topics. Choose the topic for this judgement first.',
                    'Pentaksiran ini meliputi beberapa topik. Pilih topik pertimbangan ini dahulu.',
                  ),
                  key: const Key('tp-choose-topic'),
                ),
              if (_scope == TpScope.topic) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: const Key('tp-topic'),
                  initialValue: _topicChosen ? _topicCode : null,
                  isExpanded: true,
                  isDense: false,
                  itemHeight: null,
                  decoration: InputDecoration(labelText: t('Topic', 'Topik')),
                  items: [
                    for (final topic in tpTopics)
                      DropdownMenuItem(
                        value: topic.code,
                        child: Text(topic.label(language), maxLines: 3),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _topicCode = value!;
                    _topicChosen = true;
                    _skills = widget.initialSkillIds
                        .where(
                          (id) => tpTopic(
                            _topicCode,
                          )!.skills.any((s) => s.id == id),
                        )
                        .toList();
                    _resetScope();
                  }),
                ),
                if (_topicChosen)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      '${t('Learning standards in this scope', 'Standard Pembelajaran dalam skop ini')} (${_skills.length})',
                    ),
                    subtitle: Text(
                      t(
                        'Leave empty for the whole topic; a selection creates a distinct skill-group scope.',
                        'Biarkan kosong bagi seluruh topik; pilihan mewujudkan skop kelompok kemahiran berasingan.',
                      ),
                    ),
                    children: [
                      for (final skill in topic.skills)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'SK ${contentStandardCode(skill)} · SP ${skill.label(language)}',
                          ),
                          value: _skills.contains(skill.id),
                          onChanged: (value) => setState(() {
                            _skills = [
                              ..._skills.where((id) => id != skill.id),
                              if (value == true) skill.id,
                            ];
                            _reviewed = false;
                            _selectedEvidence.clear();
                          }),
                        ),
                    ],
                  ),
              ],
              if (_scope == TpScope.overall || _topicChosen)
                TpDescriptorReference(
                  topicCode: _scope == TpScope.overall ? null : _topicCode,
                  language: language,
                ),
              if (_scope == TpScope.overall)
                Text(
                  t(
                    'Review knowledge, mathematical processes, attitudes and values across learning activities. A single test or the average of topic TPs does not provide a holistic judgement.',
                    'Semak pengetahuan, proses matematik, sikap dan nilai merentas aktiviti pembelajaran. Satu ujian atau purata TP topik tidak memberikan pertimbangan holistik.',
                  ),
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                key: ValueKey('tp-level-${_scope.name}-$_topicCode'),
                initialValue: _level ?? 0,
                decoration: const InputDecoration(
                  labelText: 'Tahap Penguasaan',
                ),
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text(tpLevelLabel(null, language)),
                  ),
                  for (var level = 1; level <= 6; level++)
                    DropdownMenuItem(value: level, child: Text('TP$level')),
                ],
                onChanged: (value) => setState(() {
                  _level = value == 0 ? null : value;
                  _reviewed = false;
                  _descriptor.text = _level != null && _scope == TpScope.topic
                      ? topic.descriptor(_level!, language)
                      : '';
                }),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('tp-descriptor'),
                controller: _descriptor,
                minLines: 3,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: t('Performance descriptor', 'Deskriptor prestasi'),
                  helperText: _scope == TpScope.overall
                      ? t(
                          'Record the applicable holistic criteria from your DSKP.',
                          'Rekod kriteria holistik berkenaan daripada DSKP.',
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('tp-reference'),
                controller: _reference,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: t(
                    'Curriculum reference and edition/page',
                    'Rujukan kurikulum dan edisi/halaman',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              teachingSection(
                t('Select supporting evidence', 'Pilih bukti sokongan'),
              ),
              Text(
                t(
                  'Review the actual working and relevance to this scope. A mark or a tentative AI finding alone does not establish TP.',
                  'Semak kerja sebenar dan kaitan dengan skop ini. Markah atau dapatan AI tentatif sahaja tidak menentukan TP.',
                ),
              ),
              for (final evidence in options)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CheckboxListTile(
                      key: ValueKey('tp-evidence-${evidence.id}'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(evidence.description),
                      subtitle: Text(
                        '${_kindLabel(evidence.kind, language)} · ${teachingDateTime(evidence.at)}',
                      ),
                      value: _selectedEvidence.contains(evidence.id),
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          _selectedEvidence.add(evidence.id);
                        } else {
                          _selectedEvidence.remove(evidence.id);
                        }
                        _reviewed = false;
                      }),
                    ),
                    if (evidence.attachmentIds.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => _viewFiles(
                          context,
                          widget.store,
                          evidence.attachmentIds,
                        ),
                        icon: const Icon(Icons.image_outlined),
                        label: Text(
                          t('Inspect saved work', 'Periksa kerja tersimpan'),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              teachingSection(
                t(
                  'Add other learning evidence',
                  'Tambah bukti pembelajaran lain',
                ),
              ),
              DropdownButtonFormField<TpEvidenceKind>(
                key: const Key('tp-evidence-kind'),
                initialValue: _kind,
                items: [
                  for (final kind in TpEvidenceKind.values)
                    DropdownMenuItem(
                      value: kind,
                      child: Text(_kindLabel(kind, language)),
                    ),
                ],
                onChanged: (value) => setState(() => _kind = value!),
              ),
              TextButton.icon(
                key: const Key('tp-evidence-date'),
                icon: const Icon(Icons.event_outlined),
                label: Text(teachingDateTime(_evidenceDate).split(',').first),
                onPressed: () async {
                  final now = DateTime.now();
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _evidenceDate,
                    firstDate: DateTime(now.year - 10),
                    lastDate: now,
                  );
                  if (date != null && mounted) {
                    setState(() => _evidenceDate = date);
                  }
                },
              ),
              TextField(
                key: const Key('tp-observation'),
                controller: _observation,
                minLines: 2,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: t(
                    'Evidence description and task/reference',
                    'Huraian bukti dan tugasan/rujukan',
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('tp-add-evidence'),
                onPressed: _addObservation,
                icon: const Icon(Icons.add),
                label: Text(t('Add evidence', 'Tambah bukti')),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('tp-reason'),
                controller: _reason,
                minLines: 3,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: t('Teacher’s reason', 'Sebab guru'),
                  helperText: t(
                    'Explain this judgement or why TP is not yet determined.',
                    'Jelaskan pertimbangan atau sebab TP belum ditentukan.',
                  ),
                  helperMaxLines: 3,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('tp-teacher'),
                controller: _teacher,
                decoration: InputDecoration(
                  labelText: t(
                    'Teacher recording this judgement',
                    'Guru yang merekod pertimbangan',
                  ),
                ),
              ),
              CheckboxListTile(
                key: const Key('tp-reviewed'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  t(
                    'I have reviewed the relevant completed learning, descriptors and sufficient evidence for this scope.',
                    'Saya telah menyemak pembelajaran yang selesai, deskriptor dan bukti mencukupi bagi skop ini.',
                  ),
                ),
                value: _reviewed,
                onChanged: (value) => setState(() => _reviewed = value!),
              ),
              if (previous.isNotEmpty)
                ExpansionTile(
                  title: Text(
                    t('Earlier judgements', 'Pertimbangan terdahulu'),
                  ),
                  children: [
                    for (final record in previous)
                      _TpRecordCard(store: widget.store, record: record),
                  ],
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('save-tp'),
                onPressed: _busy || (_scope == TpScope.topic && !_topicChosen)
                    ? null
                    : _save,
                child: Text(
                  _busy
                      ? t('Saving…', 'Menyimpan…')
                      : t('Save teacher judgement', 'Simpan pertimbangan guru'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
