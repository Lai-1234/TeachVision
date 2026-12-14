export 'assessment_home.dart';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';
import '../../theme/app_theme.dart';
import '../teaching/class_pages.dart';
import '../teaching/pack_detail_page.dart';
import '../teaching/progress_pages.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'review_coordinator.dart';
import '../teaching/workflow_help.dart';
import 'assessment_setup.dart';
import 'assessment_progress.dart';
import 'assessment_reference.dart';
import 'pupil_results_page.dart';
import 'assessment_models.dart';
import 'assessment_marking_page.dart';
import 'curriculum_catalog.dart';
import 'evidence_repository.dart';
import 'marks_import.dart';
import 'research_packs.dart';
import 'assessment_pdf.dart';
import 'analysis_snapshot.dart';
import 'analysis_visuals.dart';
import '../mastery/tp_pages.dart';
import '../mastery/tp_widgets.dart';

void assessmentPush(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
String _t(TeachingStore s, String en, String ms) => s.text(en, ms);
Future<void> shareAssessmentReport(
  BuildContext context,
  TeachingStore store,
  ClassAssessment exam, {
  String? pupilId,
}) async {
  try {
    await Printing.sharePdf(
      bytes: await buildAssessmentReport(exam, pupilId: pupilId),
      filename:
          'teachvision_${exam.id}${pupilId == null ? '' : '_$pupilId'}.pdf',
    );
  } catch (_) {
    if (context.mounted) {
      teachingMessage(
        context,
        _t(
          store,
          'Report could not be exported. Retry.',
          'Laporan tidak dapat dieksport. Cuba semula.',
        ),
      );
    }
  }
}

Future<void> startAssessment(BuildContext context, TeachingStore store) async {
  if (!store.classes.any((c) => store.visibleClass(c.id))) {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ClassRosterForm(store: store)),
    );
    if (!context.mounted ||
        !store.classes.any((c) => store.visibleClass(c.id))) {
      return;
    }
  }
  if (context.mounted) assessmentPush(context, NewAssessmentPage(store: store));
}

