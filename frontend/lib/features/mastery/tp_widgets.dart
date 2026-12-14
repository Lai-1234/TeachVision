import 'package:flutter/material.dart';
import '../assessment/curriculum_catalog.dart';
import '../teaching/teaching_widgets.dart';
import 'tp_content_standards.dart';
import 'tp_curriculum.dart';

class TpCurriculumPicker extends StatelessWidget {
  const TpCurriculumPicker({
    super.key,
    required this.language,
    required this.selected,
    required this.onChanged,
  });
  final String language;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        language == 'ms'
            ? 'Topik, Standard Kandungan dan Standard Pembelajaran'
            : 'Topic, Content Standard (SK) and Learning Standard (SP)',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      Text(
        language == 'ms'
            ? '${selected.length} standard dipilih. Pilihan ini tidak menentukan TP.'
            : '${selected.length} standards selected. These selections do not determine TP.',
      ),
      for (final topic in tpTopics)
        ExpansionTile(
          key: ValueKey('tp-curriculum-${topic.code}'),
          tilePadding: EdgeInsets.zero,
          title: Text(topic.label(language)),
          children: [
            for (final sk in topic.skills.map(contentStandardCode).toSet()) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${language == 'ms' ? 'Standard Kandungan' : 'Content Standard'} (SK) $sk — ${language == 'ms' ? tpContentStandards[sk]!.$2 : tpContentStandards[sk]!.$1}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              for (final skill in topic.skills.where(
                (s) => contentStandardCode(s) == sk,
              ))
                CheckboxListTile(
                  key: ValueKey('tp-skill-${skill.code}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text('SP ${skill.label(language)}'),
                  value: selected.contains(skill.id),
                  onChanged: (value) => onChanged([
                    ...selected.where((id) => id != skill.id),
                    if (value == true) skill.id,
                  ]),
                ),
            ],
            TpDescriptorReference(topicCode: topic.code, language: language),
          ],
        ),
    ],
  );
}

class TpDescriptorReference extends StatelessWidget {
  const TpDescriptorReference({
    super.key,
    required this.topicCode,
    required this.language,
  });
  final String? topicCode;
  final String language;
  @override
  Widget build(BuildContext context) {
    final topic = tpTopic(topicCode), ms = language == 'ms';
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(
        ms ? 'Rujukan Standard Prestasi' : 'Performance descriptor reference',
      ),
      children: [
        if (topic != null) ...[
          for (var level = 1; level <= 6; level++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('TP$level'),
              subtitle: Text(topic.descriptor(level, language)),
            ),
        ] else ...[
          Text(
            ms
                ? 'Pertimbangan keseluruhan merangkumi kandungan, kemahiran proses, sikap dan nilai. Semak deskriptor DSKP yang berkenaan dan pelbagai bukti sepanjang pembelajaran; jangan puratakan TP topik atau tukar peratus kepada TP.'
                : 'Overall judgement includes content, process skills, attitudes and values. Review the applicable DSKP descriptors and varied evidence over time; do not average topic TPs or convert percentages into TP.',
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

String tpScopeLabel(
  String? topicCode,
  Iterable<String> skillIds,
  String language,
) {
  final topic = tpTopic(topicCode);
  if (topic == null) {
    final codes = skillIds
        .map((id) => curriculumSkill(id)?.code ?? id)
        .join(', ');
    return language == 'ms'
        ? 'Kelompok kemahiran pentaksiran${codes.isEmpty ? '' : ' · $codes'}'
        : 'Assessment skill group${codes.isEmpty ? '' : ' · $codes'}';
  }
  final codes = skillIds
      .map((id) => curriculumSkill(id)?.code ?? id)
      .join(', ');
  return '${topic.label(language)}${codes.isEmpty ? '' : ' · SP $codes'}';
}

String tpLevelLabel(int? level, String language) => level == null
    ? (language == 'ms' ? 'Belum ditentukan' : 'Not yet determined')
    : 'TP$level';

class TpInformation extends StatelessWidget {
  const TpInformation({super.key, required this.language});
  final String language;
  @override
  Widget build(BuildContext context) => TeachingCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tahap Penguasaan (TP)',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          language == 'ms'
              ? 'Buka pentaksiran untuk melihat ringkasan dan merekod pertimbangan bagi kemahirannya.'
              : 'Open an assessment to review its summary and record a judgement for its skills.',
        ),
      ],
    ),
  );
}

class TpDescriptorHelp extends StatelessWidget {
  const TpDescriptorHelp({
    super.key,
    required this.skillIds,
    required this.language,
  });
  final List<String> skillIds;
  final String language;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: language == 'ms' ? 'Deskriptor TP' : 'TP descriptors',
    icon: const Icon(Icons.help_outline, size: 20),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(language == 'ms' ? 'Pertimbangan TP' : 'TP judgement'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final code
                    in skillIds
                        .map((id) => curriculumSkill(id)?.code.split('.').first)
                        .whereType<String>()
                        .toSet())
                  TpDescriptorReference(topicCode: code, language: language),
                if (skillIds.isEmpty)
                  Text(
                    language == 'ms'
                        ? 'Tetapkan kemahiran pentaksiran dahulu.'
                        : 'Set the assessment skills first.',
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(language == 'ms' ? 'Tutup' : 'Close'),
          ),
        ],
      ),
    ),
  );
}
