import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../assessment/curriculum_catalog.dart';
import 'assignment_pages.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';
import 'pack_generation.dart';
import 'pack_cycle.dart';
import 'pack_module_page.dart';

class PackModuleForm extends StatefulWidget {
  const PackModuleForm({
    super.key,
    required this.store,
    this.initialTarget,
    this.initialSkills = const [],
    this.parent,
    this.sourceAssessmentId,
    this.purpose = 'lesson',
    this.generator,
  });
  final TeachingStore store;
  final TeachingTarget? initialTarget;
  final List<String> initialSkills;
  final TeachingPack? parent;
  final String? sourceAssessmentId;
  final String purpose;
  final PackGenerator? generator;
  @override
  State<PackModuleForm> createState() => _PackModuleFormState();
}

class _PackModuleFormState extends State<PackModuleForm> {
  late TeachingTarget? _target = widget.initialTarget;
  late final _skills = {...widget.initialSkills};
  late String _language = widget.store.settings.language;
  int _duration = 60;
  final _teacherRequest = TextEditingController();
  @override
  void dispose() {
    _teacherRequest.dispose();
    super.dispose();
  }

  bool _busy = false;
  String? _error;
  TeachingPack? _pending;
  String t(String en, String ms) => widget.store.text(en, ms);
  Future<void> _generate() async {
    if (_target == null || _skills.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_pending == null) {
        final request = packGenerationRequest(
          widget.store,
          _target!,
          _skills.toList(),
          _language,
          _duration,
          purpose: widget.purpose,
          previous: widget.parent,
          sourceAssessmentId: widget.sourceAssessmentId,
          teacherRequest: _teacherRequest.text,
        );
        final draft =
            await (widget.generator?.call(request) ??
                generateTeachingPack(widget.store, request));
        _pending = packFromDraft(
          draft,
          skills: _skills.toList(),
          language: _language,
          duration: _duration,
          target: _target!,
          purpose: widget.purpose,
          parentId: widget.parent?.id,
          sourceAssessmentId: widget.sourceAssessmentId,
          teacherRequest: _teacherRequest.text,
        );
      }
      if (!await widget.store.putPack(_pending!)) {
        throw StateError('Save failed');
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              PackModulePage(store: widget.store, initialPack: _pending!),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _pending == null
              ? t(
                  'AI could not finish this pack. Check your connection and try again.',
                  'AI tidak dapat melengkapkan pek. Semak sambungan dan cuba semula.',
                )
              : t(
                  'The draft is ready but could not be saved. Retry to save it.',
                  'Draf sedia tetapi tidak dapat disimpan. Cuba simpan semula.',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classroom = widget.store.classById(_target?.classId ?? '');
    final group = widget.store.groups
        .where((g) => g.id == _target?.groupId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Create teaching pack', 'Cipta pek pengajaran')),
      ),
      body: TeachingPageBody(
        title: t('Year 6 mathematics', 'Matematik Tahun 6'),
        subtitle: t(
          'Choose recipients and learning standards. AI will draft the teaching materials and fresh assessment questions.',
          'Pilih penerima dan standard pembelajaran. AI akan menyediakan bahan pengajaran dan soalan pentaksiran baharu.',
        ),
        children: [
          TeachingCard(
            backgroundColor: AppColors.mint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.purpose == 'lesson'
                      ? t('Teaching pack', 'Pek pengajaran')
                      : widget.purpose == 'intervention'
                      ? t('Targeted intervention', 'Intervensi bersasar')
                      : t('Enrichment', 'Pengayaan'),
                  style: AppType.section,
                ),
                OutlinedButton.icon(
                  key: const Key('pack-target'),
                  onPressed: _busy || _pending != null
                      ? null
                      : () async {
                          final target = await Navigator.push<TeachingTarget>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SelectAssignmentTargetPage(
                                store: widget.store,
                              ),
                            ),
                          );
                          if (target != null && mounted) {
                            setState(() => _target = target);
                          }
                        },
                  icon: const Icon(Icons.groups_outlined),
                  label: Text(
                    group?.name ??
                        classroom?.name ??
                        t(
                          'Choose class or study group',
                          'Pilih kelas atau kumpulan',
                        ),
                  ),
                ),
                if (classroom != null)
                  Text(
                    '${group?.pupilIds.length ?? classroom.pupils.length} ${t('pupils', 'murid')}',
                    style: AppType.supporting,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _duration,
            decoration: InputDecoration(
              labelText: t('Teaching time', 'Masa pengajaran'),
            ),
            items: [
              for (final minutes in [30, 45, 60, 90, 120])
                DropdownMenuItem(value: minutes, child: Text('$minutes min')),
            ],
            onChanged: _busy || _pending != null
                ? null
                : (v) => setState(() => _duration = v!),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _language,
            decoration: InputDecoration(
              labelText: t('Materials language', 'Bahasa bahan'),
            ),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'ms', child: Text('Bahasa Melayu')),
            ],
            onChanged: _busy || _pending != null
                ? null
                : (v) => setState(() => _language = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('pack-teacher-request'),
            controller: _teacherRequest,
            maxLength: 1500,
            maxLines: 4,
            enabled: !_busy && _pending == null,
            decoration: InputDecoration(
              labelText: t(
                'Describe your teaching pack (optional)',
                'Terangkan pek pengajaran (pilihan)',
              ),
              hintText: t(
                'Use fraction bars, guided examples and short word problems for pupils who struggle with division.',
                'Gunakan bar pecahan, contoh berpandu dan masalah berayat ringkas untuk murid yang sukar membahagi.',
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                label: Text(t('Visual lesson', 'Pelajaran visual')),
                onPressed: _busy || _pending != null
                    ? null
                    : () => setState(
                        () => _teacherRequest.text = t(
                          'Use visual models, two worked examples, guided practice and a short independent check.',
                          'Gunakan model visual, dua contoh kerja, latihan berpandu dan semakan berdikari ringkas.',
                        ),
                      ),
              ),
              ActionChip(
                label: Text(
                  t('Target a misconception', 'Sasarkan salah faham'),
                ),
                onPressed: _busy || _pending != null
                    ? null
                    : () => setState(
                        () => _teacherRequest.text = t(
                          'Use recorded learning needs to explain the misconception with a diagram, scaffold practice and give fresh reassessment questions.',
                          'Gunakan keperluan direkod untuk menerangkan salah faham dengan rajah, latihan bertahap dan soalan pentaksiran semula baharu.',
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text: teachingPackPrompt(
                    widget.store,
                    _target,
                    _skills.toList(),
                    _language,
                    _duration,
                    _teacherRequest.text,
                  ),
                ),
              );
              if (context.mounted) {
                teachingMessage(
                  context,
                  t(
                    'Prompt copied. Paste it into your chosen AI tool.',
                    'Prompt disalin. Tampal ke alat AI pilihan anda.',
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_outlined),
            label: Text(
              t('Copy prompt for another AI', 'Salin prompt untuk AI lain'),
            ),
          ),
          const SizedBox(height: 16),
          teachingSection(
            t(
              'Learning standards (up to 4)',
              'Standard pembelajaran (sehingga 4)',
            ),
          ),
          for (final topic in curriculumSkills.map((s) => s.topicEn).toSet())
            ExpansionTile(
              title: Text(
                _language == 'ms'
                    ? curriculumSkills
                          .firstWhere((s) => s.topicEn == topic)
                          .topicMs
                    : topic,
              ),
              subtitle: Text(
                '${curriculumSkills.where((s) => s.topicEn == topic && _skills.contains(s.id)).length} ${t('selected', 'dipilih')}',
              ),
              children: [
                for (final skill in curriculumSkills.where(
                  (s) => s.topicEn == topic,
                ))
                  CheckboxListTile(
                    value: _skills.contains(skill.id),
                    title: Text(skill.label(_language)),
                    onChanged:
                        _busy ||
                            _pending != null ||
                            (!_skills.contains(skill.id) && _skills.length >= 4)
                        ? null
                        : (v) => setState(
                            () => v!
                                ? _skills.add(skill.id)
                                : _skills.remove(skill.id),
                          ),
                  ),
              ],
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
          if (_busy) ...[
            const LinearProgressIndicator(),
            Text(
              t(
                'Preparing materials, answers and reassessment questions...',
                'Menyediakan bahan, jawapan dan soalan pentaksiran semula...',
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('generate-teaching-pack'),
            onPressed: _busy || _target == null || _skills.isEmpty
                ? null
                : _generate,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: Text(
              _pending == null
                  ? t('Generate teaching pack', 'Jana pek pengajaran')
                  : t('Save draft again', 'Simpan draf semula'),
            ),
          ),
        ],
      ),
    );
  }
}