class AssessmentsPage extends StatelessWidget {
  const AssessmentsPage({
    super.key,
    required this.store,
    this.requiredOnly = false,
  });
  final TeachingStore store;
  final bool requiredOnly;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(
          requiredOnly
              ? _t(store, 'Required reviews', 'Semakan wajib')
              : _t(store, 'My assessments', 'Pentaksiran saya'),
        ),
      ),
      body: TeachingPageBody(
        title: _t(store, 'Assessments', 'Pentaksiran'),
        subtitle: _t(
          store,
          'Original marks stay separate from AI findings and follow-up results.',
          'Markah asal berasingan daripada dapatan AI dan keputusan susulan.',
        ),
        children: [
          FilledButton.icon(
            onPressed: () => startAssessment(context, store),
            icon: const Icon(Icons.add),
            label: Text(_t(store, 'New assessment', 'Pentaksiran baharu')),
          ),
          const SizedBox(height: 20),
          if (store.assessments.isEmpty)
            TeachingEmpty(
              icon: Icons.fact_check_outlined,
              title: _t(
                store,
                'Use an exam you have already marked',
                'Gunakan ujian yang telah ditanda',
              ),
              body: _t(
                store,
                'Enter marks manually or paste/import a results table.',
                'Masukkan markah secara manual atau tampal/import jadual keputusan.',
              ),
            ),
          for (final a in store.assessments.where(
            (a) =>
                !requiredOnly || a.reviewedRequired < a.requiredReviews.length,
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TeachingCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    a.name.isEmpty
                        ? _t(
                            store,
                            'Untitled assessment',
                            'Pentaksiran tanpa tajuk',
                          )
                        : a.name,
                  ),
                  subtitle: Text(
                    a.setupComplete
                        ? '${_t(store, 'Created', 'Dicipta')} ${teachingDateTime(a.createdAt)}\n${_t(store, 'Due', 'Tarikh akhir')}: ${a.dueAt == null ? '-' : teachingDateTime(a.dueAt!)}'
                        : _t(
                            store,
                            'Draft - continue setup',
                            'Draf - sambung persediaan',
                          ),
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => assessmentPush(
                    context,
                    !a.setupComplete
                        ? AssessmentSetupPage(store: store, id: a.id)
                        : AssessmentDetailPage(
                            store: store,
                            id: a.id,
                            requiredOnly: requiredOnly,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class NewAssessmentPage extends StatelessWidget {
  const NewAssessmentPage({super.key, required this.store});
  final TeachingStore store;
  @override
  Widget build(BuildContext context) => AssessmentSetupPage(store: store);
}

class AssessmentDetailPage extends StatelessWidget {
  const AssessmentDetailPage({
    super.key,
    required this.store,
    required this.id,
    this.requiredOnly = false,
  });
  final TeachingStore store;
  final String id;
  final bool requiredOnly;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final a = store.assessment(id);
      if (!a.setupComplete) {
        return Scaffold(
          appBar: AppBar(
            title: Text(_t(store, 'Assessment draft', 'Draf pentaksiran')),
          ),
          body: TeachingPageBody(
            title: a.name,
            subtitle: '',
            children: [
              FilledButton(
                onPressed: () => assessmentPush(
                  context,
                  AssessmentSetupPage(store: store, id: id),
                ),
                child: Text(_t(store, 'Continue setup', 'Sambung persediaan')),
              ),
            ],
          ),
        );
      }
      final progress = AssessmentProgress(a);
      final pending = a.pupils
          .where(
            (p) =>
                a.result(p.id).status != ResultStatus.absent &&
                (a.band(p.id) == ScoreBand.notAssessed ||
                    a.result(p.id).marking['state'] != 'confirmed'),
          )
          .firstOrNull;
      final unmarked = progress.unmarked > 0;
      void mark() => assessmentPush(
        context,
        AssessmentMarkingPage(
          store: store,
          examId: a.id,
          pupilId: (pending ?? a.pupils.first).id,
        ),
      );
      void results() =>
          assessmentPush(context, PupilResultsPage(store: store, examId: a.id));
      final questions = referenceQuestions(store, a);
      return Scaffold(
        appBar: AppBar(title: Text(_t(store, 'Assessment', 'Pentaksiran'))),
        body: TeachingPageBody(
          title: a.name,
          subtitle: [
            store.classById(a.classId)?.name ?? '',
            if (a.studyGroupName != null) a.studyGroupName!,
            '${a.pupils.length} ${_t(store, 'pupils', 'murid')}',
            if (questions.isNotEmpty)
              '${questions.length} ${_t(store, 'questions', 'soalan')}',
            '${a.maximum} ${_t(store, 'marks', 'markah')}',
          ].where((v) => v.isNotEmpty).join(' / '),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined, size: 20),
              title: Text(
                a.dueAt == null
                    ? _t(store, 'Set due date', 'Tetapkan tarikh akhir')
                    : '${_t(store, 'Due', 'Tarikh akhir')} ${teachingDateTime(a.dueAt!)}',
                style: const TextStyle(fontSize: 14),
              ),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () async {
                final due = await pickTeachingDueDate(context, a.dueAt);
                if (due != null) {
                  await store.putAssessment(a.copyWith(dueAt: due));
                }
              },
            ),
            Text(
              '${_t(store, 'Marked pupils', 'Murid bermarkah')}: ${a.scoredCount}/${a.pupils.length}',
              style: AppType.supporting,
            ),
            if (progress.absent > 0)
              Text(
                '${_t(store, 'Absent', 'Tidak hadir')}: ${progress.absent}',
                style: AppType.supporting,
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: Key(unmarked ? 'edit-marks' : 'assessment-view-results'),
                onPressed: a.pupils.isEmpty
                    ? null
                    : unmarked
                    ? mark
                    : results,
                icon: Icon(
                  unmarked ? Icons.rate_review_outlined : Icons.people_outline,
                ),
                label: Text(
                  unmarked
                      ? _t(store, 'Mark pupil work', 'Tanda kerja murid')
                      : _t(store, 'View results', 'Lihat keputusan'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key(unmarked ? 'assessment-view-results' : 'edit-marks'),
                onPressed: a.pupils.isEmpty
                    ? null
                    : unmarked
                    ? results
                    : mark,
                icon: Icon(
                  unmarked ? Icons.people_outline : Icons.rate_review_outlined,
                ),
                label: Text(
                  unmarked
                      ? _t(store, 'View results', 'Lihat keputusan')
                      : _t(store, 'Mark pupil work', 'Tanda kerja murid'),
                ),
              ),
            ),
            TextButton(
              key: const Key('bulk-marks'),
              onPressed: () => assessmentPush(
                context,
                ResultsMethodPage(store: store, id: id),
              ),
              child: Text(
                _t(store, 'Enter / import marks', 'Masukkan / import markah'),
              ),
            ),
            if (a.skillIds.isEmpty)
              OutlinedButton.icon(
                onPressed: () => assessmentPush(
                  context,
                  MissingAssessmentScopePage(store: store, examId: a.id),
                ),
                icon: const Icon(Icons.topic_outlined),
                label: Text(
                  _t(
                    store,
                    'Set assessment topic/skills once',
                    'Tetapkan topik/kemahiran sekali',
                  ),
                ),
              ),
            const SizedBox(height: 12),
            TeachingCard(
              child: ExpansionTile(
                key: const Key('assessment-setup-reference'),
                tilePadding: EdgeInsets.zero,
                title: Text(
                  _t(store, 'Assessment setup', 'Persediaan pentaksiran'),
                ),
                subtitle: Text(
                  _t(store, 'Confirmed', 'Disahkan'),
                  style: AppType.supporting,
                ),
                children: [
                  for (final entry in [
                    (_t(store, 'Question paper', 'Kertas soalan'), false),
                    (_t(store, 'Answer scheme', 'Skema jawapan'), true),
                    (
                      _t(store, 'Marking reference', 'Rujukan pemarkahan'),
                      true,
                    ),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(entry.$1),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                      onTap: () => openMarkingReference(
                        context,
                        store,
                        a,
                        answers: entry.$2,
                      ),
                    ),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      _t(
                        store,
                        'Assessment information',
                        'Maklumat pentaksiran',
                      ),
                    ),
                    children: [
                      Text(
                        '${_t(store, 'Created', 'Dicipta')}: ${teachingDateTime(a.createdAt)}',
                      ),
                      Text(
                        '${_t(store, 'Maximum mark', 'Markah penuh')}: ${a.maximum}',
                      ),
                      Text(
                        a.skillIds
                            .map(
                              (id) =>
                                  curriculumSkill(
                                    id,
                                  )?.label(a.settings.language) ??
                                  id,
                            )
                            .join('\n'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            teachingSection(_t(store, 'Pupil work', 'Kerja murid')),
            TeachingCard(
              child: Column(
                children: [
                  for (final p in a.pupils.where(
                    (p) => !requiredOnly || a.band(p.id) == ScoreBand.priority,
                  ))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(p.name, style: const TextStyle(fontSize: 15)),
                      subtitle: needsTeacherReview(a, p.id)
                          ? Text(
                              _t(store, 'Review needed', 'Perlu disemak'),
                              style: AppType.supporting,
                            )
                          : null,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            a.result(p.id).status == ResultStatus.absent
                                ? _t(store, 'Absent', 'Tidak hadir')
                                : a.result(p.id).marks == null
                                ? _t(store, 'Not marked', 'Belum ditanda')
                                : '${a.result(p.id).marks}/${a.maximum}',
                          ),
                          const Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                      onTap: () => assessmentPush(
                        context,
                        AssessmentMarkingPage(
                          store: store,
                          examId: a.id,
                          pupilId: p.id,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class ResultsMethodPage extends StatelessWidget {
  const ResultsMethodPage({super.key, required this.store, required this.id});
  final TeachingStore store;
  final String id;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t(store, 'Results', 'Keputusan'))),
    body: TeachingPageBody(
      title: _t(
        store,
        'How will you enter results?',
        'Bagaimanakah anda memasukkan keputusan?',
      ),
      subtitle: _t(
        store,
        'Keep the original marked results. Missing or absent is not zero.',
        'Kekalkan keputusan bertanda asal. Tiada markah atau tidak hadir bukan sifar.',
      ),
      children: [
        FilledButton.icon(
          key: const Key('results-manual'),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => MarkEntryPage(store: store, id: id),
            ),
          ),
          icon: const Icon(Icons.edit_note),
          label: Text(
            _t(store, 'Enter marks manually', 'Masukkan markah secara manual'),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('results-import'),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => MarksImportPage(store: store, id: id),
            ),
          ),
          icon: const Icon(Icons.upload_file),
          label: Text(
            _t(store, 'Paste / import results', 'Tampal / import keputusan'),
          ),
        ),
      ],
    ),
  );
}

String _mime(String name) {
  final ext = name.toLowerCase().split('.').last;
  return switch (ext) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}

String _resultDisplay(ClassAssessment a, String id) {
  final r = a.result(id);
  if (a.band(id) == ScoreBand.notAssessed) {
    return r.status == ResultStatus.absent
        ? a.settings.text('Absent', 'Tidak hadir')
        : a.settings.text('Not assessed', 'Belum ditaksir');
  }
  final percent =
      ExactMark.parse(r.marks!).value / ExactMark.parse(a.maximum).value * 100;
  return '${r.marks}/${a.maximum} (${percent.toStringAsFixed(2)}%) · ${bandLabel(a.band(id), a.settings)}';
}

class MarkEntryPage extends StatefulWidget {
  const MarkEntryPage({super.key, required this.store, required this.id});
  final TeachingStore store;
  final String id;
  @override
  State<MarkEntryPage> createState() => _MarkEntryPageState();
}

class _MarkEntryPageState extends State<MarkEntryPage> {
  late final _exam = widget.store.assessment(widget.id);
  late final _marks = {
    for (final p in _exam.pupils)
      p.id: TextEditingController(text: _exam.result(p.id).marks ?? ''),
  };
  late final _statuses = {
    for (final p in _exam.pupils) p.id: _exam.result(p.id).status,
  };
  String? _error;
  bool _saving = false;
  @override
  void dispose() {
    for (final c in _marks.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    try {
      final a = widget.store.assessment(widget.id);
      final result = {...a.results};
      for (final p in a.pupils) {
        final raw = _marks[p.id]!.text.trim(), status = _statuses[p.id]!;
        scoreBand(raw.isEmpty ? null : raw, a.maximum, status);
        result[p.id] = changedMark(
          a.result(p.id),
          raw.isEmpty ? null : raw,
          status,
        );
      }
      setState(() => _saving = true);
      final ok = await widget.store.putAssessment(a.copyWith(results: result));
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context);
      } else {
        setState(() => _error = widget.store.saveError);
      }
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t(s, 'Enter marks', 'Masukkan markah')),
        actions: [
          TextButton(
            key: const Key('save-marks'),
            onPressed: _saving ? null : _save,
            child: Text(_t(s, 'Save', 'Simpan')),
          ),
        ],
      ),
      body: TeachingPageBody(
        title: _t(
          s,
          'Keep the original exam marks',
          'Kekalkan markah ujian asal',
        ),
        subtitle: _t(
          s,
          'Blank is unmarked. Exactly 40% is consolidation; 70% is extension.',
          'Kosong bermaksud belum ditanda. Tepat 40% ialah pengukuhan; 70% ialah pengayaan.',
        ),
        children: [
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
          for (final p in _exam.pupils)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TeachingCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      p.id,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: ValueKey('mark-${p.id}'),
                      controller: _marks[p.id],
                      enabled: _statuses[p.id] != ResultStatus.absent,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText:
                            '${_t(s, 'Mark', 'Markah')} / ${_exam.maximum}',
                      ),
                      onChanged: (v) {
                        setState(
                          () => _statuses[p.id] = v.trim().isEmpty
                              ? ResultStatus.unmarked
                              : ResultStatus.marked,
                        );
                      },
                    ),
                    DropdownButtonFormField<ResultStatus>(
                      key: ValueKey('${p.id}-${_statuses[p.id]}'),
                      initialValue: _statuses[p.id],
                      decoration: InputDecoration(
                        labelText: _t(s, 'Status', 'Status'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: ResultStatus.marked,
                          child: Text(_t(s, 'Marked', 'Ditanda')),
                        ),
                        DropdownMenuItem(
                          value: ResultStatus.absent,
                          child: Text(_t(s, 'Absent', 'Tidak hadir')),
                        ),
                        DropdownMenuItem(
                          value: ResultStatus.unmarked,
                          child: Text(_t(s, 'Unmarked', 'Belum ditanda')),
                        ),
                      ],
                      onChanged: (v) => setState(() {
                        _statuses[p.id] = v!;
                        if (v != ResultStatus.marked) _marks[p.id]!.clear();
                      }),
                    ),
                  ],
                ),
              ),
            ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_t(s, 'Save marks', 'Simpan markah')),
          ),
        ],
      ),
    );
  }
}

class MarksImportPage extends StatefulWidget {
  const MarksImportPage({super.key, required this.store, required this.id});
  final TeachingStore store;
  final String id;
  @override
  State<MarksImportPage> createState() => _MarksImportPageState();
}

class _MarksImportPageState extends State<MarksImportPage> {
  final _input = TextEditingController();
  List<MarkImportRow> _rows = [];
  String? _error;
  bool _saving = false;
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _preview() {
    try {
      setState(() {
        _rows = previewMarks(_input.text, widget.store.assessment(widget.id));
        _error = null;
      });
    } on FormatException catch (e) {
      setState(() {
        _rows = [];
        _error = e.message;
      });
    }
  }

  Future<void> _file() async {
    try {
      final f = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
        withData: true,
      );
      if (f == null) return;
      final bytes = f.files.single.bytes;
      if (bytes == null || bytes.length > 1024 * 1024) {
        throw const FormatException('Use a UTF-8 CSV/TXT up to 1 MB.');
      }
      _input.text = utf8.decode(bytes);
      _preview();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _template() async {
    final a = widget.store.assessment(widget.id),
        rows = [
          ['Pupil ID', 'Name', 'Mark', 'Status'],
          for (final p in widget.store.assessment(widget.id).pupils)
            [p.id, p.name, '', 'unmarked'],
        ];
    await FilePicker.platform.saveFile(
      fileName: '${a.id}_marks.csv',
      type: FileType.custom,
      allowedExtensions: ['csv'],
      bytes: Uint8List.fromList(
        utf8.encode(const ListToCsvConverter().convert(rows)),
      ),
    );
  }

  Future<void> _apply() async {
    setState(() => _saving = true);
    final a = widget.store.assessment(widget.id),
        results = {...widget.store.assessment(widget.id).results};
    for (final row in _rows) {
      results[row.pupilId!] = changedMark(
        a.result(row.pupilId!),
        row.marks,
        row.status,
        origin: 'import',
      );
    }
    final ok = await widget.store.putAssessment(a.copyWith(results: results));
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = widget.store.saveError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return Scaffold(
      appBar: AppBar(title: Text(_t(s, 'Import results', 'Import keputusan'))),
      body: TeachingPageBody(
        title: _t(s, 'Preview before applying', 'Pratonton sebelum simpan'),
        subtitle: _t(
          s,
          'CSV or spreadsheet paste. Use Pupil ID for repeated names. Reimport updates this exam; it does not create pupils.',
          'CSV atau tampalan hamparan. Gunakan ID Murid bagi nama sama. Import semula mengemas kini ujian ini.',
        ),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _template,
                child: Text(_t(s, 'Download template', 'Muat turun templat')),
              ),
              OutlinedButton(
                onPressed: _file,
                child: Text(_t(s, 'Choose CSV / TXT', 'Pilih CSV / TXT')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('marks-import'),
            controller: _input,
            minLines: 6,
            maxLines: 12,
            decoration: const InputDecoration(
              hintText: 'Name,Mark,Status\nAina,19,marked\nBen,,absent',
            ),
            onChanged: (_) => setState(() => _rows = []),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _preview,
            child: Text(_t(s, 'Preview rows', 'Pratonton baris')),
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
          for (final r in _rows)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                r.valid ? Icons.check_circle_outline : Icons.error_outline,
                color: r.valid ? AppColors.teal : AppColors.danger,
              ),
              title: Text('${r.line}. ${r.label}'),
              subtitle: Text(
                r.valid ? '${r.marks ?? '—'} · ${r.status.name}' : r.error,
              ),
            ),
          if (_rows.isNotEmpty)
            FilledButton(
              key: const Key('apply-import'),
              onPressed: _saving || _rows.any((r) => !r.valid) ? null : _apply,
              child: Text(
                _t(
                  s,
                  'Apply ${_rows.length} results',
                  'Simpan ${_rows.length} keputusan',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PupilReviewPage extends StatefulWidget {
  const PupilReviewPage({
    super.key,
    required this.store,
    required this.examId,
    required this.pupilId,
    this.analysisMode = false,
  });
  final TeachingStore store;
  final String examId, pupilId;
  final bool analysisMode;
  @override
  State<PupilReviewPage> createState() => _PupilReviewPageState();
}

class _PupilReviewPageState extends State<PupilReviewPage> {
  late final _files = createEvidenceRepository();
  late final _note = TextEditingController(
    text: widget.store
        .assessment(widget.examId)
        .result(widget.pupilId)
        .reviewNote,
  );
  List<ScanFinding>? _findings;
  String? _seenAttempt;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  ClassAssessment get _exam => widget.store.assessment(widget.examId);
  PupilResult get _result => _exam.result(widget.pupilId);
  Future<void> _add(bool camera) async {
    if (_working) return;
    final preparation = Stopwatch()..start();
    try {
      setState(() => _busy = true);
      final picked = <({String name, Uint8List bytes})>[];
      if (camera) {
        final image = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: 1800,
          maxHeight: 1800,
          imageQuality: 75,
        );
        if (image != null) {
          picked.add((name: image.name, bytes: await image.readAsBytes()));
        }
      } else {
        final images = await ImagePicker().pickMultiImage(
          maxWidth: 1800,
          maxHeight: 1800,
          imageQuality: 75,
        );
        for (final image in images) {
          picked.add((name: image.name, bytes: await image.readAsBytes()));
        }
      }
      if (picked.isEmpty) return;
      developer.log(
        'selection_and_image_preparation_ms=${preparation.elapsedMilliseconds} images=${picked.length} bytes=${picked.fold<int>(0, (n, f) => n + f.bytes.length)}',
        name: 'teachvision.review.client',
      );
      final localSave = Stopwatch()..start();
      if (_result.files.length + picked.length > 8) {
        throw const FormatException(
          'Use at most eight pupil-work images. / Maksimum lapan imej kerja murid.',
        );
      }
      final refs = <EvidenceFile>[];
      for (final f in picked) {
        if (f.bytes.isEmpty || f.bytes.length > 10 * 1024 * 1024) {
          throw const FormatException(
            'Each image must be nonempty and at most 10 MB.',
          );
        }
        final ref = EvidenceFile(
          id: teachingId('scan'),
          name: f.name,
          mime: _mime(f.name),
          size: f.bytes.length,
        );
        await _files.put(widget.store.scope, ref.id, f.bytes);
        refs.add(ref);
      }
      final r = _result;
      final saved = await widget.store.putResult(
        widget.examId,
        r.copyWith(
          files: [...r.files, ...refs],
          stage: ScanStage.uploaded,
          clearReview: true,
          findings: [],
          needs: r.needs.where((n) => n.origin != 'scan').toList(),
          error: '',
          reviewNote: '',
        ),
      );
      if (!saved) {
        throw StateError(
          'Files are in memory but not saved. Retry saving before AI review. / Fail belum disimpan. Cuba simpan semula sebelum semakan AI.',
        );
      }
      _findings = null;
      _note.clear();
      developer.log(
        'local_evidence_save_ms=${localSave.elapsedMilliseconds}',
        name: 'teachvision.review.client',
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _view(EvidenceFile file) async {
    final bytes = await _files.get(widget.store.scope, file.id);
    if (!mounted) return;
    if (bytes == null) {
      teachingMessage(
        context,
        _t(
          widget.store,
          'File unavailable: attach it again.',
          'Fail tiada: lampirkan semula.',
        ),
      );
      return;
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
                  errorBuilder: (_, _, _) =>
                      const Text('Image could not be displayed.'),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t(widget.store, 'Close', 'Tutup')),
            ),
          ],
        ),
      ),
    );
  }

  bool get _working =>
      _busy ||
      widget.store.reviews.attempt(widget.examId, widget.pupilId)?.busy == true;

  Future<void> _analyse() async {
    if (_working) return;
    if (_result.stage == ScanStage.failed &&
        widget.store.reviews.attempt(widget.examId, widget.pupilId)?.phase !=
            ReviewPhase.saveFailed) {
      final retry = await teachingConfirm(
        context,
        title: _t(
          widget.store,
          'Retry saved work?',
          'Cuba semula kerja tersimpan?',
        ),
        message: _t(
          widget.store,
          'An interrupted request may still be processing on the server. Retrying sends another request. Your saved files and original marks remain available.',
          'Permintaan terputus mungkin masih diproses pada pelayan. Cuba semula menghantar permintaan baharu. Fail dan markah asal kekal disimpan.',
        ),
        confirmLabel: _t(
          widget.store,
          'Retry AI review',
          'Cuba semakan AI semula',
        ),
        cancelLabel: _t(widget.store, 'Wait', 'Tunggu'),
      );
      if (!retry || !mounted || _working) return;
    }
    setState(() {
      _findings = null;
      _error = null;
    });
    await widget.store.reviews.start(widget.examId, widget.pupilId, _files);
    if (mounted) setState(() => _findings = null);
  }

  Future<void> _review() async {
    if (_working) return;
    try {
      if (_note.text.trim().isEmpty) {
        throw StateError(
          _t(
            widget.store,
            'Record your review scope and decision.',
            'Rekod skop dan keputusan semakan.',
          ),
        );
      }
      final confirmed = await teachingConfirm(
        context,
        title: _t(widget.store, 'Save teacher review?', 'Simpan semakan guru?'),
        message: _t(
          widget.store,
          'Confirm that all relevant pages are readable and you have checked each selected learning need. Your original mark will not change.',
          'Sahkan semua halaman berkaitan jelas dan setiap keperluan terpilih telah disemak. Markah asal tidak berubah.',
        ),
        confirmLabel: _t(widget.store, 'Save review', 'Simpan semakan'),
        cancelLabel: _t(widget.store, 'Cancel', 'Batal'),
      );
      if (!confirmed || !mounted) return;
      setState(() => _busy = true);
      final ok = await widget.store.reviewResult(
        widget.examId,
        widget.pupilId,
        _findings ?? _result.findings,
        _note.text,
      );
      if (!mounted) return;
      if (ok) {
        teachingMessage(
          context,
          _t(
            widget.store,
            'Review saved. Original mark unchanged.',
            'Semakan disimpan. Markah asal dikekalkan.',
          ),
        );
      } else {
        setState(() => _error = widget.store.saveError);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final s = widget.store,
          a = _exam,
          r = _result,
          p = a.pupils.firstWhere((p) => p.id == widget.pupilId);
      final task = s.reviews.attempt(widget.examId, widget.pupilId);
      if (_seenAttempt != task?.id) {
        _seenAttempt = task?.id;
        _findings = null;
      }
      final findings = _findings ?? r.findings;
      final ready =
          task == null ||
          [
            ReviewPhase.complete,
            ReviewPhase.failed,
            ReviewPhase.stale,
          ].contains(task.phase);
      return Scaffold(
        appBar: AppBar(title: Text(p.name)),
        body: TeachingPageBody(
          title: p.name,
          subtitle: _resultDisplay(a, p.id),
          children: [
            TeachingTag(
              task?.phase == ReviewPhase.saveFailed
                  ? _t(
                      s,
                      'AI responded; save needed',
                      'AI telah memberi respons; perlu simpan',
                    )
                  : a.band(p.id) == ScoreBand.notAssessed
                  ? _t(
                      s,
                      'No mark recorded; scan requirement not determined',
                      'Markah belum direkod; keperluan imbasan belum ditentukan',
                    )
                  : a.band(p.id) == ScoreBand.priority || r.files.isNotEmpty
                  ? stageLabel(r.stage, s.settings)
                  : _t(
                      s,
                      'Scan optional; record weak skills',
                      'Imbasan pilihan; rekod kemahiran lemah',
                    ),
            ),
            const SizedBox(height: 12),
            if (r.stage == ScanStage.reviewed && !_working)
              FilledButton.icon(
                key: const Key('review-view-needs'),
                onPressed: () => assessmentPush(
                  context,
                  AssessmentAnalysisPage(store: s, initialId: a.id),
                ),
                icon: const Icon(Icons.insights),
                label: Text(
                  _t(
                    s,
                    'View needs and suggested groups',
                    'Lihat keperluan dan cadangan kumpulan',
                  ),
                ),
              ),
            OutlinedButton.icon(
              key: const Key('pupil-record-tp'),
              onPressed: () => assessmentPush(
                context,
                TpReviewPage(
                  store: s,
                  classId: a.classId,
                  pupilId: p.id,
                  examId: a.id,
                  initialSkillIds: a.skillIds.isNotEmpty
                      ? a.skillIds
                      : r.needs.map((n) => n.skillId).toList(),
                ),
              ),
              icon: const Icon(Icons.rate_review_outlined),
              label: Text(_t(s, 'Review and record TP', 'Semak dan rekod TP')),
            ),
            TextButton(
              onPressed: () => assessmentPush(
                context,
                TpPupilPage(store: s, classId: a.classId, pupilId: p.id),
              ),
              child: Text(
                _t(s, 'TP records and history', 'Rekod dan sejarah TP'),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => assessmentPush(
                context,
                WeaknessNotesPage(store: s, examId: a.id, pupilId: p.id),
              ),
              icon: const Icon(Icons.edit_note),
              label: Text(
                _t(s, 'Weak topics and remarks', 'Topik lemah dan catatan'),
              ),
            ),
            if (a.band(p.id) == ScoreBand.priority)
              Text(
                _t(
                  s,
                  'Remarks do not replace the required scan.',
                  'Catatan tidak menggantikan imbasan wajib.',
                ),
                style: const TextStyle(color: AppColors.muted),
              ),
            const SizedBox(height: 18),
            teachingSection(
              _t(s, 'Marked pupil work', 'Kerja murid yang telah ditanda'),
            ),
            Text(
              _t(
                s,
                'Add all pages needed for your review, in order. Images are saved on this device.',
                'Tambah semua halaman mengikut urutan. Imej disimpan pada peranti ini.',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _working ? null : () => _add(true),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(_t(s, 'Take photo', 'Ambil foto')),
                ),
                OutlinedButton.icon(
                  onPressed: _working ? null : () => _add(false),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(_t(s, 'Choose images', 'Pilih imej')),
                ),
              ],
            ),
            for (var i = 0; i < r.files.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${i + 1}. ${r.files[i].name}'),
                subtitle: Text('${(r.files[i].size / 1024).round()} KB'),
                onTap: () => _view(r.files[i]),
                trailing: IconButton(
                  tooltip: _t(s, 'Remove image', 'Buang imej'),
                  onPressed: _working
                      ? null
                      : () async {
                          final refs = List<EvidenceFile>.of(r.files)
                            ..removeAt(i);
                          await s.putResult(
                            a.id,
                            r.copyWith(
                              files: refs,
                              stage: refs.isEmpty
                                  ? ScanStage.needed
                                  : ScanStage.uploaded,
                              clearReview: true,
                              findings: [],
                              needs: r.needs
                                  .where((n) => n.origin != 'scan')
                                  .toList(),
                              reviewNote: '',
                              error: '',
                            ),
                          );
                          if (mounted) {
                            setState(() {
                              _findings = null;
                            });
                          }
                        },
                  icon: const Icon(Icons.close),
                ),
              ),
            WorkflowHelp(
              store: s,
              title: s.text('How work review works', 'Cara semakan kerja'),
              english:
                  'Attach marked work, run AI review, then check the visible evidence and select supported learning needs. Save your teacher review. AI does not change marks or record TP.',
              malay:
                  'Lampirkan kerja bertanda, jalankan semakan AI, kemudian semak bukti dan pilih keperluan yang disokong. Simpan semakan guru. AI tidak mengubah markah atau merekod TP.',
            ),
            ...[
              if (!a.hasPaper || !a.hasScheme)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    _t(
                      s,
                      'Attach the exam question paper and answer scheme from the assessment page before AI review.',
                      'Lampirkan kertas soalan dan skema jawapan pada halaman pentaksiran sebelum analisis AI.',
                    ),
                    style: const TextStyle(color: AppColors.amberInk),
                  ),
                ),
              FilledButton.icon(
                key: const Key('analyse-scan'),
                onPressed:
                    _working || r.files.isEmpty || !a.hasPaper || !a.hasScheme
                    ? null
                    : _analyse,
                icon: _working
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  task?.phase == ReviewPhase.saveFailed
                      ? _t(
                          s,
                          'Retry saving results',
                          'Cuba simpan hasil semula',
                        )
                      : _t(s, 'Analyse saved work', 'Analisis kerja tersimpan'),
                ),
              ),
              if (task != null && task.busy)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(switch (task.phase) {
                    ReviewPhase.preparing => _t(
                      s,
                      'Preparing saved files…',
                      'Menyediakan fail tersimpan…',
                    ),
                    ReviewPhase.waiting => _t(
                      s,
                      'Sending / waiting for AI. You can return to this pupil while this workspace stays open.',
                      'Menghantar / menunggu AI. Anda boleh kembali kepada murid ini selagi ruang kerja terbuka.',
                    ),
                    ReviewPhase.checking => _t(
                      s,
                      'Checking the AI response…',
                      'Menyemak respons AI…',
                    ),
                    _ => _t(
                      s,
                      'Saving results. Teacher review is not ready yet.',
                      'Menyimpan hasil. Semakan guru belum sedia.',
                    ),
                  }, key: const Key('review-progress')),
                ),
              if (task?.error != null)
                Text(
                  task!.error!,
                  key: const Key('review-task-error'),
                  style: const TextStyle(color: AppColors.dangerInk),
                ),
              if (task?.phase == ReviewPhase.stale)
                Text(
                  _t(
                    s,
                    'Work changed; the earlier AI response was not applied. Review the current saved files.',
                    'Kerja berubah; respons AI terdahulu tidak digunakan. Semak fail tersimpan semasa.',
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.dangerInk),
                  ),
                ),
              if (r.error.isNotEmpty &&
                  r.error != task?.error &&
                  r.stage == ScanStage.awaitingReview)
                Text(
                  _t(
                    s,
                    'Draft AI summary — not a confirmed learning need. Check the work and each finding before saving your review.',
                    'Ringkasan draf AI — bukan keperluan pembelajaran yang disahkan. Semak kerja dan setiap dapatan sebelum menyimpan semakan.',
                  ),
                  key: const Key('ai-summary-draft-label'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              if (r.error.isNotEmpty && r.error != task?.error)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(r.error),
                ),
              if (ready &&
                  [
                    ScanStage.awaitingReview,
                    ScanStage.reviewed,
                  ].contains(r.stage)) ...[
                const SizedBox(height: 16),
                teachingSection(_t(s, 'Review the evidence', 'Semak bukti')),
                Text(
                  _t(
                    s,
                    'Accept only supported learning needs. Correct the skill mapping or leave the finding unselected.',
                    'Terima keperluan yang disokong bukti sahaja. Betulkan padanan kemahiran atau jangan pilih dapatan.',
                  ),
                ),
                for (var i = 0; i < findings.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TeachingCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${findings[i].question} · ${_t(s, 'Image', 'Imej')} ${findings[i].page}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(findings[i].observed),
                          const SizedBox(height: 8),
                          Text(findings[i].interpretation),
                          if (findings[i].alternative.isNotEmpty)
                            Text(
                              '${_t(s, 'Alternative', 'Alternatif')}: ${findings[i].alternative}',
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          if (findings[i].check.isNotEmpty)
                            Text(
                              '${_t(s, 'Check', 'Semak')}: ${findings[i].check}',
                            ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue:
                                curriculumSkill(findings[i].skillId) == null
                                ? ''
                                : findings[i].skillId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: _t(
                                s,
                                'Curriculum skill',
                                'Kemahiran kurikulum',
                              ),
                            ),
                            items: [
                              DropdownMenuItem(
                                value: '',
                                child: Text(
                                  _t(
                                    s,
                                    'Not mapped / uncertain',
                                    'Tiada padanan / belum pasti',
                                  ),
                                ),
                              ),
                              for (final skill in curriculumSkills)
                                DropdownMenuItem(
                                  value: skill.id,
                                  child: Text(
                                    skill.label(s.settings.language),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (v) => setState(() {
                              _findings = List.of(findings);
                              _findings![i] = findings[i].copyWith(
                                skillId: v,
                                accepted: v!.isEmpty ? false : null,
                              );
                            }),
                          ),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              _t(
                                s,
                                'Confirm this learning need',
                                'Sahkan keperluan pembelajaran ini',
                              ),
                            ),
                            value: findings[i].accepted,
                            onChanged: findings[i].skillId.isEmpty
                                ? null
                                : (v) => setState(() {
                                    _findings = List.of(findings);
                                    _findings![i] = findings[i].copyWith(
                                      accepted: v,
                                    );
                                  }),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (findings.isEmpty)
                  Text(
                    _t(
                      s,
                      'No specific learning need was established. Record your review decision; this does not establish mastery.',
                      'Tiada keperluan khusus dikenal pasti. Rekod keputusan semakan; ini bukan bukti penguasaan.',
                    ),
                  ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('review-note'),
                  controller: _note,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: _t(
                      s,
                      'Review scope and decision',
                      'Skop dan keputusan semakan',
                    ),
                    hintText: _t(
                      s,
                      'For example: all 3 pages checked; Q4 needs a model-based check.',
                      'Contoh: semua 3 halaman disemak; Q4 perlu semakan menggunakan model.',
                    ),
                  ),
                ),
                FilledButton(
                  key: const Key('save-scan-review'),
                  onPressed: _working ? null : _review,
                  child: Text(
                    _t(s, 'Save teacher review', 'Simpan semakan guru'),
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    },
  );
}

class WeaknessNotesPage extends StatefulWidget {
  const WeaknessNotesPage({
    super.key,
    required this.store,
    required this.examId,
    required this.pupilId,
  });
  final TeachingStore store;
  final String examId, pupilId;
  @override
  State<WeaknessNotesPage> createState() => _WeaknessNotesPageState();
}

class _WeaknessNotesPageState extends State<WeaknessNotesPage> {
  late final List<LearningNeed> _needs = widget.store
      .assessment(widget.examId)
      .result(widget.pupilId)
      .needs
      .where((n) => n.origin == 'teacher')
      .toList();
  String? _skill, _error;
  final _note = TextEditingController();
  bool _saving = false;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _add() {
    if (_skill == null || _note.text.trim().isEmpty) {
      setState(
        () => _error = _t(
          widget.store,
          'Choose a skill and describe what you observed.',
          'Pilih kemahiran dan nyatakan pemerhatian.',
        ),
      );
      return;
    }
    setState(() {
      _needs.removeWhere((n) => n.skillId == _skill);
      _needs.add(LearningNeed(skillId: _skill!, note: _note.text.trim()));
      _note.clear();
      _error = null;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final r = widget.store.assessment(widget.examId).result(widget.pupilId);
    final ok = await widget.store.putResult(
      widget.examId,
      r.copyWith(
        needs: [...r.needs.where((n) => n.origin != 'teacher'), ..._needs],
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = widget.store.saveError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t(s, 'Weakness remarks', 'Catatan kelemahan')),
      ),
      body: TeachingPageBody(
        title: _t(s, 'Record what you observed', 'Rekod pemerhatian anda'),
        subtitle: _t(
          s,
          'These are teacher observations, not AI diagnoses. No note means unknown, not mastery.',
          'Ini pemerhatian guru, bukan diagnosis AI. Tiada catatan bermaksud belum diketahui.',
        ),
        children: [
          DropdownButtonFormField<String>(
            key: const Key('weak-skill'),
            initialValue: _skill,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _t(s, 'Topic / skill', 'Topik / kemahiran'),
            ),
            items: [
              for (final skill in curriculumSkills)
                DropdownMenuItem(
                  value: skill.id,
                  child: Text(
                    skill.label(s.settings.language),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _skill = v),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('weak-note'),
            controller: _note,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: _t(s, 'Observed difficulty', 'Kesukaran diperhatikan'),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _add,
            child: Text(_t(s, 'Add observation', 'Tambah pemerhatian')),
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
          for (final n in _needs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                curriculumSkill(n.skillId)?.label(s.settings.language) ??
                    n.skillId,
              ),
              subtitle: Text(n.note),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _needs.remove(n)),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('save-weakness'),
            onPressed: _saving ? null : _save,
            child: Text(_t(s, 'Save remarks', 'Simpan catatan')),
          ),
        ],
      ),
    );
  }
}

Map<String, List<ClassPupil>> suggestedStudyGroups(ClassAssessment exam) {
  if (!exam.canAnalyse) return {};
  final groups = <String, List<ClassPupil>>{};
  for (final p in exam.pupils) {
    final r = exam.result(p.id);
    if (exam.band(p.id) == ScoreBand.priority &&
        r.stage != ScanStage.reviewed) {
      continue;
    }
    for (final skill
        in r.needs
            .map((n) => n.skillId)
            .where((id) => curriculumSkill(id) != null)
            .toSet()) {
      groups.putIfAbsent(skill, () => []).add(p);
    }
  }
  return groups;
}

class AssessmentAnalysisPage extends StatefulWidget {
  const AssessmentAnalysisPage({
    super.key,
    required this.store,
    this.initialId,
    this.pupilIds,
    this.focusPupilId,
  });
  final String? focusPupilId;
  final TeachingStore store;
  final String? initialId;
  final Set<String>? pupilIds;
  @override
  State<AssessmentAnalysisPage> createState() => _AssessmentAnalysisPageState();
}

class _AssessmentAnalysisPageState extends State<AssessmentAnalysisPage> {
  String? _id;
  final _evidenceDetails = ExpansibleController();
  final _scoreDetails = ExpansibleController();
  final _reportDetails = ExpansibleController();
  @override
  void dispose() {
    _evidenceDetails.dispose();
    _scoreDetails.dispose();
    _reportDetails.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _id = widget.initialId;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final s = widget.store;
      final eligible = s.assessments
          .where(
            (a) =>
                a.setupComplete &&
                (widget.pupilIds == null ||
                    a.pupils.any((p) => widget.pupilIds!.contains(p.id))),
          )
          .toList();
      final original = eligible.isEmpty
          ? null
          : eligible.firstWhere(
              (a) => a.id == _id,
              orElse: () => eligible.first,
            );
      final a = original == null
          ? null
          : widget.pupilIds == null
          ? original
          : original.copyWith(
              pupils: original.pupils
                  .where((p) => widget.pupilIds!.contains(p.id))
                  .toList(),
              results: Map.fromEntries(
                original.results.entries.where(
                  (e) => widget.pupilIds!.contains(e.key),
                ),
              ),
            );
      final groups = a == null
          ? <String, List<ClassPupil>>{}
          : suggestedStudyGroups(a);
      final visual = a == null
          ? null
          : AnalysisSnapshot(
              exam: a,
              groups: s.groups,
              interventions: s.interventions,
            );
      final valid =
          a == null
                ? <double>[]
                : [
                    for (final p in a.pupils)
                      if (a.band(p.id) != ScoreBand.notAssessed)
                        ExactMark.parse(a.result(p.id).marks!).value /
                            ExactMark.parse(a.maximum).value *
                            100,
                  ]
            ..sort();
      return Scaffold(
        appBar: widget.initialId == null
            ? null
            : AppBar(title: Text(_t(s, 'Analysis', 'Analisis'))),
        body: TeachingPageBody(
          title: '',
          subtitle: '',
          children: [
            if (a == null)
              TeachingEmpty(
                icon: Icons.insights_outlined,
                title: _t(s, 'No results yet', 'Belum ada keputusan'),
                body: _t(
                  s,
                  'Complete assessment setup and record results first. Drafts stay in Assessments.',
                  'Selesaikan persediaan pentaksiran dan rekod keputusan dahulu. Draf kekal dalam Pentaksiran.',
                ),
              ),
            if (a != null) ...[
              OutlinedButton.icon(
                onPressed: () => assessmentPush(
                  context,
                  PupilResultsPage(
                    store: s,
                    examId: a.id,
                    focusPupilId: widget.focusPupilId,
                  ),
                ),
                icon: const Icon(Icons.people_outline),
                label: Text(_t(s, 'View results', 'Lihat keputusan')),
              ),
              ExpansionTile(
                key: ValueKey('misconception-book-${a.id}'),
                title: Text(_t(s, 'Misconception book', 'Buku miskonsepsi')),
                children: [
                  for (final pupil in a.pupils.where(
                    (p) => a.result(p.id).needs.isNotEmpty,
                  ))
                    ListTile(
                      title: Text(pupil.name),
                      subtitle: Text(
                        a
                            .result(pupil.id)
                            .needs
                            .map((n) => '${n.note}\n${n.evidence}')
                            .join('\n\n'),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => assessmentPush(
                        context,
                        AssessmentMarkingPage(
                          store: s,
                          examId: a.id,
                          pupilId: pupil.id,
                        ),
                      ),
                    ),
                  if (a.pupils.every((p) => a.result(p.id).needs.isEmpty))
                    Text(
                      _t(
                        s,
                        'No teacher-confirmed entries yet.',
                        'Belum ada catatan disahkan guru.',
                      ),
                    ),
                ],
              ),
              DropdownButtonFormField<String>(
                initialValue: a.id,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: _t(s, 'Assessment', 'Pentaksiran'),
                ),
                items: [
                  for (final exam in eligible)
                    DropdownMenuItem(value: exam.id, child: Text(exam.name)),
                ],
                onChanged: (id) => setState(() => _id = id),
              ),
              const SizedBox(height: 18),
              TeachingCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${_t(s, 'Required reviews complete', 'Semakan wajib selesai')}: ${a.reviewedRequired}/${a.requiredReviews.length}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${_t(s, 'Optional reviewed scans', 'Imbasan pilihan disemak')}: ${a.results.values.where((r) => a.band(r.pupilId) != ScoreBand.priority && r.stage == ScanStage.reviewed).length}',
                    ),
                    Text(
                      _t(
                        s,
                        'Some work still needs checking. Results may be incomplete.',
                        'Sebahagian kerja masih perlu disemak. Keputusan mungkin tidak lengkap.',
                      ),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    TextButton(
                      onPressed: () => assessmentPush(
                        context,
                        Scaffold(
                          appBar: AppBar(
                            title: Text(
                              _t(s, 'Review pupil work', 'Semak kerja murid'),
                            ),
                          ),
                          body: ListView(
                            children: [
                              for (final p in a.pupils)
                                ListTile(
                                  title: Text(p.name),
                                  subtitle: Text(
                                    a.band(p.id) == ScoreBand.notAssessed
                                        ? _t(
                                            s,
                                            'No mark recorded',
                                            'Markah belum direkod',
                                          )
                                        : a.band(p.id) == ScoreBand.priority ||
                                              a.result(p.id).files.isNotEmpty
                                        ? stageLabel(
                                            a.result(p.id).stage,
                                            s.settings,
                                          )
                                        : _t(
                                            s,
                                            'Scan optional',
                                            'Imbasan pilihan',
                                          ),
                                  ),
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
                          ),
                        ),
                      ),
                      child: Text(
                        _t(s, 'Review pupil work', 'Semak kerja murid'),
                      ),
                    ),
                  ],
                ),
              ),
              ExpansionTile(
                key: const Key('assessment-score-details'),
                controller: _scoreDetails,
                title: Text(_t(s, 'Score summary', 'Ringkasan markah')),
                children: [
                  TeachingCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${a.scoredCount}/${a.pupils.length} ${_t(s, 'pupils with results', 'murid mempunyai keputusan')}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (valid.isNotEmpty)
                          Text(
                            '${_t(s, 'Mean', 'Purata')}: ${(valid.reduce((x, y) => x + y) / valid.length).toStringAsFixed(1)}% · ${_t(s, 'Median', 'Median')}: ${(valid.length.isOdd ? valid[valid.length ~/ 2] : (valid[valid.length ~/ 2 - 1] + valid[valid.length ~/ 2]) / 2).toStringAsFixed(1)}%',
                          ),
                        Text(
                          '${_t(s, 'Absent', 'Tidak hadir')}: ${a.pupils.where((p) => a.result(p.id).status == ResultStatus.absent).length} · ${_t(s, 'Unmarked', 'Belum ditanda')}: ${a.pupils.where((p) => a.band(p.id) == ScoreBand.notAssessed && a.result(p.id).status != ResultStatus.absent).length}',
                        ),
                        const SizedBox(height: 12),
                        for (final band in ScoreBand.values) ...[
                          Text(
                            '${bandLabel(band, s.settings)}: ${a.pupils.where((p) => a.band(p.id) == band).length}',
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: a.pupils.isEmpty
                                ? 0
                                : a.pupils
                                          .where((p) => a.band(p.id) == band)
                                          .length /
                                      a.pupils.length,
                            color: band == ScoreBand.priority
                                ? AppColors.danger
                                : band == ScoreBand.extension
                                ? AppColors.teal
                                : AppColors.brand,
                            backgroundColor: AppColors.surfaceTint,
                          ),
                          const SizedBox(height: 10),
                        ],
                        Text(
                          _t(
                            s,
                            'Bars use the full roster; mean/median use only valid marks. These bands are not official grades or TP.',
                            'Bar berdasarkan semua murid; purata/median berdasarkan markah sah sahaja. Jalur ini bukan gred rasmi atau TP.',
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ExpansionTile(
                key: const Key('assessment-report-details'),
                controller: _reportDetails,
                title: Text(
                  _t(s, 'Reports and exports', 'Laporan dan eksport'),
                ),
                children: [
                  OutlinedButton.icon(
                    onPressed: () => shareAssessmentReport(context, s, a),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      _t(
                        s,
                        'Download assessment report',
                        'Muat turun laporan pentaksiran',
                      ),
                    ),
                  ),
                  ExpansionTile(
                    title: Text(_t(s, 'Pupil reports', 'Laporan murid')),
                    children: [
                      for (final p in a.pupils)
                        ListTile(
                          title: Text(p.name),
                          onTap: () => shareAssessmentReport(
                            context,
                            s,
                            a,
                            pupilId: p.id,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ExpansionTile(
                key: const Key('assessment-evidence-details'),
                controller: _evidenceDetails,
                title: Text(
                  _t(
                    s,
                    'Heatmaps, evidence and follow-up',
                    'Peta haba, bukti dan susulan',
                  ),
                ),
                children: [
                  AssessmentVisualAnalysis(
                    key: ValueKey('visual-analysis-${a.id}'),
                    store: s,
                    snapshot: visual!,
                    openPupil: (id) => assessmentPush(
                      context,
                      AssessmentMarkingPage(
                        store: s,
                        examId: a.id,
                        pupilId: id,
                      ),
                    ),
                    openTeaching: (id) => assessmentPush(
                      context,
                      InterventionDetailPage(store: s, id: id),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
              const SizedBox(height: 20),
              teachingSection(
                _t(s, 'Suggested study groups', 'Cadangan kumpulan belajar'),
              ),
              Text(
                _t(
                  s,
                  'Below-40 pupils join suggestions only after their scan is reviewed. You confirm every group.',
                  'Murid bawah 40 dimasukkan selepas imbasan disemak. Anda mengesahkan setiap kumpulan.',
                ),
              ),
              if (groups.isEmpty)
                TeachingEmpty(
                  icon: Icons.groups_outlined,
                  title: _t(
                    s,
                    'Record learning needs first',
                    'Rekod keperluan dahulu',
                  ),
                  body: _t(
                    s,
                    'Review scans or add weak-skill remarks. An overall mark alone cannot identify the right group.',
                    'Semak imbasan atau tambah catatan kemahiran lemah. Markah keseluruhan sahaja tidak menentukan kumpulan.',
                  ),
                ),
              for (final entry in groups.entries)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TeachingCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          curriculumSkill(
                            entry.key,
                          )!.label(s.settings.language),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(entry.value.map((p) => p.name).join(', ')),
                        const SizedBox(height: 8),
                        for (final p in entry.value)
                          Text(
                            '${p.name}: ${a.result(p.id).needs.where((n) => n.skillId == entry.key).map((n) => n.note).join('; ')}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () async {
                            final existing = s.groups.where(
                              (g) =>
                                  g.assessmentId == a.id &&
                                  g.skillId == entry.key,
                            );
                            if (existing.isNotEmpty) {
                              assessmentPush(
                                context,
                                GroupMaterialPage(
                                  store: s,
                                  groupId: existing.first.id,
                                ),
                              );
                              return;
                            }
                            final skill = curriculumSkill(entry.key)!;
                            final group = TeachingGroup(
                              id: teachingId('group'),
                              classId: a.classId,
                              name:
                                  '${skill.code} ${s.settings.language == 'ms' ? skill.ms : skill.topicEn}',
                              pupilIds: entry.value.map((p) => p.id).toList(),
                              observation: entry.value
                                  .map(
                                    (p) =>
                                        '${p.name}: ${a.result(p.id).needs.where((n) => n.skillId == entry.key).map((n) => n.note).join('; ')}',
                                  )
                                  .join('\n'),
                              skillId: entry.key,
                              assessmentId: a.id,
                            );
                            final saved = await Navigator.push<TeachingGroup>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GroupFormPage(
                                  store: s,
                                  classId: a.classId,
                                  initial: group,
                                ),
                              ),
                            );
                            if (saved != null && context.mounted) {
                              assessmentPush(
                                context,
                                GroupMaterialPage(store: s, groupId: saved.id),
                              );
                            }
                          },
                          child: Text(
                            _t(
                              s,
                              'Review group and materials',
                              'Semak kumpulan dan bahan',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              AssessmentFollowUpPanel(
                store: s,
                snapshot: visual,
                openTeaching: (id) => assessmentPush(
                  context,
                  InterventionDetailPage(store: s, id: id),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class GroupMaterialPage extends StatelessWidget {
  const GroupMaterialPage({
    super.key,
    required this.store,
    required this.groupId,
  });
  final TeachingStore store;
  final String groupId;
  @override
  Widget build(BuildContext context) {
    final g = store.groups.firstWhere((g) => g.id == groupId),
        c = store.classById(g.classId)!,
        settings = g.assessmentId != null
            ? store.assessment(g.assessmentId!).settings
            : c.settings ?? store.settings;
    final skill = g.skillId == null ? null : curriculumSkill(g.skillId!);
    final packKey = researchPackForSkill(g.skillId);
    return Scaffold(
      appBar: AppBar(title: Text(g.name)),
      body: TeachingPageBody(
        title: _t(
          store,
          'Plan the next teaching step',
          'Rancang pengajaran seterusnya',
        ),
        subtitle:
            '${c.name} · ${settings.schoolType} · ${settings.language.toUpperCase()} · ${g.pupilIds.length} ${_t(store, 'pupils', 'murid')}',
        children: [
          if (skill != null)
            TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    skill.label(settings.language),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(skill.source),
                  const SizedBox(height: 8),
                  Text(g.observation),
                ],
              ),
            ),
          const SizedBox(height: 18),
          if (packKey != null) ...[
            Text(
              _t(
                store,
                'A source-linked English/Malay starter is available. Review its prerequisite check and questions before use.',
                'Pek permulaan Inggeris/Melayu tersedia. Semak prasyarat dan soalan sebelum digunakan.',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => assessmentPush(
                context,
                PackDetailPage(
                  store: store,
                  initialPack: createResearchPack(packKey, settings.language),
                  groupId: g.id,
                ),
              ),
              icon: const Icon(Icons.auto_stories),
              label: Text(
                _t(
                  store,
                  'Open suitable teaching pack',
                  'Buka pek pengajaran sesuai',
                ),
              ),
            ),
          ] else
            TeachingEmpty(
              icon: Icons.menu_book_outlined,
              title: _t(
                store,
                'No reviewed starter for this skill yet',
                'Belum ada pek permulaan untuk kemahiran ini',
              ),
              body: _t(
                store,
                'The curriculum target is recorded. Create and review your own materials; the app will not substitute a different skill.',
                'Sasaran kurikulum direkodkan. Cipta dan semak bahan sendiri; aplikasi tidak menggantikan kemahiran lain.',
              ),
              action: FilledButton(
                onPressed: () => assessmentPush(
                  context,
                  PackDetailPage(
                    store: store,
                    initialPack: TeachingPack(
                      id: teachingId('pack'),
                      templateId: 'custom',
                      title: skill?.label(settings.language) ?? g.name,
                      topic: skill == null
                          ? 'Custom'
                          : settings.language == 'ms'
                          ? skill.topicMs
                          : skill.topicEn,
                      difficulty: 'Standard',
                      language: settings.language == 'ms'
                          ? 'Bahasa Melayu'
                          : 'English',
                      observation: g.observation,
                      explanation: '',
                      example: '',
                      questions: const [PracticeItem('', '')],
                      followUp: const [PracticeItem('', '')],
                      updatedAt: DateTime.now(),
                      skillIds: g.skillId == null ? [] : [g.skillId!],
                      sourceNote: skill?.source ?? '',
                    ),
                  ),
                ),
                child: Text(
                  _t(store, 'Create editable pack', 'Cipta pek boleh sunting'),
                ),
              ),
            ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () => assessmentPush(
              context,
              GroupFormPage(store: store, classId: c.id, initial: g),
            ),
            child: Text(
              _t(store, 'Edit group membership', 'Ubah ahli kumpulan'),
            ),
          ),
        ],
      ),
    );
  }
}

class SchoolSettingsPage extends StatefulWidget {
  const SchoolSettingsPage({super.key, required this.store, this.classId});
  final TeachingStore store;
  final String? classId;
  @override
  State<SchoolSettingsPage> createState() => _SchoolSettingsPageState();
}

class _SchoolSettingsPageState extends State<SchoolSettingsPage> {
  late final _initial = widget.classId == null
      ? widget.store.settings
      : widget.store.classById(widget.classId!)!.settings ??
            widget.store.settings;
  late String _school = _initial.schoolType, _language = _initial.language;
  bool _saving = false;
  String? _error;
  Future<void> _save() async {
    setState(() => _saving = true);
    final value = SchoolSettings(schoolType: _school, language: _language);
    bool ok;
    if (widget.classId == null) {
      ok = await widget.store.putSettings(value);
    } else {
      final c = widget.store.classById(widget.classId!)!;
      ok = await widget.store.putClass(
        TeachingClass(
          id: c.id,
          name: c.name,
          pupils: c.pupils,
          sample: c.sample,
          settings: value,
        ),
      );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = widget.store.saveError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t(s, 'School and language', 'Sekolah dan bahasa')),
      ),
      body: TeachingPageBody(
        title: _t(
          s,
          'English and Malay first',
          'Bahasa Inggeris dan Melayu dahulu',
        ),
        subtitle: _t(
          s,
          'School type and materials language are separate. Existing assessments retain their original settings.',
          'Jenis sekolah dan bahasa bahan berasingan. Pentaksiran sedia ada mengekalkan tetapan asal.',
        ),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _school,
            decoration: InputDecoration(
              labelText: _t(s, 'School type', 'Jenis sekolah'),
            ),
            items: [
              for (final v in ['SK', 'SJKC', 'SJKT'])
                DropdownMenuItem(value: v, child: Text(v)),
            ],
            onChanged: (v) => _school = v!,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const Key('settings-language'),
            initialValue: _language,
            decoration: InputDecoration(
              labelText: _t(
                s,
                'Interface and default materials language',
                'Bahasa paparan dan bahan lalai',
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'ms', child: Text('Bahasa Melayu')),
            ],
            onChanged: (v) => _language = v!,
          ),
          const SizedBox(height: 16),
          Text(
            _t(
              s,
              'Chinese and Tamil packs are not enabled yet. Confirm your class teaching/assessment language and programme arrangements; this setting does not establish DLP approval.',
              'Pek Cina dan Tamil belum diaktifkan. Sahkan bahasa pengajaran/pentaksiran dan program kelas; tetapan ini bukan pengesahan DLP.',
            ),
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('save-settings'),
            onPressed: _saving ? null : _save,
            child: Text(_t(s, 'Save settings', 'Simpan tetapan')),
          ),
        ],
      ),
    );
  }
}

class MissingAssessmentScopePage extends StatefulWidget {
  const MissingAssessmentScopePage({
    super.key,
    required this.store,
    required this.examId,
  });
  final TeachingStore store;
  final String examId;
  @override
  State<MissingAssessmentScopePage> createState() =>
      _MissingAssessmentScopePageState();
}

class _MissingAssessmentScopePageState
    extends State<MissingAssessmentScopePage> {
  List<String> _skills = [];
  bool _busy = false;
  String? _error;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.store.text(
          'Assessment topic and skills',
          'Topik dan kemahiran pentaksiran',
        ),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          widget.store.text(
            'This older assessment has no saved skills. Set them once; pupil marking will reuse them.',
            'Pentaksiran lama ini tiada kemahiran tersimpan. Tetapkan sekali untuk semua murid.',
          ),
        ),
        TpCurriculumPicker(
          language: widget.store.settings.language,
          selected: _skills,
          onChanged: (v) => setState(() => _skills = v),
        ),
        if (_error != null) Text(_error!),
        FilledButton(
          onPressed: _busy || _skills.isEmpty
              ? null
              : () async {
                  setState(() => _busy = true);
                  final ok = await widget.store.setMissingAssessmentSkills(
                    widget.examId,
                    _skills,
                  );
                  if (!context.mounted) return;
                  if (ok) {
                    Navigator.pop(context);
                  } else {
                    setState(() => _error = widget.store.saveError);
                  }
                  setState(() => _busy = false);
                },
          child: Text(
            widget.store.text(
              'Save assessment skills',
              'Simpan kemahiran pentaksiran',
            ),
          ),
        ),
      ],
    ),
  );
}
