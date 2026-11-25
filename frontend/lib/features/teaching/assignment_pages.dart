import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../assessment/curriculum_catalog.dart';
import '../assessment/year6_materials.dart';
import 'class_pages.dart';
import 'pack_detail_page.dart';
import 'progress_pages.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';

class AssignmentActions extends StatelessWidget {
  const AssignmentActions({
    super.key,
    required this.store,
    required this.target,
  });
  final TeachingStore store;
  final TeachingTarget target;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      FilledButton.icon(
        key: const Key('assign-pack'),
        icon: const Icon(Icons.menu_book_outlined),
        label: Text(
          store.text('Assign teaching pack', 'Tugaskan pek pengajaran'),
        ),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AssignmentComposerPage(store: store, target: target),
          ),
        ),
      ),
      FilledButton.icon(
        key: const Key('assign-question'),
        icon: const Icon(Icons.quiz_outlined),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: Colors.white,
        ),
        label: Text(store.text('Assign question', 'Tugaskan soalan')),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssignmentComposerPage(
              store: store,
              target: target,
              questionOnly: true,
            ),
          ),
        ),
      ),
    ],
  );
}

class SelectAssignmentTargetPage extends StatelessWidget {
  const SelectAssignmentTargetPage({super.key, required this.store});
  final TeachingStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(store.text('Choose recipients', 'Pilih penerima')),
      ),
      body: TeachingPageBody(
        title: store.text(
          'Class or study group?',
          'Kelas atau kumpulan belajar?',
        ),
        subtitle: store.text(
          'Assign to every pupil in a class, or only the pupils in a study group.',
          'Tugaskan kepada semua murid dalam kelas, atau murid dalam kumpulan belajar sahaja.',
        ),
        children: [
          teachingSection(store.text('Whole classes', 'Seluruh kelas')),
          for (final c in store.classes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TeachingCard(
                accent: AppColors.teal,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.school_outlined,
                    color: AppColors.tealInk,
                  ),
                  title: Text(c.name),
                  subtitle: Text(
                    '${c.pupils.length} ${store.text('pupils · whole class', 'murid · seluruh kelas')}',
                  ),
                  onTap: c.pupils.isEmpty
                      ? null
                      : () => Navigator.pop(
                          context,
                          TeachingTarget(classId: c.id),
                        ),
                ),
              ),
            ),
          const SizedBox(height: 18),
          teachingSection(store.text('Study groups', 'Kumpulan belajar')),
          if (store.groups.isEmpty) const Text('—'),
          for (final g in store.groups)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TeachingCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.groups_outlined,
                    color: AppColors.brand,
                  ),
                  title: Text(g.name),
                  subtitle: Text(
                    '${store.classById(g.classId)?.name ?? ''} · ${g.pupilIds.length} ${store.text('pupils', 'murid')}',
                  ),
                  onTap: () => Navigator.pop(
                    context,
                    TeachingTarget(classId: g.classId, groupId: g.id),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: Text(store.text('Add a class', 'Tambah kelas')),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ClassRosterForm(store: store)),
            ),
          ),
        ],
      ),
    ),
  );
}

class AssignmentComposerPage extends StatefulWidget {
  const AssignmentComposerPage({
    super.key,
    required this.store,
    required this.target,
    this.questionOnly = false,
    this.initialPack,
    this.initialQuestionIndex = 0,
  });
  final TeachingStore store;
  final TeachingTarget target;
  final bool questionOnly;
  final TeachingPack? initialPack;
  final int initialQuestionIndex;
  @override
  State<AssignmentComposerPage> createState() => _AssignmentComposerPageState();
}

