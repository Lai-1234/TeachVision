import 'assignment_pages.dart';
import '../assessment/ui_copy.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../theme/app_theme.dart';
import 'progress_pages.dart';
import 'teaching_catalog.dart';
import 'teaching_models.dart';
import 'teaching_pdf.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';
import '../assessment/research_packs.dart';
import '../assessment/year6_materials.dart';

class PackDetailPage extends StatefulWidget {
  const PackDetailPage({
    super.key,
    required this.store,
    required this.initialPack,
    this.readOnly = false,
    this.groupId,
    this.initialQuestionIndex,
    this.assignmentTarget,
  });
  final TeachingStore store;
  final TeachingPack initialPack;
  final bool readOnly;
  final String? groupId;
  final int? initialQuestionIndex;
  final TeachingTarget? assignmentTarget;
  @override
  State<PackDetailPage> createState() => _PackDetailPageState();
}

class _PackDetailPageState extends State<PackDetailPage> {
  late TeachingPack _pack = widget.initialPack;
  late bool _questionsTab = widget.initialQuestionIndex != null;
  bool _editing = false,
      _answers = false,
      _exporting = false,
      _assigning = false;
  @override
  void initState() {
    super.initState();
    if (!widget.readOnly) {
      scheduleMicrotask(() {
        _pack = _pack.copyWith(
          module: {
            ..._pack.module,
            'openedAt': DateTime.now().toIso8601String(),
          },
          ready: _pack.ready,
        );
        widget.store.putPack(_pack);
      });
    }
  }

  void _update(TeachingPack pack) {
    setState(() => _pack = pack);
    unawaited(widget.store.putPack(pack));
  }

  void _editQuestion(
    bool followUp,
    int index, {
    String? prompt,
    String? answer,
  }) {
    final list = List<PracticeItem>.of(
      followUp ? _pack.followUp : _pack.questions,
    );
    list[index] = PracticeItem(
      prompt ?? list[index].prompt,
      answer ?? list[index].answer,
      skillId: list[index].skillId,
    );
    _update(
      _pack.copyWith(
        questions: followUp ? null : list,
        followUp: followUp ? list : null,
        ready: false,
      ),
    );
  }

  Future<bool> _ensureReviewed() async {
    if (_pack.ready || widget.readOnly) return true;
    final ok = await teachingConfirm(
      context,
      title: widget.store.text(
        'Confirm teaching material',
        'Sahkan bahan pengajaran',
      ),
      message: widget.store.text(
        'Have you checked the explanations, questions and answers for your pupils?',
        'Adakah penerangan, soalan dan jawapan telah disemak untuk murid anda?',
      ),
      confirmLabel: widget.store.text('Confirm', 'Sahkan'),
      cancelLabel: widget.store.text('Cancel', 'Batal'),
    );
    if (ok && mounted) _update(_pack.copyWith(ready: true));
    return ok;
  }

