import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
import 'assessment_pages.dart';
import 'evidence_repository.dart';
import '../mastery/tp_widgets.dart';
import 'curriculum_catalog.dart';

/// One setup stage at a time. Every successful save retains the resume page.
class AssessmentSetupPage extends StatefulWidget {
  const AssessmentSetupPage({super.key, required this.store, this.id});
  final TeachingStore store;
  final String? id;
  @override
  State<AssessmentSetupPage> createState() => _AssessmentSetupPageState();
}

class _AssessmentSetupPageState extends State<AssessmentSetupPage> {
  late ClassAssessment _draft;
  late final TextEditingController _name, _maximum, _paper, _scheme;
  late int _step;
  Timer? _timer;
  bool _busy = false;
  String? _error;
  String t(String en, String ms) => widget.store.text(en, ms);
  @override
  void initState() {
    super.initState();
    if (widget.id != null) {
      _draft = widget.store.assessment(widget.id!);
    } else {
      final c = widget.store.classes.first;
      _draft = ClassAssessment(
        id: teachingId('exam'),
        classId: c.id,
        name: '',
        maximum: '50',
        pupils: List.of(c.pupils),
        settings: c.settings ?? widget.store.settings,
        createdAt: DateTime.now(),
        setupComplete: false,
      );
    }
    _step = _draft.setupStep.clamp(0, 3);
    _name = TextEditingController(text: _draft.name);
    _maximum = TextEditingController(text: _draft.maximum);
    _paper = TextEditingController(text: _draft.paperText);
    _scheme = TextEditingController(text: _draft.schemeText);
    for (final controller in [_name, _maximum, _paper, _scheme]) {
      controller.addListener(_autosave);
    }
    if (!_draft.setupComplete) scheduleMicrotask(_persist);
  }

