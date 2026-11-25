import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/assignment_pages.dart';
import '../teaching/pack_detail_page.dart';
import '../teaching/teaching_models.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'curriculum_catalog.dart';
import 'year6_materials.dart';

TeachingPack compileYearSixWorksheet(
  List<String> codes,
  String language,
  int count, {
  Random? random,
}) {
  final unique = codes.toSet();
  if (unique.isEmpty) {
    throw ArgumentError('Choose at least one learning standard.');
  }
  final packs = [
    for (final code in unique) createYearSixSkillPack(code, language),
  ];
  final bank = [for (final p in packs) ...p.questions];
  if (count < unique.length || count > bank.length) {
    throw ArgumentError(
      'Choose a question count between the selected-standard count and the available question count.',
    );
  }
  final rng = random ?? Random();
  final selected = <PracticeItem>[];
  for (final p in packs) {
    final choices = List<PracticeItem>.of(p.questions)..shuffle(rng);
    selected.add(choices.first);
  }
  bank.removeWhere(selected.contains);
  bank.shuffle(rng);
  selected.addAll(bank.take(count - selected.length));
  selected.shuffle(rng);
  final ms = language == 'ms' || language == 'Bahasa Melayu';
  return TeachingPack(
    id: teachingId('worksheet'),
    templateId: 'custom',
    title: ms
        ? 'Latihan Tahun 6 · ${unique.join(', ')}'
        : 'Year 6 practice · ${unique.join(', ')}',
    topic: packs.map((p) => p.topic).toSet().join(' / '),
    difficulty: 'Standard',
    language: ms ? 'Bahasa Melayu' : 'English',
    observation: ms
        ? 'Latihan bagi standard yang dipilih guru.'
        : 'Practice for teacher-selected learning standards.',
    explanation: packs.map((p) => '${p.title}\n${p.explanation}').join('\n\n'),
    example: packs.map((p) => '${p.title}\n${p.example}').join('\n\n'),
    teachingNotes: packs.map((p) => p.teachingNotes).toSet().join('\n\n'),
    questions: selected,
    followUp: [for (final p in packs) ...p.followUp],
    updatedAt: DateTime.now(),
    skillIds: [for (final p in packs) ...p.skillIds],
    sourceNote: ms
        ? 'Disusun daripada bank soalan asal TeachVision berpandukan KSSR Tahun 6. Semakan guru diperlukan.'
        : 'Compiled from the original TeachVision question bank aligned to KSSR Year 6. Teacher review required.',
  );
}

class WorksheetBuilderPage extends StatefulWidget {
  const WorksheetBuilderPage({
    super.key,
    required this.store,
    this.language = 'en',
  });
  final TeachingStore store;
  final String language;
  @override
  State<WorksheetBuilderPage> createState() => _WorksheetBuilderPageState();
}

class _WorksheetBuilderPageState extends State<WorksheetBuilderPage> {
  late String _language = widget.language;
  final _codes = <String>{};
  int _count = 3;
  TeachingTarget? _target;
  String? _error;
  String t(String en, String ms) => _language == 'ms' ? ms : en;
  void buildWorksheet() {
    try {
      final pack = compileYearSixWorksheet(_codes.toList(), _language, _count);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PackDetailPage(
            store: widget.store,
            initialPack: pack,
            assignmentTarget: _target,
          ),
        ),
      );
    } catch (_) {
      setState(
        () => _error = t(
          'Choose a question count that covers each selected standard. Each standard supplies three different questions.',
          'Pilih bilangan soalan yang merangkumi setiap standard terpilih. Setiap standard membekalkan tiga soalan berbeza.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics = curriculumSkills.map((s) => s.topicEn).toSet();
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Generate new worksheet', 'Jana lembaran kerja baharu')),
      ),
      body: TeachingPageBody(
        title: t('Build your worksheet', 'Sediakan lembaran kerja'),
        subtitle: t(
          'Choose learning standards and combine questions from the Year 6 question bank. Review the draft before printing or assigning.',
          'Pilih standard pembelajaran dan gabungkan soalan bank Tahun 6. Semak draf sebelum mencetak atau menugaskan.',
        ),
        children: [
          TeachingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _language,
                  decoration: InputDecoration(
                    labelText: t('Materials language', 'Bahasa bahan'),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'ms', child: Text('Bahasa Melayu')),
                  ],
                  onChanged: (v) => setState(() => _language = v!),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _count,
                  decoration: InputDecoration(
                    labelText: t('Number of questions', 'Bilangan soalan'),
                  ),
                  items: [
                    for (final n in [3, 5, 8])
                      DropdownMenuItem(value: n, child: Text('$n')),
                  ],
                  onChanged: (v) => setState(() => _count = v!),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final target = await Navigator.push<TeachingTarget>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            SelectAssignmentTargetPage(store: widget.store),
                      ),
                    );
                    if (target != null && mounted) {
                      setState(() => _target = target);
                    }
                  },
                  icon: const Icon(Icons.groups_outlined),
                  label: Text(
                    _target == null
                        ? t(
                            'Choose class or study group (optional)',
                            'Pilih kelas atau kumpulan (pilihan)',
                          )
                        : _target!.groupId == null
                        ? widget.store.classById(_target!.classId)!.name
                        : widget.store.groups
                              .firstWhere((g) => g.id == _target!.groupId)
                              .name,
                  ),
                ),
                if (_target != null)
                  TextButton(
                    onPressed: () => setState(() => _target = null),
                    child: Text(t('Clear recipients', 'Kosongkan penerima')),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (final topic in topics)
            ExpansionTile(
              title: Text(
                _language == 'ms'
                    ? curriculumSkills
                          .firstWhere((s) => s.topicEn == topic)
                          .topicMs
                    : topic,
              ),
              children: [
                for (final skill in curriculumSkills.where(
                  (s) => s.topicEn == topic,
                ))
                  SwitchListTile.adaptive(
                    key: ValueKey('worksheet-skill-${skill.code}'),
                    title: Text(skill.label(_language)),
                    value: _codes.contains(skill.code),
                    onChanged: (v) => setState(() {
                      v ? _codes.add(skill.code) : _codes.remove(skill.code);
                      _error = null;
                    }),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          Text(
            '${_codes.length} ${t('standards selected', 'standard dipilih')} · ${_codes.length * 3} ${t('available questions', 'soalan tersedia')}',
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.dangerInk),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('build-worksheet'),
            onPressed: _codes.isEmpty ? null : buildWorksheet,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: Text(
              t('Create worksheet draft', 'Cipta draf lembaran kerja'),
            ),
          ),
        ],
      ),
    );
  }
}