  Future<void> _export(PackDocument kind) async {
    if (!_pack.valid || _exporting) return;
    if (!await _ensureReviewed() || !mounted) return;
    setState(() => _exporting = true);
    try {
      final exportPack = widget.initialQuestionIndex == null
          ? _pack
          : _pack.copyWith(
              questions: [_pack.questions[widget.initialQuestionIndex!]],
            );
      final bytes = await buildTeachingPdf(exportPack, kind);
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'teachvision_${_pack.templateId}_${kind.name}.pdf',
      );
    } catch (_) {
      if (mounted) {
        teachingMessage(
          context,
          'This PDF could not be opened. Your pack is still saved; please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _adjust() async {
    if (_pack.templateId == 'custom') return;
    if (_pack.templateId.startsWith('year6-')) {
      final language = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('Materials language / Bahasa bahan'),
          children: [
            for (final value in ['English', 'Bahasa Melayu'])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, value),
                child: Text(value),
              ),
          ],
        ),
      );
      if (!mounted || language == null) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PackDetailPage(
            store: widget.store,
            initialPack: _pack.templateId.startsWith('year6-skill-')
                ? createYearSixSkillPack(
                    _pack.templateId.substring('year6-skill-'.length),
                    language,
                  )
                : createResearchPack(_pack.templateId, language),
          ),
        ),
      );
      return;
    }
    final template = teachingTemplates.firstWhere(
      (t) => t.id == _pack.templateId,
    );
    final settings = await showModalBottomSheet<(String, String, int)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PackSettings(pack: _pack),
    );
    if (!mounted || settings == null) return;
    final pack = createTeachingPack(
      template,
      difficulty: settings.$1,
      language: settings.$2,
      count: settings.$3,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PackDetailPage(store: widget.store, initialPack: pack),
      ),
    );
  }

  Future<void> _assign() async {
    if (_assigning || !_pack.valid) return;
    final linkedGroup = widget.groupId == null
        ? null
        : widget.store.groups.firstWhere((g) => g.id == widget.groupId);
    final target =
        widget.assignmentTarget ??
        (linkedGroup != null
            ? TeachingTarget(
                classId: linkedGroup.classId,
                groupId: linkedGroup.id,
              )
            : await Navigator.push<TeachingTarget>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SelectAssignmentTargetPage(store: widget.store),
                ),
              ));
    if (!mounted || target == null) return;
    final c = widget.store.classById(target.classId)!;
    final audience = target.groupId == null
        ? c.name
        : widget.store.groups.firstWhere((g) => g.id == target.groupId).name;
    if (!await teachingConfirm(
          context,
          title: widget.store.text('Confirm assignment', 'Sahkan tugasan'),
          message:
              '${widget.store.text('Confirm the questions and answers, then assign to', 'Sahkan soalan dan jawapan, kemudian tugaskan kepada')} $audience?',
          confirmLabel: widget.store.text('Assign', 'Tugaskan'),
          cancelLabel: widget.store.text('Cancel', 'Batal'),
        ) ||
        !mounted) {
      return;
    }
    _update(_pack.copyWith(ready: true));
    setState(() => _assigning = true);
    final intervention = widget.store.assignTo(_pack, target);
    final saved = await widget.store.save();
    if (!mounted) return;
    setState(() => _assigning = false);
    if (!saved) {
      teachingMessage(
        context,
        'The teaching plan could not be saved. Please retry saving before closing.',
      );
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            InterventionDetailPage(store: widget.store, id: intervention.id),
      ),
    );
  }

  Future<void> _assignQuestion([int index = 0]) async {
    final group = widget.groupId == null
        ? null
        : widget.store.groups.firstWhere((g) => g.id == widget.groupId);
    final target =
        widget.assignmentTarget ??
        (group == null
            ? await Navigator.push<TeachingTarget>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SelectAssignmentTargetPage(store: widget.store),
                ),
              )
            : TeachingTarget(classId: group.classId, groupId: group.id));
    if (!mounted || target == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssignmentComposerPage(
          store: widget.store,
          target: target,
          questionOnly: true,
          initialPack: _pack,
          initialQuestionIndex: index,
        ),
      ),
    );
  }

  Widget _field(
    String id,
    String label,
    String value,
    ValueChanged<String> changed, {
    int lines = 1,
  }) => Padding(
    padding: EdgeInsets.only(bottom: 14),
    child: TextFormField(
      key: ValueKey('${_pack.id}-$id'),
      initialValue: value,
      minLines: lines,
      maxLines: lines == 1 ? 2 : 8,
      decoration: InputDecoration(labelText: label),
      onChanged: changed,
    ),
  );

  Widget _questionSection(
    String title,
    List<PracticeItem> questions,
    bool followUp,
  ) => TeachingCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 6),
        if (followUp)
          Text(
            teachingCopy(
              widget.store,
              'Use these separately after teaching, without the worked example.',
            ),
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        for (var index = 0; index < questions.length; index++)
          if (followUp ||
              widget.initialQuestionIndex == null ||
              index == widget.initialQuestionIndex)
            Padding(
              padding: EdgeInsets.only(top: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_editing) ...[
                    _field(
                      '${followUp ? 'follow' : 'practice'}-$index-prompt',
                      '${widget.store.text('Question', 'Soalan')} ${index + 1}',
                      questions[index].prompt,
                      (value) => _editQuestion(followUp, index, prompt: value),
                      lines: 2,
                    ),
                    _field(
                      '${followUp ? 'follow' : 'practice'}-$index-answer',
                      '${widget.store.text('Teacher answer', 'Jawapan guru')} ${index + 1}',
                      questions[index].answer,
                      (value) => _editQuestion(followUp, index, answer: value),
                    ),
                  ] else ...[
                    Text(
                      '${index + 1}. ${questions[index].prompt}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                    if (_answers)
                      Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          '${widget.store.text('Answer', 'Jawapan')}: ${questions[index].answer}',
                          style: TextStyle(color: AppColors.tealInk),
                        ),
                      ),
                  ],
                  if (!followUp && !widget.readOnly)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        IconButton(
                          key: ValueKey('bookmark-question-$index'),
                          tooltip: widget.store.text(
                            'Bookmark question',
                            'Tandakan soalan',
                          ),
                          icon: Icon(
                            widget.store.isBookmarked(_pack, index)
                                ? Icons.bookmark
                                : Icons.bookmark_outline,
                          ),
                          onPressed: () async {
                            await widget.store.toggleBookmark(_pack, index);
                            if (mounted) setState(() {});
                          },
                        ),
                        FilledButton.tonalIcon(
                          key: ValueKey('assign-question-$index'),
                          onPressed: _pack.valid
                              ? () => _assignQuestion(index)
                              : null,
                          icon: const Icon(Icons.groups_outlined),
                          label: Text(
                            widget.store.text(
                              'Assign this question',
                              'Tugaskan soalan ini',
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (index < questions.length - 1) Divider(height: 24),
                ],
              ),
            ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.readOnly
            ? teachingCopy(widget.store, 'Materials used')
            : teachingCopy(widget.store, 'Teaching pack'),
      ),
      actions: [
        if (!widget.readOnly)
          IconButton(
            tooltip: _editing
                ? teachingCopy(widget.store, 'Preview pack')
                : teachingCopy(widget.store, 'Edit this pack'),
            icon: Icon(
              _editing ? Icons.visibility_outlined : Icons.edit_outlined,
            ),
            onPressed: () => setState(() => _editing = !_editing),
          ),
      ],
    ),
    body: TeachingPageBody(
      title: _pack.title.isEmpty
          ? teachingCopy(widget.store, 'Untitled draft')
          : _pack.title,
      subtitle:
          '${_pack.topic} · ${_pack.questions.length} ${widget.store.text('practice questions', 'soalan latihan')} · ${teachingCopy(widget.store, _pack.difficulty)} · ${_pack.language}',
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('material-tab'),
                    label: Text(
                      widget.store.text(
                        'Teaching materials',
                        'Bahan pengajaran',
                      ),
                    ),
                    selected: !_questionsTab,
                    onSelected: (_) => setState(() => _questionsTab = false),
                  ),
                  ChoiceChip(
                    key: const Key('questions-tab'),
                    label: Text(widget.store.text('Questions', 'Soalan')),
                    selected: _questionsTab,
                    onSelected: (_) => setState(() => _questionsTab = true),
                  ),
                ],
              ),
            ),
            if (!widget.readOnly)
              IconButton(
                key: const Key('bookmark-material'),
                tooltip: widget.store.text(
                  'Bookmark material',
                  'Tandakan bahan',
                ),
                icon: Icon(
                  widget.store.isBookmarked(_pack)
                      ? Icons.bookmark
                      : Icons.bookmark_outline,
                ),
                onPressed: () async {
                  await widget.store.toggleBookmark(_pack);
                  if (mounted) setState(() {});
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TeachingTag(
              _pack.ready
                  ? teachingCopy(widget.store, 'Ready to use')
                  : teachingCopy(widget.store, 'Draft - review before use'),
              color: _pack.ready ? AppColors.teal : AppColors.brand,
            ),
            if (widget.readOnly)
              TeachingTag(
                teachingCopy(widget.store, 'Saved teaching snapshot'),
              ),
          ],
        ),
        if (_pack.sourceNote.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              _pack.sourceNote,
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        if (_pack.skillIds.isNotEmpty)
          Text(
            _pack.skillIds.map((id) => 'SP ${id.split('SP').last}').join(' · '),
          ),
        if (!widget.readOnly) ...[
          SizedBox(height: 8),
          ListenableBuilder(
            listenable: widget.store,
            builder: (context, _) => Text(
              widget.store.saveError ??
                  (widget.store.saving
                      ? teachingCopy(widget.store, 'Saving changes…')
                      : teachingCopy(widget.store, 'Saved on this device')),
              style: TextStyle(
                fontSize: 11,
                color: widget.store.saveError == null
                    ? AppColors.muted
                    : AppColors.dangerInk,
              ),
            ),
          ),
          SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() => _editing = !_editing),
                icon: Icon(
                  _editing ? Icons.visibility_outlined : Icons.edit_outlined,
                ),
                label: Text(
                  _editing
                      ? teachingCopy(widget.store, 'Preview pack')
                      : teachingCopy(widget.store, 'Edit pack'),
                ),
              ),
              if (_pack.templateId != 'custom')
                TextButton.icon(
                  onPressed: _pack.templateId == 'custom' ? null : _adjust,
                  icon: Icon(Icons.tune),
                  label: Text(
                    _pack.templateId.startsWith('year6-')
                        ? widget.store.text(
                            'Change materials language',
                            'Ubah bahasa bahan',
                          )
                        : teachingCopy(widget.store, 'Adjust level / language'),
                  ),
                ),
            ],
          ),
          SizedBox(height: 8),
          if (_editing) ...[
            _field(
              'title',
              teachingCopy(widget.store, 'Pack title'),
              _pack.title,
              (value) => _update(_pack.copyWith(title: value, ready: false)),
            ),
            _field(
              'observation',
              teachingCopy(widget.store, 'Learning difficulty to address'),
              _pack.observation,
              (value) =>
                  _update(_pack.copyWith(observation: value, ready: false)),
              lines: 2,
            ),
          ],
        ],
        SizedBox(height: 12),
        if (!_questionsTab)
          TeachingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teachingCopy(widget.store, 'Teaching focus'),
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                ),
                SizedBox(height: 8),
                Text(
                  _pack.observation,
                  style: TextStyle(color: AppColors.muted),
                ),
                if (_pack.teachingNotes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    widget.store.text(
                      'Activities & problem-solving strategies',
                      'Aktiviti & strategi penyelesaian masalah',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  if (_editing)
                    _field(
                      'teaching-notes',
                      widget.store.text(
                        'Additional teaching notes',
                        'Nota pengajaran tambahan',
                      ),
                      _pack.teachingNotes,
                      (v) => _update(_pack.copyWith(teachingNotes: v)),
                      lines: 4,
                    )
                  else
                    Text(
                      _pack.teachingNotes,
                      style: const TextStyle(height: 1.6),
                    ),
                ],
                SizedBox(height: 16),
                if (_editing)
                  _field(
                    'explanation',
                    teachingCopy(widget.store, 'Teaching explanation'),
                    _pack.explanation,
                    (value) => _update(
                      _pack.copyWith(explanation: value, ready: false),
                    ),
                    lines: 4,
                  )
                else
                  Text(_pack.explanation, style: TextStyle(height: 1.55)),
                SizedBox(height: 14),
                Text(
                  teachingCopy(widget.store, 'Worked example'),
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 10),
                if (_editing)
                  _field(
                    'example',
                    teachingCopy(widget.store, 'Worked example'),
                    _pack.example,
                    (value) =>
                        _update(_pack.copyWith(example: value, ready: false)),
                    lines: 4,
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _pack.example,
                      style: TextStyle(color: AppColors.ink, height: 1.6),
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(height: 16),
        if (_questionsTab) ...[
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(teachingCopy(widget.store, 'Show teacher answers')),
            subtitle: Text(
              teachingCopy(
                widget.store,
                'Answers are exported as a separate teacher sheet.',
              ),
            ),
            value: _answers || _editing,
            onChanged: _editing
                ? null
                : (value) => setState(() => _answers = value),
          ),
          SizedBox(height: 8),
          _questionSection(
            teachingCopy(widget.store, 'Pupil practice'),
            _pack.questions,
            false,
          ),
          if (_editing)
            TextButton.icon(
              onPressed: () => _update(
                _pack.copyWith(
                  questions: [..._pack.questions, const PracticeItem('', '')],
                  ready: false,
                ),
              ),
              icon: Icon(Icons.add),
              label: Text(
                widget.store.text(
                  'Add practice question',
                  'Tambah soalan latihan',
                ),
              ),
            ),
          SizedBox(height: 16),
          _questionSection(
            widget.store.text('Follow-up check', 'Semakan susulan'),
            _pack.followUp,
            true,
          ),
          if (_editing)
            TextButton.icon(
              onPressed: () => _update(
                _pack.copyWith(
                  followUp: [..._pack.followUp, const PracticeItem('', '')],
                  ready: false,
                ),
              ),
              icon: Icon(Icons.add),
              label: Text(
                widget.store.text(
                  'Add follow-up question',
                  'Tambah soalan susulan',
                ),
              ),
            ),
        ],
        SizedBox(height: 20),
        SizedBox(height: 16),
        if (!_pack.ready)
          Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Printing and assignment ask you to confirm that the material is ready.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        FilledButton.icon(
          key: Key('download-worksheet'),
          onPressed: _pack.valid && !_exporting
              ? () => _export(PackDocument.worksheet)
              : null,
          icon: Icon(Icons.print_outlined),
          label: Text(
            _exporting
                ? teachingCopy(widget.store, 'Preparing PDF…')
                : teachingCopy(widget.store, 'Download / share worksheet'),
          ),
        ),
        SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _pack.valid && !_exporting
                  ? () => _export(PackDocument.answers)
                  : null,
              icon: Icon(Icons.fact_check_outlined),
              label: Text(teachingCopy(widget.store, 'Teacher answer key')),
            ),
            OutlinedButton.icon(
              onPressed: _pack.valid && !_exporting
                  ? () => _export(PackDocument.followUp)
                  : null,
              icon: Icon(Icons.task_alt),
              label: Text(teachingCopy(widget.store, 'Follow-up slip')),
            ),
          ],
        ),
        if (!widget.readOnly) ...[
          SizedBox(height: 14),
          FilledButton.tonalIcon(
            key: Key('use-pack-group'),
            onPressed: _pack.valid && !_assigning ? _assign : null,
            icon: Icon(Icons.groups_outlined),
            label: Text(
              _assigning
                  ? widget.store.text('Saving plan…', 'Menyimpan rancangan…')
                  : widget.store.text(
                      'Assign whole teaching pack',
                      'Tugaskan seluruh pek pengajaran',
                    ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('assign-pack-question'),
            onPressed: _pack.valid ? () => _assignQuestion() : null,
            icon: const Icon(Icons.quiz_outlined),
            label: Text(
              widget.store.text('Assign one question', 'Tugaskan satu soalan'),
            ),
          ),
          SizedBox(height: 12),
          Text(
            'You can also just print the pack and teach. Pupil tracking is optional.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ],
    ),
  );
}

class _PackSettings extends StatefulWidget {
  const _PackSettings({required this.pack});
  final TeachingPack pack;
  @override
  State<_PackSettings> createState() => _PackSettingsState();
}

class _PackSettingsState extends State<_PackSettings> {
  late String _level = widget.pack.difficulty, _language = widget.pack.language;
  late int _count = widget.pack.questions.length;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Make another version',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your existing draft and its edits are kept. This creates a fresh starter pack.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _level,
              decoration: const InputDecoration(labelText: 'Practice level'),
              items: [
                for (final value in ['Basic', 'Standard', 'Challenge'])
                  DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: (value) => _level = value!,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _language,
              decoration: const InputDecoration(
                labelText: 'Materials language',
              ),
              items: [
                for (final value in ['English', 'Bahasa Melayu'])
                  DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: (value) => _language = value!,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _count,
              decoration: const InputDecoration(
                labelText: 'Practice questions',
              ),
              items: [
                for (final count in [3, 5, 8])
                  DropdownMenuItem(
                    value: count,
                    child: Text('$count questions'),
                  ),
              ],
              onChanged: (value) => _count = value!,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (_level, _language, _count)),
              child: const Text('Create this version'),
            ),
          ],
        ),
      ),
    ),
  );
}
