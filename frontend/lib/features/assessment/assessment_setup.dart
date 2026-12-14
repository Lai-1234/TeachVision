import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../theme/app_theme.dart';
import '../teaching/class_pages.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import '../teaching/workflow_visuals.dart';
import 'assessment_models.dart';
import 'assessment_pages.dart';
import 'evidence_repository.dart';
import '../mastery/tp_widgets.dart';
import 'curriculum_catalog.dart';
import 'question_generation.dart';

class AssessmentSetupPage extends StatefulWidget {
  const AssessmentSetupPage({
    super.key,
    required this.store,
    this.id,
    this.generateQuestions,
  });
  final TeachingStore store;
  final String? id;
  final AssessmentDraftGenerator? generateQuestions;
  @override
  State<AssessmentSetupPage> createState() => _AssessmentSetupPageState();
}

class _AssessmentSetupPageState extends State<AssessmentSetupPage> {
  late ClassAssessment _draft;
  late final TextEditingController _name, _maximum, _paper, _scheme, _prompt;
  late int _step;
  String _audience = 'class', _questionSource = 'existing', _format = 'mixed';
  int _count = 10;
  Timer? _timer;
  bool _busy = false,
      _generating = false,
      _generatedReviewed = false,
      _usedAi = false;
  GeneratedQuestionDraft? _generated;
  String? _generatedForKey;
  String? _error;
  bool get _working => _busy || _generating;
  String t(String en, String ms) => widget.store.text(en, ms);

  @override
  void initState() {
    super.initState();
    if (widget.id != null) {
      _draft = widget.store.assessment(widget.id!);
    } else {
      final c =
          widget.store.classes
              .where((c) => widget.store.visibleClass(c.id))
              .firstOrNull ??
          widget.store.classes.first;
      _draft = ClassAssessment(
        id: teachingId('exam'),
        classId: c.id,
        name: '',
        maximum: '50',
        pupils: List.of(c.pupils),
        settings: c.settings ?? widget.store.settings,
        createdAt: DateTime.now(),
        setupComplete: false,
        setupFlowVersion: 2,
      );
    }
    _step =
        (_draft.setupFlowVersion < 2
                ? (_draft.setupStep == 3
                      ? 2
                      : _draft.setupStep > 0
                      ? 1
                      : 0)
                : _draft.setupStep)
            .clamp(0, 2);
    if (!_draft.setupComplete) {
      _draft = _draft.copyWith(setupFlowVersion: 2, setupStep: _step);
    }
    _audience = _draft.studyGroupId == null ? 'class' : 'group';
    final saved = _draft.questionDraft;
    _name = TextEditingController(text: _draft.name);
    _maximum = TextEditingController(text: _draft.maximum);
    _paper = TextEditingController(text: _draft.paperText);
    _scheme = TextEditingController(text: _draft.schemeText);
    _prompt = TextEditingController(text: saved?['prompt'] as String? ?? '');
    _count = saved?['count'] as int? ?? 10;
    _format = saved?['format'] as String? ?? 'mixed';
    _usedAi = saved?['applied'] == true;
    _generatedForKey = saved?['contextKey'] as String?;
    if (saved?['response'] != null) {
      try {
        _generated = GeneratedQuestionDraft.fromJson(
          Map<String, dynamic>.from(saved!['response'] as Map),
        );
      } catch (_) {
        _generated = null;
      }
    }
    if (_generated != null || _prompt.text.isNotEmpty) _questionSource = 'ai';
    for (final c in [_name, _maximum, _paper, _scheme, _prompt]) {
      c.addListener(_autosave);
    }
    if (!_draft.setupComplete) scheduleMicrotask(_persist);
  }

