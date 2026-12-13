import 'assignment_pages.dart';
import '../assessment/ui_copy.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'teaching_catalog.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';
import '../assessment/assessment_pages.dart';
import '../mastery/tp_pages.dart';

class TeachingClassesPage extends StatefulWidget {
  const TeachingClassesPage({super.key, required this.store});
  final TeachingStore store;
  @override
  State<TeachingClassesPage> createState() => _TeachingClassesPageState();
}

class _TeachingClassesPageState extends State<TeachingClassesPage> {
  bool _showGroups = false;
  Future<void> _createGroup() async {
    if (widget.store.classes.isEmpty) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ClassRosterForm(store: widget.store)),
      );
      if (!mounted || widget.store.classes.isEmpty) return;
    }
    final c = widget.store.classes.length == 1
        ? widget.store.classes.single
        : await showDialog<TeachingClass>(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text(widget.store.text('Choose a class', 'Pilih kelas')),
              children: [
                for (final c in widget.store.classes)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, c),
                    child: Text(c.name),
                  ),
              ],
            ),
          );
    if (c == null || !mounted) return;
    final g = await Navigator.push<TeachingGroup>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupFormPage(store: widget.store, classId: c.id),
      ),
    );
    if (g != null && mounted) {
      setState(() => _showGroups = true);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              StudyGroupDetailPage(store: widget.store, groupId: g.id),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => TeachingPageBody(
    title: widget.store.text('Classes', 'Kelas'),
    subtitle: '',
    children: [
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ClassRosterForm(store: widget.store),
              ),
            ),
            icon: const Icon(Icons.add),
            label: Text(widget.store.text('Add a class', 'Tambah kelas')),
          ),
          FilledButton.icon(
            key: const Key('create-study-group'),
            onPressed: _createGroup,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.group_add_outlined),
            label: Text(
              widget.store.text('Create study group', 'Cipta kumpulan belajar'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final groups in [false, true])
            ChoiceChip(
              selected: _showGroups == groups,
              label: Text(
                groups
                    ? widget.store.text('Study groups', 'Kumpulan belajar')
                    : widget.store.text('Classes', 'Kelas'),
              ),
              onSelected: (_) => setState(() => _showGroups = groups),
            ),
        ],
      ),
      const SizedBox(height: 20),
      if (!_showGroups) ...[
        for (final c in widget.store.classes)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TeachingCard(
              accent: AppColors.teal,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE9EFEB),
                  child: Icon(Icons.school_outlined, color: AppColors.tealInk),
                ),
                title: Text(
                  c.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${c.pupils.length} ${widget.store.text('pupils', 'murid')} - ${widget.store.text('Full class', 'Seluruh kelas')}',
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ClassDetailPage(store: widget.store, classId: c.id),
                  ),
                ),
              ),
            ),
          ),
        if (widget.store.classes.isEmpty)
          TeachingEmpty(
            icon: Icons.school_outlined,
            title: widget.store.text(
              'Add your first class',
              'Tambah kelas pertama anda',
            ),
            body: widget.store.text(
              'Keep one pupil roster for assessments and whole-class assignments.',
              'Simpan satu senarai murid untuk pentaksiran dan tugasan seluruh kelas.',
            ),
            action: OutlinedButton(
              onPressed: widget.store.addSampleClass,
              child: Text(
                widget.store.text('Try a sample class', 'Cuba kelas contoh'),
              ),
            ),
          ),
      ] else ...[
        for (final g in widget.store.groups)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TeachingCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surfaceTint,
                  child: Icon(Icons.groups_outlined, color: AppColors.brand),
                ),
                title: Text(
                  g.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${widget.store.classById(g.classId)?.name ?? ''} - ${g.pupilIds.length} ${widget.store.text('selected pupils', 'murid terpilih')}',
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StudyGroupDetailPage(
                      store: widget.store,
                      groupId: g.id,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (widget.store.groups.isEmpty)
          TeachingEmpty(
            icon: Icons.groups_outlined,
            title: widget.store.text(
              'No study groups yet',
              'Belum ada kumpulan belajar',
            ),
            body: widget.store.text(
              'Create a group from a class, then choose the pupils who need the same practice.',
              'Cipta kumpulan daripada kelas, kemudian pilih murid yang memerlukan latihan sama.',
            ),
          ),
      ],
      const SizedBox(height: 18),
    ],
  );
}

class ClassRosterForm extends StatefulWidget {
  const ClassRosterForm({super.key, required this.store, this.classId});
  final TeachingStore store;
  final String? classId;
  @override
  State<ClassRosterForm> createState() => _ClassRosterFormState();
}

