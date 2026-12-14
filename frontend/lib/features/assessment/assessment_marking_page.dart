import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
import 'curriculum_catalog.dart';
import 'evidence_repository.dart';
import 'combined_marking_api.dart';
import 'combined_review_card.dart';
import 'assessment_reference.dart';
import 'pupil_results_page.dart';

class AssessmentMarkingPage extends StatefulWidget {
  const AssessmentMarkingPage({
    super.key,
    required this.store,
    required this.examId,
    required this.pupilId,
    this.runner,
    this.files,
  });
  final TeachingStore store;
  final String examId, pupilId;
  final CombinedMarkingRunner? runner;
  final EvidenceRepository? files;
  @override
  State<AssessmentMarkingPage> createState() => _AssessmentMarkingPageState();
}

class _AssessmentMarkingPageState extends State<AssessmentMarkingPage> {
  late final _files = widget.files ?? createEvidenceRepository();
  late final TextEditingController _notes, _marks, _correct, _total;
  late List<EvidenceFile> _photos;
  final _answers = <String, String>{};
  ResultStatus _status = ResultStatus.marked;
  bool _busy = false, _guidanceBusy = false;
  String? _error;
  String _persisted = '';
  bool _saved = false, _uploading = false;
  String get _snapshot => jsonEncode([
    _status.name,
    _marks.text,
    _correct.text,
    _total.text,
    _notes.text,
    _answers,
    _photos.map((f) => f.id).toList(),
  ]);
  bool get _dirty => _snapshot != _persisted;
  void _edited() {
    if (mounted) setState(() {});
  }

  Future<bool> _leave() async {
    if (_busy) return false;
    if (!_dirty) return true;
    return teachingConfirm(
      context,
      title: t('Unsaved changes', 'Perubahan belum disimpan'),
      message: t(
        'Discard these changes and leave this pupil?',
        'Buang perubahan ini dan tinggalkan murid ini?',
      ),
      confirmLabel: t('Discard changes', 'Buang perubahan'),
      cancelLabel: t('Keep editing', 'Terus menyunting'),
    );
  }