class _AssignmentComposerPageState extends State<AssignmentComposerPage> {
  late final _materials = [
    if (widget.initialPack != null) widget.initialPack!,
    ...widget.store.packs.where(
      (p) => p.valid && p.id != widget.initialPack?.id,
    ),
    for (final skill in curriculumSkills)
      createYearSixSkillPack(
        skill.code,
        (widget.store.classById(widget.target.classId)?.settings ??
                widget.store.settings)
            .language,
      ),
  ];
  int _material = 0, _question = 0;
  bool _answers = false, _busy = false;
  String? _error;
  TeachingIntervention? _pending;
  TeachingPack get pack => _materials[_material];
  String t(String en, String ms) => widget.store.text(en, ms);
  @override
  void initState() {
    super.initState();
    _question = widget.initialQuestionIndex;
    if (widget.initialPack == null && widget.target.groupId != null) {
      final group = widget.store.groups.firstWhere(
        (g) => g.id == widget.target.groupId,
      );
      final index = _materials.indexWhere(
        (p) => group.skillId != null && p.skillIds.contains(group.skillId),
      );
      if (index >= 0) _material = index;
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_pending == null) {
      final group = widget.target.groupId == null
          ? null
          : widget.store.groups.firstWhere(
              (g) => g.id == widget.target.groupId,
            );
      final c = widget.store.classById(widget.target.classId)!;
      final confirmed = await teachingConfirm(
        context,
        title: t('Confirm assignment', 'Sahkan tugasan'),
        message:
            '${t('Assign the reviewed material to', 'Tugaskan bahan yang disemak kepada')} ${group?.name ?? c.name}?',
        confirmLabel: t('Assign', 'Tugaskan'),
        cancelLabel: t('Cancel', 'Batal'),
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      _pending ??= widget.store.assignTo(
        pack.copyWith(ready: true),
        widget.target,
        questionIndex: widget.questionOnly ? _question : null,
      );
      final saved = await widget.store.save();
      if (!mounted) return;
      if (!saved) {
        setState(
          () => _error = t(
            'Could not save. Tap Assign again to retry.',
            'Tidak dapat menyimpan. Tekan Tugaskan untuk mencuba semula.',
          ),
        );
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              InterventionDetailPage(store: widget.store, id: _pending!.id),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            'Check the material and recipients, then try again.',
            'Semak bahan dan penerima, kemudian cuba semula.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.store.classById(widget.target.classId)!;
    final g = widget.target.groupId == null
        ? null
        : widget.store.groups.firstWhere((g) => g.id == widget.target.groupId);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          t('Assign learning material', 'Tugaskan bahan pembelajaran'),
        ),
      ),
      body: TeachingPageBody(
        title: widget.questionOnly
            ? t('Assign a question', 'Tugaskan soalan')
            : t('Assign a teaching pack', 'Tugaskan pek pengajaran'),
        subtitle: '',
        children: [
          TeachingCard(
            accent: g == null ? AppColors.teal : AppColors.brand,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                g == null ? Icons.school_outlined : Icons.groups_outlined,
              ),
              title: Text(g?.name ?? c.name),
              subtitle: Text(
                g == null
                    ? '${t('Whole class', 'Seluruh kelas')} · ${c.pupils.length} ${t('pupils', 'murid')}'
                    : '${c.name} · ${g.pupilIds.length} ${t('pupils in this study group', 'murid dalam kumpulan ini')}',
              ),
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<int>(
            key: const Key('assignment-material'),
            initialValue: _material,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: t('Choose material', 'Pilih bahan'),
            ),
            items: [
              for (var i = 0; i < _materials.length; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text(
                    _materials[i].title,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _pending != null
                ? null
                : (v) => setState(() {
                    _material = v!;
                    _question = 0;
                  }),
          ),
          const SizedBox(height: 16),
          if (!widget.questionOnly) ...[
            TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pack.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(pack.explanation),
                  const SizedBox(height: 10),
                  Text(
                    '${pack.questions.length} ${t('practice questions', 'soalan latihan')} · ${pack.language}',
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PackDetailPage(
                    store: widget.store,
                    initialPack: pack,
                    readOnly: true,
                  ),
                ),
              ),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(t('Preview full material', 'Pratonton bahan penuh')),
            ),
          ],
          if (widget.questionOnly) ...[
            teachingSection(t('Choose one question', 'Pilih satu soalan')),
            for (var i = 0; i < pack.questions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TeachingCard(
                  accent: _question == i ? AppColors.brand : AppColors.outline,
                  child: InkWell(
                    onTap: _pending != null
                        ? null
                        : () => setState(() {
                            _question = i;
                          }),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _question == i
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: AppColors.brand,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${i + 1}. ${pack.questions[i].prompt}'),
                              if (_answers)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    '${t('Answer', 'Jawapan')}: ${pack.questions[i].answer}',
                                    style: const TextStyle(
                                      color: AppColors.tealInk,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _answers,
              title: Text(t('Show teacher answers', 'Tunjukkan jawapan guru')),
              onChanged: (v) => setState(() => _answers = v),
            ),
          ],
          const SizedBox(height: 12),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
          const SizedBox(height: 18),
          FilledButton.icon(
            key: const Key('confirm-assignment'),
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.assignment_turned_in_outlined),
            label: Text(
              _busy ? t('Saving…', 'Menyimpan…') : t('Assign', 'Tugaskan'),
            ),
          ),
        ],
      ),
    );
  }
}

class AssignedWorkList extends StatelessWidget {
  const AssignedWorkList({
    super.key,
    required this.store,
    required this.target,
  });
  final TeachingStore store;
  final TeachingTarget target;
  @override
  Widget build(BuildContext context) {
    final work = store.interventions.where(
      (i) => target.groupId != null
          ? i.groupId == target.groupId
          : i.isWholeClass && i.classId == target.classId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (work.isEmpty)
          const Padding(padding: EdgeInsets.all(12), child: Text('—')),
        for (final i in work)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TeachingCard(
              accent: i.assignmentKind == 'question'
                  ? AppColors.brand
                  : AppColors.teal,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  i.assignmentKind == 'question'
                      ? Icons.quiz_outlined
                      : Icons.menu_book_outlined,
                ),
                title: Text(i.pack.title),
                subtitle: Text(
                  '${store.text(i.assignmentKind == 'question' ? 'Question' : 'Teaching pack', i.assignmentKind == 'question' ? 'Soalan' : 'Pek pengajaran')} · ${i.pupils.length} ${store.text('pupils', 'murid')}',
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        InterventionDetailPage(store: store, id: i.id),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