class _ClassRosterFormState extends State<ClassRosterForm> {
  final _name = TextEditingController(), _roster = TextEditingController();
  final _id = teachingId('class');
  late final TeachingClass? _original = widget.classId == null
      ? null
      : widget.store.classById(widget.classId!);
  List<String> _names = [];
  String? _error;
  bool _saving = false;
  @override
  void dispose() {
    _name.dispose();
    _roster.dispose();
    super.dispose();
  }

  void _parse(String text) {
    try {
      final names = parsePupilNames(text);
      setState(() {
        _names = names;
        _error = null;
      });
    } on FormatException catch (e) {
      setState(() {
        _error = e.message;
        _names = [];
      });
    }
  }

  Future<void> _file() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'csv'],
        withData: true,
      );
      if (result == null) return;
      final bytes = result.files.single.bytes;
      if (bytes == null) throw FormatException('File could not be read.');
      if (bytes.length > 1024 * 1024) {
        throw FormatException('Use a roster file smaller than 1 MB.');
      }
      final text = utf8.decode(bytes).replaceFirst('\uFEFF', '');
      _roster.text = text;
      _parse(text);
    } catch (_) {
      if (mounted) {
        teachingMessage(
          context,
          'Use a UTF-8 text file or CSV with a Name column.',
        );
      }
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final previous = _original;
    final className = previous?.name ?? _name.text.trim();
    if (className.isEmpty || _names.isEmpty || _error != null) {
      setState(
        () => _error = 'Enter a class name and at least one pupil name.',
      );
      return;
    }
    if (previous == null &&
        widget.store.classes.any(
          (c) => c.id != _id && c.name.toLowerCase() == className.toLowerCase(),
        )) {
      setState(
        () => _error =
            'A class with this name already exists. Open it to add pupils.',
      );
      return;
    }
    setState(() => _saving = true);
    final classroom = TeachingClass(
      id: previous?.id ?? _id,
      name: className,
      sample: previous?.sample ?? false,
      settings: previous?.settings,
      pupils: [
        ...?previous?.pupils,
        for (final name in _names)
          ClassPupil(id: teachingId('pupil'), name: name),
      ],
    );
    final saved = await widget.store.putClass(classroom);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.pop(context, classroom);
    } else {
      setState(() => _error = 'The roster could not be saved. Please retry.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.classId == null
            ? teachingCopy(widget.store, 'Add a class')
            : teachingCopy(widget.store, 'Add pupils'),
      ),
    ),
    body: TeachingPageBody(
      title: teachingCopy(widget.store, 'One roster. Reusable groups.'),
      subtitle: teachingCopy(
        widget.store,
        'Paste one pupil-name column from a spreadsheet, or import a CSV with a Name header.',
      ),
      children: [
        if (widget.classId == null) ...[
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: teachingCopy(widget.store, 'Class name'),
              hintText: teachingCopy(widget.store, 'For example, 6 Amanah'),
            ),
          ),
          SizedBox(height: 16),
        ],
        TextField(
          key: Key('roster-names'),
          controller: _roster,
          minLines: 6,
          maxLines: 12,
          decoration: InputDecoration(
            labelText: teachingCopy(widget.store, 'Pupil names'),
            hintText: teachingCopy(widget.store, 'One name per line'),
          ),
          onChanged: _parse,
        ),
        SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _file,
            icon: Icon(Icons.upload_file),
            label: Text(
              teachingCopy(widget.store, 'Import a text file or CSV'),
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(_error!, style: TextStyle(color: AppColors.dangerInk)),
          ),
        if (_names.isNotEmpty) ...[
          teachingSection('Preview · ${_names.length} pupils'),
          TeachingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final name in _names.take(12))
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 3),
                    child: Text(name),
                  ),
                if (_names.length > 12) Text('And ${_names.length - 12} more…'),
                if (_names.toSet().length != _names.length)
                  Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'Repeated names are kept as separate pupils. Please check this is intended.',
                      style: TextStyle(color: AppColors.amberInk),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 18),
        ],
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(
            _saving
                ? teachingCopy(widget.store, 'Saving…')
                : widget.classId == null
                ? teachingCopy(widget.store, 'Create class')
                : teachingCopy(widget.store, 'Add these pupils'),
          ),
        ),
      ],
    ),
  );
}