  void _autosave() {
    if (_generated != null &&
        _generatedReviewed &&
        _generatedForKey != _generationKey() &&
        mounted) {
      setState(() => _generatedReviewed = false);
    }
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), _persist);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_name, _maximum, _paper, _scheme, _prompt]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<bool> _persist({bool complete = false}) async {
    _timer?.cancel();
    if (_draft.setupComplete) return true;
    try {
      scoreBand(null, _maximum.text, ResultStatus.unmarked);
      final changed =
          _draft.paperText != _paper.text || _draft.schemeText != _scheme.text;
      _draft = _draft.copyWith(
        name: _name.text.trim(),
        maximum: _maximum.text.trim(),
        paperText: _paper.text,
        schemeText: _scheme.text,
        setupStep: _step,
        setupFlowVersion: 2,
        questionDraft: {
          'prompt': _prompt.text,
          'format': _format,
          'count': _count,
          'applied': _usedAi,
          if (_generatedForKey != null) 'contextKey': _generatedForKey,
          if (_generated != null) 'response': _generated!.toJson(),
        },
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
    if (!_working && await _persist() && mounted) Navigator.pop(context);
  }

  Future<void> _previous() async {
    if (_working || _step == 0) return;
    if (await _persist() && mounted) {
      setState(() => _step--);
      await _persist();
    }
  }

  Future<void> _next() async {
    if (_working) return;
    setState(() => _busy = true);
    try {
      if (_step == 0 &&
          (_name.text.trim().isEmpty ||
              _draft.pupils.isEmpty ||
              _draft.skillIds.isEmpty ||
              _draft.dueAt == null)) {
        setState(
          () => _error = t(
            'Add a name, audience, topic/skills and due date.',
            'Tambah nama, sasaran, topik/kemahiran dan tarikh akhir.',
          ),
        );
        return;
      }
      if (_step == 1 &&
          !_draft
              .copyWith(paperText: _paper.text, schemeText: _scheme.text)
              .hasPaper) {
        setState(
          () => _error = t(
            'Add the question paper by file, photo, text or a reviewed AI draft.',
            'Tambah kertas soalan melalui fail, foto, teks atau draf AI yang disemak.',
          ),
        );
        return;
      }
      if (_step == 1 &&
          !_draft
              .copyWith(paperText: _paper.text, schemeText: _scheme.text)
              .hasScheme) {
        setState(
          () => _error = t(
            'Add the answer scheme on this page before continuing.',
            'Tambah skema jawapan pada halaman ini sebelum meneruskan.',
          ),
        );
        return;
      }
      if (!await _persist() || !mounted) return;
      if (_step < 2) {
        setState(() {
          _step++;
          _error = null;
        });
        await _persist();
      } else {
        final confirmed = await teachingConfirm(
          context,
          title: t(
            'Complete assessment setup?',
            'Selesaikan persediaan pentaksiran?',
          ),
          message: t(
            'Confirm the audience, questions, answer scheme and maximum mark. Setup will be locked; results, reviews and the due date stay editable.',
            'Sahkan sasaran, soalan, skema jawapan dan markah penuh. Persediaan dikunci; keputusan, semakan dan tarikh akhir masih boleh diubah.',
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

  void _chooseClass(String id) {
    final c = widget.store.classById(id)!;
    setState(() {
      _draft = _draft.copyWith(
        classId: c.id,
        pupils: List.of(c.pupils),
        settings: c.settings ?? widget.store.settings,
        clearStudyGroup: true,
        clearQuestionDraft: true,
      );
      _generated = null;
      _generatedReviewed = false;
      _usedAi = false;
    });
    _autosave();
  }

  void _chooseGroup(String id) {
    final g = widget.store.groups.firstWhere((g) => g.id == id),
        c = widget.store.classById(
          widget.store.groups.firstWhere((g) => g.id == id).classId,
        )!;
    setState(() {
      _draft = _draft.copyWith(
        classId: c.id,
        pupils: c.pupils.where((p) => g.pupilIds.contains(p.id)).toList(),
        settings: c.settings ?? widget.store.settings,
        studyGroupId: g.id,
        studyGroupName: g.name,
        clearQuestionDraft: true,
      );
      _generated = null;
      _generatedReviewed = false;
      _usedAi = false;
    });
    _autosave();
  }

  Future<void> _attach({required bool camera, required bool scheme}) async {
    if (_working) return;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      String name;
      Uint8List bytes;
      if (camera) {
        final f = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: 1800,
          maxHeight: 1800,
          imageQuality: 85,
        );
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
        paper: scheme ? null : ref,
        scheme: scheme ? ref : null,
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
      FocusManager.instance.primaryFocus?.unfocus();
      if (mounted) setState(() => _busy = false);
    }
  }

  String _generationKey() => jsonEncode([
    _draft.classId,
    _draft.studyGroupId,
    _draft.pupils.map((p) => p.id).toList(),
    _draft.skillIds,
    _draft.settings.toJson(),
    _prompt.text,
    _count,
    _format,
    generationNeeds(widget.store, _draft),
  ]);
  Future<void> _generate() async {
    if (_working) return;
    if (_prompt.text.trim().length < 5) {
      setState(
        () => _error = t(
          'Describe the topic or type a question first.',
          'Huraikan topik atau taip soalan dahulu.',
        ),
      );
      return;
    }
    if (_generated != null) {
      final ok = await teachingConfirm(
        context,
        title: t('Generate another draft?', 'Jana draf lain?'),
        message: t(
          'This sends a new AI request. Existing question and answer text stays unchanged until you apply the new draft.',
          'Ini menghantar permintaan AI baharu. Teks soalan dan jawapan kekal sehingga draf baharu digunakan.',
        ),
        confirmLabel: t('Generate', 'Jana'),
        cancelLabel: t('Cancel', 'Batal'),
      );
      if (!ok || !mounted) return;
    }
    final key = _generationKey();
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      if (!await _persist()) return;
      final result =
          await (widget.generateQuestions ?? generateAssessmentQuestions)(
            widget.store,
            _draft,
            _prompt.text.trim(),
            _count,
            _format,
          );
      if (!mounted) return;
      if (_generationKey() != key) {
        setState(
          () => _error = t(
            'The request changed; the earlier draft was not applied.',
            'Permintaan berubah; draf terdahulu tidak digunakan.',
          ),
        );
        return;
      }
      setState(() {
        _generated = result;
        _generatedForKey = key;
        _generatedReviewed = false;
        _usedAi = false;
      });
      await _persist();
    } on TimeoutException {
      if (mounted) {
        setState(
          () => _error = t(
            'AI timed out; it may still be processing. Your materials are unchanged. Retry only when ready.',
            'AI tamat masa; mungkin masih diproses. Bahan dikekalkan. Cuba semula apabila bersedia.',
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is StateError
              ? e.message.toString()
              : t(
                  'The AI draft could not be checked. Your existing materials are unchanged.',
                  'Draf AI tidak dapat disemak. Bahan sedia ada dikekalkan.',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _applyGenerated() async {
    if (_generated == null || !_generatedReviewed || _working) return;
    if (_generatedForKey != _generationKey()) {
      setState(
        () => _error = t(
          'The request or recorded needs changed. Generate and review a fresh draft.',
          'Permintaan atau keperluan direkod berubah. Jana dan semak draf baharu.',
        ),
      );
      return;
    }
    if (_draft.hasPaper ||
        _draft.hasScheme ||
        _paper.text.isNotEmpty ||
        _scheme.text.isNotEmpty) {
      final ok = await teachingConfirm(
        context,
        title: t('Replace draft materials?', 'Ganti bahan draf?'),
        message: t(
          'Use these reviewed AI questions and answers in place of the current draft files/text. Original assessment results and TP records are not changed.',
          'Gunakan soalan dan jawapan AI disemak ini menggantikan fail/teks draf semasa. Keputusan dan rekod TP tidak berubah.',
        ),
        confirmLabel: t('Use this draft', 'Gunakan draf ini'),
        cancelLabel: t('Cancel', 'Batal'),
      );
      if (!ok || !mounted) return;
    }
    final draft = _generated!;
    setState(() {
      _paper.text = draft.paperText;
      _scheme.text = draft.schemeText;
      _maximum.text = '${draft.maximum}';
      if (_name.text.trim().isEmpty) _name.text = draft.title;
      _usedAi = true;
      _draft = _draft.copyWith(clearPaper: true, clearScheme: true);
    });
    await _persist();
  }

  Widget _attachmentCard(bool scheme) {
    final ref = scheme ? _draft.scheme : _draft.paper;
    final title = scheme
        ? t('Answer scheme', 'Skema jawapan')
        : t('Question paper', 'Kertas soalan');
    final buttonStyle = ButtonStyle(
      splashFactory: NoSplash.splashFactory,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: AppColors.brand,
          width: states.contains(WidgetState.focused) ? 2 : 1,
        ),
      ),
    );
    return TeachingCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                scheme ? Icons.fact_check_outlined : Icons.description_outlined,
                color: AppColors.brand,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                key: Key(scheme ? 'scheme-photo' : 'paper-photo'),
                style: buttonStyle,
                onPressed: _working
                    ? null
                    : () => _attach(camera: true, scheme: scheme),
                icon: const Icon(Icons.camera_alt_outlined),
                label: Text(t('Take photo', 'Ambil foto')),
              ),
              OutlinedButton.icon(
                key: Key(scheme ? 'scheme-upload' : 'paper-upload'),
                style: buttonStyle,
                onPressed: _working
                    ? null
                    : () => _attach(camera: false, scheme: scheme),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(t('Upload file', 'Muat naik fail')),
              ),
            ],
          ),
          if (ref != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insert_drive_file_outlined),
              title: Text(ref.name),
              subtitle: Text(
                '${(ref.size / 1024).toStringAsFixed(0)} KB · ${t('Saved on this device', 'Disimpan pada peranti ini')}',
              ),
              trailing: IconButton(
                tooltip: t('Remove', 'Buang'),
                icon: const Icon(Icons.close),
                onPressed: _working
                    ? null
                    : () async {
                        setState(
                          () => _draft = _draft.copyWith(
                            clearPaper: !scheme,
                            clearScheme: scheme,
                            results: invalidateAssessmentReviews(_draft),
                          ),
                        );
                        await _persist();
                      },
              ),
            ),
          const SizedBox(height: 14),
          TextField(
            key: ValueKey(scheme ? 'setup-scheme-text' : 'setup-paper-text'),
            controller: scheme ? _scheme : _paper,
            enabled: !_working,
            minLines: 4,
            maxLines: 14,
            decoration: InputDecoration(
              labelText: scheme
                  ? t('Type or paste answers', 'Taip atau tampal jawapan')
                  : t('Type or paste questions', 'Taip atau tampal soalan'),
              alignLabelWithHint: true,
              hintText: scheme
                  ? t(
                      'Q1. Answer, working and marks',
                      'S1. Jawapan, jalan kerja dan markah',
                    )
                  : t('Q1. Calculate 3/4 ÷ 1/8…', 'S1. Hitung 3/4 ÷ 1/8…'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _aiComposer() {
    final needs = generationNeeds(widget.store, _draft);
    return TeachingCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            color: AppColors.brand,
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            t(
              'Describe the practice you need',
              'Huraikan latihan yang diperlukan',
            ),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            t(
              'Create new questions from your request and the selected pupils’ recorded needs. Review every question, answer and mark before use.',
              'Cipta soalan baharu daripada permintaan dan keperluan direkod murid terpilih. Semak setiap soalan, jawapan dan markah sebelum guna.',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('generation-prompt'),
            controller: _prompt,
            enabled: !_working,
            minLines: 3,
            maxLines: 7,
            decoration: InputDecoration(
              labelText: t(
                'Topic, description or example question',
                'Topik, huraian atau contoh soalan',
              ),
              hintText: t(
                'Create fraction questions suitable for 6C. Focus on dividing fractions and use the recorded learning needs.',
                'Cipta soalan pecahan sesuai untuk 6C. Fokus pembahagian pecahan dan gunakan keperluan pembelajaran direkod.',
              ),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            key: const Key('generation-format'),
            initialValue: _format,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: t('Question format', 'Format soalan'),
            ),
            items: [
              DropdownMenuItem(
                value: 'objective',
                child: Text(
                  t('Objective · multiple choice', 'Objektif · aneka pilihan'),
                ),
              ),
              DropdownMenuItem(
                value: 'subjective',
                child: Text(
                  t(
                    'Subjective · written answers',
                    'Subjektif · jawapan bertulis',
                  ),
                ),
              ),
              DropdownMenuItem(
                value: 'mixed',
                child: Text(
                  t(
                    'Mixed objective and subjective',
                    'Gabungan objektif dan subjektif',
                  ),
                ),
              ),
            ],
            onChanged: _working
                ? null
                : (v) {
                    setState(() => _format = v!);
                    _autosave();
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: const Key('generation-count'),
            initialValue: _count,
            decoration: InputDecoration(
              labelText: t('Number of questions', 'Bilangan soalan'),
            ),
            items: [
              for (final n in [5, 10, 15, 20])
                DropdownMenuItem(value: n, child: Text('$n')),
            ],
            onChanged: _working
                ? null
                : (v) {
                    setState(() => _count = v!);
                    _autosave();
                  },
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              t(
                'Recorded needs used for this draft',
                'Keperluan direkod bagi draf ini',
              ),
            ),
            subtitle: Text(
              needs.isEmpty
                  ? t(
                      'No confirmed needs found; the teacher request will be used.',
                      'Tiada keperluan disahkan; permintaan guru akan digunakan.',
                    )
                  : '${needs.length} ${t('skills · selected audience only', 'kemahiran · sasaran terpilih sahaja')}',
            ),
            children: [
              Text(
                t(
                  'Known pupil names and contact patterns are removed. Check the prompt and anonymised notes before sending them to AI.',
                  'Nama murid yang diketahui dan pola maklumat hubungan dibuang. Semak permintaan dan catatan tanpa nama sebelum dihantar kepada AI.',
                ),
              ),
              for (final n in needs)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${curriculumSkill(n['skillId'] as String)!.label(_draft.settings.language)} · ${n['pupilCount']} ${t('pupils', 'murid')}',
                  ),
                  subtitle: Text((n['notes'] as List).join('\n')),
                ),
            ],
          ),
          if (_generating)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(
                    t(
                      'Waiting for AI to draft questions and answers. Existing materials stay unchanged.',
                      'Menunggu AI menyediakan soalan dan jawapan. Bahan sedia ada dikekalkan.',
                    ),
                  ),
                ],
              ),
            ),
          FilledButton.icon(
            key: const Key('generate-assessment-questions'),
            onPressed: _working ? null : _generate,
            icon: const Icon(Icons.auto_awesome),
            label: Text(t('Generate AI draft', 'Jana draf AI')),
          ),
          if (_generated != null) ...[
            if (_generatedForKey != _generationKey())
              Text(
                t(
                  'This preview belongs to an earlier request. Generate a fresh draft before applying it.',
                  'Pratonton ini daripada permintaan terdahulu. Jana draf baharu sebelum menggunakannya.',
                ),
              ),
            const Divider(height: 32),
            Text(
              _generated!.title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
            ),
            Text(
              '${_generated!.questions.length} ${t('questions', 'soalan')} · ${_generated!.maximum} ${t('marks', 'markah')}',
            ),
            Text(_generated!.rationale),
            ExpansionTile(
              title: Text(
                t(
                  'Preview questions and worked answers',
                  'Pratonton soalan dan jawapan lengkap',
                ),
              ),
              children: [
                for (var i = 0; i < _generated!.questions.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Q${i + 1}. ${_generated!.questions[i].stem}'),
                    subtitle: Text(
                      '${[for (var n = 0; n < _generated!.questions[i].options.length; n++) '${String.fromCharCode(65 + n)}. ${_generated!.questions[i].options[n]}'].join('\n')}\n${t('Answer', 'Jawapan')}: ${_generated!.questions[i].answer}\n${_generated!.questions[i].explanation}',
                    ),
                  ),
              ],
            ),
            CheckboxListTile(
              key: const Key('generation-reviewed'),
              contentPadding: EdgeInsets.zero,
              value: _generatedReviewed,
              onChanged: _working || _generatedForKey != _generationKey()
                  ? null
                  : (v) => setState(() => _generatedReviewed = v!),
              title: Text(
                t(
                  'I checked the questions, answers, suitability and marks.',
                  'Saya telah menyemak soalan, jawapan, kesesuaian dan markah.',
                ),
              ),
            ),
            OutlinedButton.icon(
              key: const Key('apply-generated-questions'),
              onPressed:
                  _generatedReviewed &&
                      !_working &&
                      _generatedForKey == _generationKey()
                  ? _applyGenerated
                  : null,
              icon: const Icon(Icons.playlist_add_check),
              label: Text(
                t(
                  'Use questions and answer scheme',
                  'Gunakan soalan dan skema jawapan',
                ),
              ),
            ),
            if (_usedAi)
              Text(
                t(
                  'Applied below. You can edit the questions and answer scheme before confirming setup.',
                  'Digunakan di bawah. Anda boleh menyunting soalan dan skema sebelum mengesahkan persediaan.',
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_draft.setupComplete) {
      return AssessmentDetailPage(store: widget.store, id: _draft.id);
    }
    final labels = [
      t('Choose your audience', 'Pilih sasaran'),
      t('Questions & answers', 'Soalan & jawapan'),
      t('Review assessment', 'Semak pentaksiran'),
    ];
    final groups = widget.store.groups
        .where((g) => widget.store.classById(g.classId) != null)
        .toList();
    final className =
        widget.store.classById(_draft.classId)?.name ??
        t('Saved class', 'Kelas tersimpan');
    return PopScope(
      canPop: _step == 0 && !_working,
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
            onPressed: _working
                ? null
                : () => _step > 0 ? _previous() : _exit(),
          ),
          title: Text(t('Assessment draft', 'Draf pentaksiran')),
          actions: [
            if (MediaQuery.sizeOf(context).width < 420)
              IconButton(
                key: const Key('save-assessment-draft'),
                onPressed: _working ? null : _exit,
                tooltip: t('Save & close', 'Simpan & tutup'),
                icon: const Icon(Icons.save_outlined),
              )
            else
              TextButton(
                key: const Key('save-assessment-draft'),
                onPressed: _working ? null : _exit,
                child: Text(t('Save & close', 'Simpan & tutup')),
              ),
          ],
        ),
        body: TeachingPageBody(
          key: ValueKey('assessment-stage-$_step'),
          title: labels[_step],
          subtitle: '${_step + 1} / 3',
          children: [
            AssessmentStepTrail(
              current: _step,
              labels: [
                t('Audience', 'Sasaran'),
                t('Materials', 'Bahan'),
                t('Review', 'Semak'),
              ],
            ),
            const SizedBox(height: 18),
            if (_step == 0) ...[
              WorkflowHero(
                icon: Icons.groups_outlined,
                title: t('Class or study group', 'Kelas atau kumpulan belajar'),
                message: t(
                  'Pupil lists are saved with this assessment.',
                  'Senarai murid disimpan bersama pentaksiran ini.',
                ),
                compact: true,
              ),
              const SizedBox(height: 18),
              TeachingCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      key: const Key('assessment-audience-type'),
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in [
                          ('class', Icons.school_outlined, t('Class', 'Kelas')),
                          (
                            'group',
                            Icons.group_outlined,
                            t('Study group', 'Kumpulan belajar'),
                          ),
                        ])
                          ChoiceChip(
                            label: Text(option.$3),
                            avatar: Icon(option.$2, size: 19),
                            showCheckmark: false,
                            selected: _audience == option.$1,
                            onSelected: _working || _draft.results.isNotEmpty
                                ? null
                                : (_) {
                                    setState(() => _audience = option.$1);
                                    if (_audience == 'class') {
                                      _chooseClass(
                                        widget.store
                                                .classById(_draft.classId)
                                                ?.id ??
                                            widget.store.classes.first.id,
                                      );
                                    } else if (groups.isNotEmpty) {
                                      _chooseGroup(groups.first.id);
                                    } else {
                                      setState(
                                        () => _draft = _draft.copyWith(
                                          pupils: [],
                                          clearStudyGroup: true,
                                        ),
                                      );
                                      _autosave();
                                    }
                                  },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_audience == 'class')
                      DropdownButtonFormField<String>(
                        key: ValueKey('assessment-class-${_draft.classId}'),
                        initialValue: _draft.classId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: t('Class', 'Kelas'),
                        ),
                        items: [
                          if (widget.store.classById(_draft.classId) == null)
                            DropdownMenuItem(
                              value: _draft.classId,
                              child: Text(className),
                            ),
                          for (final c in widget.store.classes)
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: _working || _draft.results.isNotEmpty
                            ? null
                            : (v) => _chooseClass(v!),
                      ),
                    if (_audience == 'group' &&
                        (groups.isNotEmpty || _draft.studyGroupId != null))
                      DropdownButtonFormField<String>(
                        key: ValueKey(
                          'assessment-study-group-${_draft.studyGroupId}',
                        ),
                        initialValue: _draft.studyGroupId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: t('Study group', 'Kumpulan belajar'),
                        ),
                        items: [
                          if (_draft.studyGroupId != null &&
                              !groups.any((g) => g.id == _draft.studyGroupId))
                            DropdownMenuItem(
                              value: _draft.studyGroupId,
                              child: Text(
                                _draft.studyGroupName ??
                                    t('Saved group', 'Kumpulan tersimpan'),
                              ),
                            ),
                          for (final g in groups)
                            DropdownMenuItem(
                              value: g.id,
                              child: Text(
                                '${widget.store.classById(g.classId)!.name} · ${g.name}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _working || _draft.results.isNotEmpty
                            ? null
                            : (v) => _chooseGroup(v!),
                      ),
                    if (_audience == 'group' &&
                        groups.isEmpty &&
                        _draft.studyGroupId == null) ...[
                      Text(
                        t(
                          'No study group yet. Create one in Class & Group.',
                          'Belum ada kumpulan belajar. Cipta dalam Kelas & Kumpulan.',
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => Scaffold(
                                appBar: AppBar(
                                  title: Text(
                                    t('Class & Group', 'Kelas & Kumpulan'),
                                  ),
                                ),
                                body: TeachingClassesPage(store: widget.store),
                              ),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                        child: Text(
                          t('Open Class & Group', 'Buka Kelas & Kumpulan'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      _audience == 'group'
                          ? '${_draft.studyGroupName ?? ''} · $className · ${_draft.pupils.length} ${t('pupils', 'murid')}'
                          : '$className · ${_draft.pupils.length} ${t('pupils', 'murid')}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                key: const Key('exam-name'),
                controller: _name,
                decoration: InputDecoration(
                  labelText: t('Assessment name', 'Nama pentaksiran'),
                  hintText: t(
                    'For example, Fraction checkpoint',
                    'Contoh, Semakan pecahan',
                  ),
                ),
              ),
              const SizedBox(height: 14),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TeachingTag(
                    '${t('School', 'Sekolah')}: ${switch (_draft.settings.schoolType) {
                      'SK' => 'Sekolah Kebangsaan',
                      'SJKC' => 'SJK (Cina)',
                      _ => 'SJK (Tamil)',
                    }}',
                  ),
                  TeachingTag(
                    '${t('Assessment language', 'Bahasa pentaksiran')}: ${_draft.settings.language == 'ms' ? 'Bahasa Melayu' : 'English'}',
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
                onPressed: _working
                    ? null
                    : () async {
                        final due = await pickTeachingDueDate(
                          context,
                          _draft.dueAt,
                          label: t(
                            'Review and support due date',
                            'Tarikh akhir semakan dan sokongan',
                          ),
                        );
                        if (due != null && mounted) {
                          setState(() => _draft = _draft.copyWith(dueAt: due));
                          await _persist();
                        }
                      },
              ),
              ExpansionTile(
                key: const Key('assessment-curriculum'),
                tilePadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_tree_outlined),
                title: Text(
                  t('Topic and skills', 'Topik dan kemahiran'),
                ),
                subtitle: Text(
                  '${_draft.skillIds.length} ${t('learning standards selected; this does not set TP.', 'standard dipilih; ini tidak menentukan TP.')}',
                ),
                children: [
                  TpCurriculumPicker(
                    language: _draft.settings.language,
                    selected: _draft.skillIds,
                    onChanged: (ids) {
                      setState(() {
                        _draft = _draft.copyWith(skillIds: ids);
                        _generated = null;
                        _generatedReviewed = false;
                      });
                      _autosave();
                    },
                  ),
                ],
              ),
            ],
            if (_step == 1) ...[
              WorkflowHero(
                icon: Icons.description_outlined,
                title: t(
                  'Keep the paper and answers together',
                  'Simpan soalan dan jawapan bersama',
                ),
                message: t(
                  'Upload, photograph or type existing materials. Or ask AI for new questions, then review and apply its draft.',
                  'Muat naik, ambil foto atau taip bahan sedia ada. Atau minta soalan baharu daripada AI, kemudian semak dan gunakan drafnya.',
                ),
                compact: true,
              ),
              const SizedBox(height: 16),
              Wrap(
                key: const Key('assessment-question-source'),
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in [
                    (
                      'existing',
                      Icons.upload_file_outlined,
                      t('Upload / type', 'Muat naik / taip'),
                    ),
                    (
                      'ai',
                      Icons.auto_awesome_outlined,
                      t('AI draft', 'Draf AI'),
                    ),
                  ])
                    ChoiceChip(
                      label: Text(option.$3),
                      avatar: Icon(option.$2, size: 19),
                      showCheckmark: false,
                      selected: _questionSource == option.$1,
                      onSelected: _working
                          ? null
                          : (_) => setState(() => _questionSource = option.$1),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (_questionSource == 'ai') ...[
                _aiComposer(),
                const SizedBox(height: 18),
              ],
              _attachmentCard(false),
              const SizedBox(height: 18),
              _attachmentCard(true),
            ],
            if (_step == 2) ...[
              WorkflowHero(
                icon: Icons.fact_check_outlined,
                title: t(
                  'Ready for your final check',
                  'Sedia untuk semakan akhir',
                ),
                message: t(
                  'Confirm the audience, paper, answers and marks before locking the setup.',
                  'Sahkan sasaran, soalan, jawapan dan markah sebelum mengunci persediaan.',
                ),
                compact: true,
              ),
              const SizedBox(height: 18),
              TeachingCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.assignment_outlined),
                      title: Text(_name.text),
                      subtitle: Text('$className · /${_maximum.text}'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.groups_outlined),
                      title: Text(_draft.studyGroupName ?? className),
                      subtitle: Text(
                        '${_draft.pupils.length} ${t('pupils · saved audience', 'murid · sasaran tersimpan')}',
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text(t('Question paper', 'Kertas soalan')),
                      subtitle: Text(
                        _draft.paper?.name ??
                            t('Question text saved', 'Teks soalan disimpan'),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.fact_check_outlined),
                      title: Text(t('Answer scheme', 'Skema jawapan')),
                      subtitle: Text(
                        _draft.scheme?.name ??
                            t('Answer text saved', 'Teks jawapan disimpan'),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.score_outlined),
                      title: Text(
                        '${t('Maximum mark', 'Markah penuh')}: ${_maximum.text}',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t(
                  'Next: enter or import already-marked results. TP remains a separate teacher judgement.',
                  'Seterusnya: masukkan atau import keputusan bertanda. TP kekal sebagai pertimbangan guru berasingan.',
                ),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _error!,
                  key: const Key('assessment-setup-error'),
                  style: const TextStyle(color: AppColors.dangerInk),
                ),
              ),
            const SizedBox(height: 22),
            FilledButton.icon(
              key: const Key('assessment-setup-next'),
              onPressed: _working ? null : _next,
              icon: Icon(_step == 2 ? Icons.check : Icons.arrow_forward),
              label: Text(
                _step == 2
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