  Future<void> _open(Widget page, {bool replace = false}) async {
    if (!await _leave() || !mounted) return;
    if (replace) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => page),
      );
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    }
  }

  ClassAssessment get exam => widget.store.assessment(widget.examId);
  PupilResult get result => exam.result(widget.pupilId);
  String t(String en, String ms) => widget.store.text(en, ms);
  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(
      text: result.marking['teacherNote'] as String? ?? result.reviewNote,
    );
    _marks = TextEditingController(text: result.marks ?? '');
    _correct = TextEditingController(
      text: result.marking['correct']?.toString() ?? '',
    );
    _total = TextEditingController(
      text:
          result.marking['total']?.toString() ??
          exam.guidance?['questionCount']?.toString() ??
          '',
    );
    _photos = List.of(result.files);
    _answers.addAll(
      Map<String, String>.from(
        (result.marking['checkAnswers'] ?? result.marking['checks']) as Map? ??
            {},
      ),
    );
    _status = result.status == ResultStatus.unmarked
        ? ResultStatus.marked
        : result.status;
    _persisted = _snapshot;
    for (final c in [_notes, _marks, _correct, _total]) {
      c.addListener(_edited);
    }
    if (exam.guidance == null && exam.skillIds.isNotEmpty) {
      Future.microtask(_guidance);
    }
  }

  @override
  void dispose() {
    for (final c in [_notes, _marks, _correct, _total]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guidance() async {
    setState(() => _guidanceBusy = true);
    try {
      final a = exam;
      final guide =
          await (widget.runner ??
              widget.store.marking.runnerOverride ??
              requestCombinedMarking)(widget.store, a, null, _files);
      if (guide['summary'] is! String ||
          guide['checks'] is! List ||
          (guide['checks'] as List).isEmpty ||
          (guide['checks'] as List).length > 2) {
        throw const FormatException('Invalid guidance.');
      }
      if (!await widget.store.putAssessment(exam.copyWith(guidance: guide))) {
        throw StateError('Guidance could not be saved. Retry.');
      }
      if (_total.text.isEmpty &&
          guide['questionCount'] is int &&
          (guide['questionCount'] as int) > 0) {
        _total.text = '${guide['questionCount']}';
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            'AI summary unavailable. Retry; your marking fields are preserved.',
            'Ringkasan AI tidak tersedia. Cuba semula; catatan dikekalkan.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guidanceBusy = false);
    }
  }

  bool get _photoRequired {
    try {
      return scoreBand(_marks.text, exam.maximum, _status) ==
          ScoreBand.priority;
    } catch (_) {
      return false;
    }
  }

  double? _validPercent() {
    try {
      if (_marks.text.trim().isEmpty || _status != ResultStatus.marked) {
        return null;
      }
      scoreBand(_marks.text, exam.maximum, _status);
      return ExactMark.parse(_marks.text).value /
          ExactMark.parse(exam.maximum).value *
          100;
    } catch (_) {
      return null;
    }
  }

  Future<void> _attach(bool camera, {EvidenceFile? replace}) async {
    setState(() {
      _busy = true;
      _uploading = true;
      _error = null;
    });
    try {
      final selected = <(String, Uint8List)>[];
      if (camera) {
        final image = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: 1800,
          maxHeight: 1800,
          imageQuality: 80,
        );
        if (image != null) {
          selected.add((image.name, await image.readAsBytes()));
        }
      } else {
        final chosen = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
          allowMultiple: replace == null,
          withData: true,
        );
        for (final file in chosen?.files ?? <PlatformFile>[]) {
          if (file.bytes != null) selected.add((file.name, file.bytes!));
        }
      }
      if (_photos.length - (replace == null ? 0 : 1) + selected.length > 8) {
        throw StateError('Use up to eight photos.');
      }
      for (final (name, bytes) in selected) {
        if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
          throw StateError('Use photos up to 10 MB each.');
        }
        final ext = name.toLowerCase().split('.').last;
        final file = EvidenceFile(
          id: teachingId('work'),
          name: name,
          mime: ext == 'png'
              ? 'image/png'
              : ext == 'webp'
              ? 'image/webp'
              : 'image/jpeg',
          size: bytes.length,
        );
        await _files.put(widget.store.scope, file.id, bytes);
        if (replace != null) _photos.removeWhere((f) => f.id == replace.id);
        _photos.add(file);
      }
    } catch (_) {
      _error = t(
        'Photo could not be saved. Retry before submitting.',
        'Foto tidak dapat disimpan. Cuba semula sebelum menghantar.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _uploading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _error = null);
    try {
      scoreBand(
        _status == ResultStatus.marked ? _marks.text : null,
        exam.maximum,
        _status,
      );
      final correct = int.tryParse(_correct.text),
          total = int.tryParse(_total.text);
      if (_status == ResultStatus.marked &&
          (correct == null ||
              total == null ||
              total < 1 ||
              total > 200 ||
              correct < 0 ||
              correct > total)) {
        throw StateError(
          t(
            'Check the correct-answer count and total questions.',
            'Semak bilangan jawapan betul dan jumlah soalan.',
          ),
        );
      }
      if (_status == ResultStatus.marked && exam.skillIds.isEmpty) {
        throw StateError(
          t(
            'This assessment needs its topic/skills saved once before TP review.',
            'Simpan topik/kemahiran pentaksiran ini sekali sebelum semakan TP.',
          ),
        );
      }
      if (_photoRequired && _photos.isEmpty) {
        throw StateError(
          t(
            'Below 40%: attach a photo of the pupil’s work.',
            'Bawah 40%: lampirkan foto kerja murid.',
          ),
        );
      }
      setState(() => _busy = true);
      final r = result;
      final updated = r.copyWith(
        status: _status,
        marks: _status == ResultStatus.marked ? _marks.text : null,
        files: _photos,
        findings: [],
        needs: r.needs
            .where(
              (n) => n.origin != 'scan' && n.origin != 'teacher-ai-confirmed',
            )
            .toList(),
        clearReview: true,
        stage: _photos.isEmpty ? ScanStage.needed : ScanStage.uploaded,
        marking: _status == ResultStatus.marked
            ? {
                'teacherNote': _notes.text.trim(),
                'correct': correct,
                'total': total,
                'checkAnswers': Map<String, String>.from(_answers),
                'checks': {
                  for (final c in (exam.guidance?['checks'] as List? ?? []))
                    (c as Map)['prompt'] as String:
                        _answers[c['id']] ?? 'Not checked',
                },
                'state': 'queued',
              }
            : {},
        history: [
          ...r.history,
          {
            'at': DateTime.now().toIso8601String(),
            'marks': r.marks,
            'status': r.status.name,
            'marking': r.marking,
            'needs': r.needs.map((n) => n.toJson()).toList(),
          },
        ],
      );
      if (!await widget.store.putResult(exam.id, updated)) {
        throw StateError(widget.store.saveError ?? 'Save failed.');
      }
      if (_status == ResultStatus.marked) {
        widget.store.marking.start(
          exam.id,
          widget.pupilId,
          _files,
          runner: widget.runner,
        );
      }
      if (mounted) {
        setState(() {
          _persisted = _snapshot;
          _saved = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final a = exam, p = a.pupils.firstWhere((p) => p.id == widget.pupilId);
      final guide = a.guidance;
      return PopScope(
        canPop: !_busy && !_dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (!didPop && await _leave() && context.mounted) {
            Navigator.pop(context);
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(t('Mark pupil work', 'Tanda kerja murid')),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                8 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_saved && !_dirty)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        t('Record saved', 'Rekod disimpan'),
                        style: AppType.supporting,
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('marking-save'),
                      onPressed: _busy || _guidanceBusy || (_saved && !_dirty)
                          ? null
                          : _save,
                      child: Text(
                        _busy
                            ? t('Saving...', 'Menyimpan...')
                            : t('Save pupil record', 'Simpan rekod murid'),
                      ),
                    ),
                  ),
                  if (_saved || a.pupils.length > 1)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (a.pupils.indexOf(p) > 0)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _open(
                                    AssessmentMarkingPage(
                                      store: widget.store,
                                      examId: a.id,
                                      pupilId:
                                          a.pupils[a.pupils.indexOf(p) - 1].id,
                                      files: _files,
                                      runner: widget.runner,
                                    ),
                                    replace: true,
                                  ),
                            child: Text(
                              t('Previous pupil', 'Murid sebelumnya'),
                            ),
                          ),
                        if (a.pupils.indexOf(p) < a.pupils.length - 1)
                          TextButton(
                            key: const Key('marking-next'),
                            onPressed: _busy
                                ? null
                                : () => _open(
                                    AssessmentMarkingPage(
                                      store: widget.store,
                                      examId: a.id,
                                      pupilId:
                                          a.pupils[a.pupils.indexOf(p) + 1].id,
                                      files: _files,
                                      runner: widget.runner,
                                    ),
                                    replace: true,
                                  ),
                            child: Text(t('Next pupil', 'Murid seterusnya')),
                          ),
                        TextButton(
                          key: const Key('marking-results'),
                          onPressed: _busy
                              ? null
                              : () => _open(
                                  PupilResultsPage(
                                    store: widget.store,
                                    examId: a.id,
                                    focusPupilId: p.id,
                                  ),
                                ),
                          child: Text(t('View results', 'Lihat keputusan')),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          body: TeachingPageBody(
            title: p.name,
            subtitle: a.name,
            children: [
              Text(
                a.skillIds
                    .map(
                      (id) =>
                          curriculumSkill(id)?.label(a.settings.language) ?? id,
                    )
                    .join(' · '),
                style: const TextStyle(color: AppColors.body, fontSize: 13),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('marking-reference'),
                onPressed: () => openMarkingReference(
                  context,
                  widget.store,
                  a,
                  files: _files,
                ),
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(
                  t('View marking reference', 'Lihat rujukan pemarkahan'),
                ),
              ),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  t('Assessment information', 'Maklumat pentaksiran'),
                ),
                children: [
                  if (_guidanceBusy)
                    Text(
                      t(
                        'Preparing assessment summary...',
                        'Menyediakan ringkasan pentaksiran...',
                      ),
                    )
                  else if (guide != null)
                    Text(guide['summary'] as String)
                  else
                    TextButton(
                      onPressed: a.skillIds.isEmpty ? null : _guidance,
                      child: Text(
                        t('Prepare AI summary', 'Sediakan ringkasan AI'),
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in ResultStatus.values)
                    ChoiceChip(
                      label: Text(switch (status) {
                        ResultStatus.marked => t('Marked', 'Ditanda'),
                        ResultStatus.absent => t('Absent', 'Tidak hadir'),
                        ResultStatus.unmarked => t(
                          'Not marked',
                          'Belum ditanda',
                        ),
                      }),
                      selected: _status == status,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _status = status),
                    ),
                ],
              ),
              if (_status == ResultStatus.marked) ...[
                const SizedBox(height: 12),
                TextField(
                  key: const Key('marking-marks'),
                  controller: _marks,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: t('Marks', 'Markah'),
                    suffixText: '/ ${a.maximum}',
                    helperText: t(
                      'Partial credit allowed',
                      'Markah separa dibenarkan.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_validPercent() != null)
                  Text(
                    '${_validPercent()!.toStringAsFixed(1)}%',
                    style: AppType.section,
                  ),
                LayoutBuilder(
                  builder: (context, c) {
                    final total = int.tryParse(_total.text) ?? 0;
                    final count = int.tryParse(_correct.text);
                    final correct = Semantics(
                      key: const Key('marking-correct'),
                      label: t('Correct answers', 'Jawapan betul'),
                      child: DropdownButtonFormField<int>(
                        key: ValueKey('correct-total-$total'),
                        initialValue:
                            count != null && count >= 0 && count <= total
                            ? count
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: t('Correct answers', 'Jawapan betul'),
                        ),
                        items: [
                          if (total >= 1 && total <= 200)
                            for (var n = 0; n <= total; n++)
                              DropdownMenuItem(value: n, child: Text('$n')),
                        ],
                        onChanged: _busy || total < 1 || total > 200
                            ? null
                            : (v) => setState(
                                () => _correct.text = v?.toString() ?? '',
                              ),
                      ),
                    );
                    final questions = TextField(
                      key: const Key('marking-total'),
                      controller: _total,
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: t('Questions', 'Soalan'),
                      ),
                    );
                    return c.maxWidth >= 320 &&
                            MediaQuery.textScalerOf(context).scale(14) < 20
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: correct),
                              const SizedBox(width: 12),
                              Expanded(child: questions),
                            ],
                          )
                        : Column(
                            children: [
                              questions,
                              const SizedBox(height: 12),
                              correct,
                            ],
                          );
                  },
                ),
                const SizedBox(height: 12),
                teachingSection(t('Teacher observations', 'Pemerhatian guru')),
                for (final check in guide?['checks'] as List? ?? [])
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(check['prompt'] as String),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final value in ['Yes', 'No', 'Not checked'])
                              ChoiceChip(
                                label: Text(
                                  t(value, switch (value) {
                                    'Yes' => 'Ya',
                                    'No' => 'Tidak',
                                    _ => 'Belum disemak',
                                  }),
                                ),
                                selected:
                                    (_answers[check['id']] ?? 'Not checked') ==
                                    value,
                                onSelected: _busy
                                    ? null
                                    : (_) => setState(
                                        () => _answers[check['id'] as String] =
                                            value,
                                      ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('marking-notes'),
                  controller: _notes,
                  enabled: !_busy,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: t(
                      'Learning difficulties / remarks',
                      'Kesukaran pembelajaran / catatan',
                    ),
                    hintText: t(
                      'Describe errors, reasoning or strengths you observed.',
                      'Huraikan kesilapan, penaakulan atau kekuatan yang diperhatikan.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                teachingSection(t('Work evidence', 'Bukti kerja')),
                const SizedBox(height: 12),
                TeachingStatus(
                  _uploading
                      ? t('Uploading photo...', 'Memuat naik foto...')
                      : _photos.isNotEmpty
                      ? t('Photo attached', 'Foto dilampirkan')
                      : _photoRequired
                      ? t(
                          'Work photo required · below 40%',
                          'Foto kerja wajib · bawah 40%',
                        )
                      : t('Work photos optional', 'Foto kerja pilihan'),
                  color: _photos.isNotEmpty
                      ? AppColors.tealInk
                      : _photoRequired
                      ? AppColors.amberInk
                      : AppColors.body,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('marking-camera'),
                      onPressed: _busy ? null : () => _attach(true),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(t('Take photo', 'Ambil foto')),
                    ),
                    OutlinedButton.icon(
                      key: const Key('marking-upload'),
                      style: OutlinedButton.styleFrom(
                        splashFactory: NoSplash.splashFactory,
                      ),
                      onPressed: _busy ? null : () => _attach(false),
                      icon: const Icon(Icons.upload_file),
                      label: Text(t('Upload', 'Muat naik')),
                    ),
                  ],
                ),
                for (final f in _photos)
                  ListTile(
                    title: Text(f.name),
                    onTap: () =>
                        showWorkPhoto(context, widget.store, f, files: _files),
                    subtitle: Text(
                      t('Photo attached', 'Foto dilampirkan'),
                      style: AppType.supporting,
                    ),
                    trailing: PopupMenuButton<String>(
                      tooltip: t('Photo actions', 'Tindakan foto'),
                      enabled: !_busy,
                      onSelected: (value) {
                        if (value == 'remove') {
                          setState(() => _photos.remove(f));
                        } else {
                          _attach(value == 'camera', replace: f);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'camera',
                          child: Text(t('Retake photo', 'Ambil foto semula')),
                        ),
                        PopupMenuItem(
                          value: 'replace',
                          child: Text(t('Replace photo', 'Ganti foto')),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text(t('Remove photo', 'Buang foto')),
                        ),
                      ],
                    ),
                  ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.dangerInk),
                  ),
                ),
              if ([
                'ready',
                'confirmed',
                'failed',
                'saveFailed',
                'working',
                'queued',
              ].contains(result.marking['state']))
                CombinedReviewCard(
                  store: widget.store,
                  examId: a.id,
                  pupilId: p.id,
                  expanded: true,
                ),
            ],
          ),
        ),
      );
    },
  );
}