class ClassDetailPage extends StatelessWidget {
  const ClassDetailPage({
    super.key,
    required this.store,
    required this.classId,
  });
  final TeachingStore store;
  final String classId;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final c = store.classById(classId)!;
      final target = TeachingTarget(classId: classId);
      final groups = store.groups.where((g) => g.classId == classId);
      return Scaffold(
        appBar: AppBar(
          title: Text(c.name),
          actions: [
            IconButton(
              tooltip: store.text(
                'Class school/language',
                'Sekolah/bahasa kelas',
              ),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => assessmentPush(
                context,
                SchoolSettingsPage(store: store, classId: classId),
              ),
            ),
          ],
        ),
        body: TeachingPageBody(
          title: c.name,
          subtitle:
              '${store.text('Full class', 'Seluruh kelas')} - ${c.pupils.length} ${store.text('pupils', 'murid')}',
          children: [
            AssignmentActions(store: store, target: target),
            const SizedBox(height: 18),
            TpClassPanel(store: store, classId: classId),
            const SizedBox(height: 24),
            teachingSection(store.text('Class assignments', 'Tugasan kelas')),
            AssignedWorkList(store: store, target: target),
            const SizedBox(height: 20),
            teachingSection(
              store.text(
                'Study groups in this class',
                'Kumpulan belajar dalam kelas ini',
              ),
            ),
            for (final g in groups)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TeachingCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(g.name),
                    subtitle: Text(
                      '${g.pupilIds.length} ${store.text('selected pupils', 'murid terpilih')}',
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            StudyGroupDetailPage(store: store, groupId: g.id),
                      ),
                    ),
                  ),
                ),
              ),
            if (groups.isEmpty) const Text('?'),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.group_add_outlined),
              label: Text(teachingCopy(store, 'Create a teaching group')),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GroupFormPage(store: store, classId: classId),
                ),
              ),
            ),
            const SizedBox(height: 24),
            TeachingCard(
              accent: AppColors.teal,
              padding: const EdgeInsets.all(8),
              child: ExpansionTile(
                title: Text(store.text('Class roster', 'Senarai murid kelas')),
                children: [
                  for (final p in c.pupils)
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(p.name),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              icon: const Icon(Icons.person_add_outlined),
              label: Text(teachingCopy(store, 'Add pupils')),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ClassRosterForm(store: store, classId: classId),
                ),
              ),
            ),
            const SizedBox(height: 16),
            teachingSection(
              store.text('Class assessments', 'Pentaksiran kelas'),
            ),
            for (final exam in store.assessments.where(
              (a) => a.classId == classId && a.setupComplete,
            ))
              ListTile(
                key: ValueKey('class-assessment-${exam.id}'),
                title: Text(exam.name),
                subtitle: Text(
                  exam.studyGroupName ??
                      store.text('Whole class', 'Seluruh kelas'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AssessmentAnalysisPage(
                      store: store,
                      initialId: exam.id,
                    ),
                  ),
                ),
              ),
            if (!store.assessments.any(
              (a) => a.classId == classId && a.setupComplete,
            ))
              Text(
                store.text(
                  'No assessments assigned yet.',
                  'Belum ada pentaksiran ditugaskan.',
                ),
              ),
          ],
        ),
      );
    },
  );
}