  void _autosave() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), _persist);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_name, _maximum, _paper, _scheme]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<bool> _persist({bool complete = false}) async {
    _timer?.cancel();
    if (_draft.setupComplete) return true;
    try {
      scoreBand(null, _maximum.text, ResultStatus.unmarked);
      final name = _name.text.trim();
      final changed =
          _draft.paperText != _paper.text || _draft.schemeText != _scheme.text;
      _draft = _draft.copyWith(
        name: name,
        maximum: _maximum.text.trim(),
        paperText: _paper.text,
        schemeText: _scheme.text,
        setupStep: _step,
        setupComplete: complete,
        results: changed ? invalidateAssessmentReviews(_draft) : null,
      );
      final ok = complete
          ? await widget.store.completeAssessmentSetup(_draft)
          : await widget.store.putAssessment(_draft);
      if (mounted) setState(() => _error = ok ? null : widget.store.saveError);
      return ok;
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            'Enter a valid positive maximum mark before saving.',
            'Masukkan markah penuh positif yang sah sebelum menyimpan.',
          ),
        );
      }
      return false;
    }
  }

  Future<void> _exit() async {
    if (await _persist() && mounted) Navigator.pop(context);
  }

  Future<void> _next() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_step == 0 &&
          (_name.text.trim().isEmpty ||
              _draft.pupils.isEmpty ||
              _draft.dueAt == null)) {
        setState(
          () => _error = t(
            'Enter a name, choose a class with pupils and set the due date.',
            'Masukkan nama, pilih kelas dengan murid dan tetapkan tarikh akhir.',
          ),
        );
        return;
      }
      if ((_step == 1 && _draft.paper == null && _paper.text.trim().isEmpty) ||
          (_step == 2 &&
              _draft.scheme == null &&
              _scheme.text.trim().isEmpty)) {
        setState(
          () => _error = t(
            'Add a file, photo or text to continue.',
            'Tambah fail, foto atau teks untuk meneruskan.',
          ),
        );
        return;
      }
      if (!await _persist() || !mounted) return;
      if (_step < 3) {
        setState(() {
          _step++;
          _error = null;
        });
        await _persist();
      } else if (_draft.hasPaper && _draft.hasScheme) {
        final confirmed = await teachingConfirm(
          context,
          title: t(
            'Complete assessment setup?',
            'Selesaikan persediaan pentaksiran?',
          ),
          message: t(
            'Confirm the questions, answer scheme and maximum mark. These setup details will be locked. Marks, pupil reviews and the due date remain editable.',
            'Sahkan soalan, skema jawapan dan markah penuh. Butiran persediaan ini akan dikunci. Markah, semakan murid dan tarikh akhir masih boleh diubah.',
          ),
          confirmLabel: t('Confirm setup', 'Sahkan persediaan'),
          cancelLabel: t('Cancel', 'Batal'),
        );
        if (!confirmed || !mounted) return;
        if (await _persist(complete: true) && mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  AssessmentDetailPage(store: widget.store, id: _draft.id),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _previous() async {
    if (_busy || _step == 0) return;
    if (await _persist() && mounted) {
      setState(() => _step--);
      await _persist();
    }
  }

  Future<void> _attach(bool camera) async {
    try {
      String name;
      Uint8List bytes;
      if (camera) {
        final f = await ImagePicker().pickImage(source: ImageSource.camera);
        if (f == null) return;
        name = f.name;
        bytes = await f.readAsBytes();
      } else {
        final picked = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
          withData: true,
        );
        if (picked == null) return;
        name = picked.files.single.name;
        bytes = picked.files.single.bytes ?? Uint8List(0);
      }
      if (!mounted) return;
      setState(() => _busy = true);
      if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
        throw const FormatException(
          'Use a nonempty file up to 10 MB. / Fail maksimum 10 MB.',
        );
      }
      final ext = name.toLowerCase().split('.').last;
      final mime = switch (ext) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      final ref = EvidenceFile(
        id: teachingId('file'),
        name: name,
        mime: mime,
        size: bytes.length,
      );
      await createEvidenceRepository().put(widget.store.scope, ref.id, bytes);
      _draft = _draft.copyWith(
        paper: _step == 1 ? ref : null,
        scheme: _step == 2 ? ref : null,
        results: invalidateAssessmentReviews(_draft),
      );
      await _persist();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is FormatException
              ? e.message
              : t(
                  'Could not save the attachment. Retry.',
                  'Lampiran tidak dapat disimpan. Cuba semula.',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      t('Assessment details', 'Butiran pentaksiran'),
      t('Question paper', 'Kertas soalan'),
      t('Answer scheme', 'Skema jawapan'),
      t('Check setup', 'Semak persediaan'),
    ];
    final ref = _step == 1 ? _draft.paper : _draft.scheme;
    if (_draft.setupComplete) {
      return AssessmentDetailPage(store: widget.store, id: _draft.id);
    }
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          unawaited(_persist());
        } else {
          _previous();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(
            onPressed: _busy ? null : () => _step > 0 ? _previous() : _exit(),
          ),
          title: Text(t('Assessment draft', 'Draf pentaksiran')),
          actions: [
            TextButton(
              key: const Key('save-assessment-draft'),
              onPressed: _busy ? null : _exit,
              child: Text(t('Save & close', 'Simpan & tutup')),
            ),
          ],
        ),
        body: TeachingPageBody(
          title: labels[_step],
          subtitle: '${_step + 1} / 4',
          children: [
            LinearProgressIndicator(value: (_step + 1) / 4),
            const SizedBox(height: 20),
            if (_step == 0) ...[
              DropdownButtonFormField<String>(
                initialValue: _draft.classId,
                isExpanded: true,
                decoration: InputDecoration(labelText: t('Class', 'Kelas')),
                items: [
                  if (widget.store.classById(_draft.classId) == null)
                    DropdownMenuItem(
                      value: _draft.classId,
                      child: Text(
                        t('Saved class roster', 'Senarai kelas tersimpan'),
                      ),
                    ),
                  for (final c in widget.store.classes)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: _draft.results.isNotEmpty
                    ? null
                    : (id) {
                        final c = widget.store.classById(id!)!;
                        setState(
                          () => _draft = _draft.copyWith(
                            classId: c.id,
                            pupils: List.of(c.pupils),
                            settings: c.settings ?? widget.store.settings,
                          ),
                        );
                        _autosave();
                      },
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('exam-name'),
                controller: _name,
                decoration: InputDecoration(
                  labelText: t('Assessment name', 'Nama pentaksiran'),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('exam-maximum'),
                controller: _maximum,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: t('Maximum possible mark', 'Markah penuh'),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${_draft.settings.schoolType} · ${_draft.settings.language.toUpperCase()}',
              ),
              const SizedBox(height: 20),
              TpCurriculumPicker(
                language: _draft.settings.language,
                selected: _draft.skillIds,
                onChanged: (ids) {
                  setState(() => _draft = _draft.copyWith(skillIds: ids));
                  _autosave();
                },
              ),
            ],
            if (_step == 0) ...[
              const SizedBox(height: 14),
              Text(
                '${t('Created', 'Dicipta')}: ${teachingDateTime(_draft.createdAt)}',
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('assessment-due'),
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  _draft.dueAt == null
                      ? t(
                          'Set due date and time',
                          'Tetapkan tarikh dan masa akhir',
                        )
                      : '${t('Due', 'Tarikh akhir')}: ${teachingDateTime(_draft.dueAt!)}',
                ),
                onPressed: () async {
                  final value = await pickTeachingDueDate(
                    context,
                    _draft.dueAt,
                    label: t(
                      'Review and support due date',
                      'Tarikh akhir semakan dan sokongan',
                    ),
                  );
                  if (value != null && mounted) {
                    setState(() => _draft = _draft.copyWith(dueAt: value));
                    await _persist();
                  }
                },
              ),
            ],
            if (_step == 1 || _step == 2) ...[
              Text(
                t(
                  'Take a photo, attach a PDF/image, or type/paste the content below.',
                  'Ambil foto, lampirkan PDF/imej, atau taip/tampal kandungan di bawah.',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _attach(true),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(t('Take photo', 'Ambil foto')),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _attach(false),
                    icon: const Icon(Icons.attach_file),
                    label: Text(t('Attach file', 'Lampirkan fail')),
                  ),
                ],
              ),
              if (ref != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(ref.name),
                  trailing: IconButton(
                    tooltip: t('Remove', 'Buang'),
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      _draft = _draft.copyWith(
                        clearPaper: _step == 1,
                        clearScheme: _step == 2,
                        results: invalidateAssessmentReviews(_draft),
                      );
                      await _persist();
                    },
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                key: ValueKey(
                  _step == 1 ? 'setup-paper-text' : 'setup-scheme-text',
                ),
                controller: _step == 1 ? _paper : _scheme,
                minLines: 8,
                maxLines: 18,
                decoration: InputDecoration(
                  labelText: labels[_step],
                  alignLabelWithHint: true,
                  hintText: _step == 1
                      ? t('Q1. …\nQ2. …', 'S1. …\nS2. …')
                      : t(
                          'Q1. Answer, working and marks\nQ2. …',
                          'S1. Jawapan, jalan kerja dan markah\nS2. …',
                        ),
                ),
              ),
            ],
            if (_step == 3) ...[
              ListTile(
                title: Text(_name.text),
                subtitle: Text(
                  '${widget.store.classById(_draft.classId)?.name ?? ''} · /${_maximum.text}',
                ),
              ),
              ListTile(
                title: Text(labels[1]),
                subtitle: Text(
                  _draft.paper?.name ?? t('Text saved', 'Teks disimpan'),
                ),
              ),
              ListTile(
                title: Text(t('Curriculum scope', 'Skop kurikulum')),
                subtitle: Text(
                  _draft.skillIds.isEmpty
                      ? t(
                          'Not selected; TP remains a separate teacher judgement.',
                          'Belum dipilih; TP kekal sebagai pertimbangan guru berasingan.',
                        )
                      : _draft.skillIds
                            .map(
                              (id) => curriculumSkill(
                                id,
                              )!.label(_draft.settings.language),
                            )
                            .join('\n'),
                ),
              ),
              ListTile(
                title: Text(labels[2]),
                subtitle: Text(
                  _draft.scheme?.name ?? t('Text saved', 'Teks disimpan'),
                ),
              ),
              Text(
                t(
                  'After completing setup, enter results. Class analysis appears only in Analysis after results are recorded.',
                  'Selepas persediaan selesai, masukkan keputusan. Analisis kelas hanya dipaparkan dalam Analisis selepas keputusan direkod.',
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
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('assessment-setup-next'),
              onPressed: _busy ? null : _next,
              child: Text(
                _step == 3
                    ? t('Complete setup', 'Selesaikan persediaan')
                    : t('Next', 'Seterusnya'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Map<String, PupilResult> invalidateAssessmentReviews(ClassAssessment a) =>
    a.results.map(
      (id, r) => MapEntry(
        id,
        r.copyWith(
          stage: r.files.isEmpty ? ScanStage.needed : ScanStage.uploaded,
          clearReview: true,
          findings: [],
          needs: r.needs.where((n) => n.origin != 'scan').toList(),
          reviewNote: '',
          error: '',
        ),
      ),
    );