class StudyGroupDetailPage extends StatelessWidget {
  const StudyGroupDetailPage({
    super.key,
    required this.store,
    required this.groupId,
  });
  final TeachingStore store;
  final String groupId;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final g = store.groups.firstWhere((g) => g.id == groupId),
          c = store.classById(g.classId)!;
      final target = TeachingTarget(classId: c.id, groupId: g.id);
      return Scaffold(
        appBar: AppBar(title: Text(g.name)),
        body: TeachingPageBody(
          title: g.name,
          subtitle:
              '${store.text('Study group', 'Kumpulan belajar')} - ${c.name}',
          children: [
            TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    g.observation,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in c.pupils.where(
                        (p) => g.pupilIds.contains(p.id),
                      ))
                        TeachingTag(p.name),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(
                      store.text(
                        'Edit study group',
                        'Sunting kumpulan belajar',
                      ),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupFormPage(
                          store: store,
                          classId: c.id,
                          initial: g,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AssignmentActions(store: store, target: target),
            const SizedBox(height: 24),
            teachingSection(
              store.text('Study group assignments', 'Tugasan kumpulan belajar'),
            ),
            AssignedWorkList(store: store, target: target),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(
                store.text(
                  'Suggested teaching material',
                  'Cadangan bahan pengajaran',
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      GroupMaterialPage(store: store, groupId: g.id),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class GroupFormPage extends StatefulWidget {
  const GroupFormPage({
    super.key,
    required this.store,
    required this.classId,
    this.initial,
  });
  final TeachingStore store;
  final String classId;
  final TeachingGroup? initial;
  @override
  State<GroupFormPage> createState() => _GroupFormPageState();
}

class _GroupFormPageState extends State<GroupFormPage> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _note = TextEditingController(
    text: widget.initial?.observation ?? '',
  );
  late final _selected = {...?widget.initial?.pupilIds}
      .where(
        (id) => widget.store
            .classById(widget.classId)!
            .pupils
            .any((p) => p.id == id),
      )
      .toSet();
  final _id = teachingId('group');
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _selected.isEmpty) {
      setState(
        () => _error = 'Give the group a name and select at least one pupil.',
      );
      return;
    }
    setState(() => _saving = true);
    final group = TeachingGroup(
      id: widget.initial?.id ?? _id,
      classId: widget.classId,
      name: _name.text.trim(),
      pupilIds: _selected.toList(),
      observation: _note.text.trim().isEmpty
          ? teachingCopy(widget.store, 'Not yet sure - needs investigation')
          : _note.text.trim(),
      skillId: widget.initial?.skillId,
      assessmentId: widget.initial?.assessmentId,
    );
    final saved = await widget.store.putGroup(group);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.pop(context, group);
    } else {
      setState(() => _error = 'This group could not be saved. Please retry.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final classroom = widget.store.classById(widget.classId)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initial == null
              ? teachingCopy(widget.store, 'Create a group')
              : teachingCopy(widget.store, 'Edit group'),
        ),
      ),
      body: TeachingPageBody(
        title: teachingCopy(widget.store, 'Who needs this support?'),
        subtitle: teachingCopy(
          widget.store,
          'Record your observation. Leave the difficulty blank if you are not yet sure.',
        ),
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: teachingCopy(widget.store, 'Group name'),
              hintText: teachingCopy(
                widget.store,
                'For example, Fraction addition support',
              ),
            ),
          ),
          SizedBox(height: 14),
          TextField(
            controller: _note,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: teachingCopy(widget.store, 'Observed difficulty'),
              hintText: teachingCopy(
                widget.store,
                'Optional teacher observation',
              ),
            ),
          ),
          SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final template in teachingTemplates)
                ActionChip(
                  label: Text(template.title),
                  onPressed: () =>
                      setState(() => _note.text = template.observation),
                ),
            ],
          ),
          SizedBox(height: 16),
          teachingSection(
            '${_selected.length} pupils selected',
            action: TextButton(
              onPressed: () => setState(() {
                if (_selected.length == classroom.pupils.length) {
                  _selected.clear();
                } else {
                  _selected.addAll(classroom.pupils.map((p) => p.id));
                }
              }),
              child: Text(
                _selected.length == classroom.pupils.length
                    ? teachingCopy(widget.store, 'Clear selection')
                    : teachingCopy(widget.store, 'Select all'),
              ),
            ),
          ),
          TeachingCard(
            padding: EdgeInsets.all(4),
            child: Column(
              children: [
                for (final pupil in classroom.pupils)
                  CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(pupil.name),
                    value: _selected.contains(pupil.id),
                    onChanged: (value) => setState(() {
                      if (value == true) {
                        _selected.add(pupil.id);
                      } else {
                        _selected.remove(pupil.id);
                      }
                    }),
                  ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: AppColors.dangerInk),
              ),
            ),
          SizedBox(height: 18),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving
                  ? teachingCopy(widget.store, 'Saving…')
                  : teachingCopy(widget.store, 'Save group'),
            ),
          ),
        ],
      ),
    );
  }
}

class SelectTeachingGroupPage extends StatelessWidget {
  const SelectTeachingGroupPage({super.key, required this.store});
  final TeachingStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(teachingCopy(store, 'Choose a teaching group')),
      ),
      body: TeachingPageBody(
        title: teachingCopy(store, 'Use this pack with a group'),
        subtitle:
            'Choose an existing group, or create one from a class roster.',
        children: [
          for (final group in store.groups)
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: TeachingCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(group.name),
                  subtitle: Text(
                    '${store.classById(group.classId)?.name ?? ''} · ${group.pupilIds.length} pupils',
                  ),
                  trailing: Icon(Icons.arrow_forward),
                  onTap: () => Navigator.pop(context, group),
                ),
              ),
            ),
          SizedBox(height: 12),
          teachingSection(teachingCopy(store, 'Set up a group')),
          for (final classroom in store.classes)
            Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: OutlinedButton.icon(
                icon: Icon(Icons.group_add_outlined),
                label: Text('Create group in ${classroom.name}'),
                onPressed: () async {
                  final group = await Navigator.push<TeachingGroup>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          GroupFormPage(store: store, classId: classroom.id),
                    ),
                  );
                  if (context.mounted && group != null) {
                    Navigator.pop(context, group);
                  }
                },
              ),
            ),
          OutlinedButton.icon(
            icon: Icon(Icons.add),
            label: Text(teachingCopy(store, 'Add a class')),
            onPressed: () async {
              final classroom = await Navigator.push<TeachingClass>(
                context,
                MaterialPageRoute(
                  builder: (_) => ClassRosterForm(store: store),
                ),
              );
              if (!context.mounted || classroom == null) return;
              final group = await Navigator.push<TeachingGroup>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      GroupFormPage(store: store, classId: classroom.id),
                ),
              );
              if (context.mounted && group != null) {
                Navigator.pop(context, group);
              }
            },
          ),
          if (store.classes.isEmpty)
            TextButton(
              onPressed: store.addSampleClass,
              child: Text('Try a sample class first'),
            ),
        ],
      ),
    ),
  );
}
