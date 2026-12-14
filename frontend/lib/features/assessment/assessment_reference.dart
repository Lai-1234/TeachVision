import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import '../teaching/pack_cycle.dart';
import 'assessment_models.dart';
import 'question_generation.dart';
import 'evidence_repository.dart';
import 'combined_review_card.dart';

/// Uses authoritative structured content only while it matches saved materials.
List<Map<String, dynamic>> referenceQuestions(
  TeachingStore store,
  ClassAssessment exam,
) {
  try {
    final response = exam.questionDraft?['response'];
    if (response is Map && exam.questionDraft?['applied'] == true) {
      final draft = GeneratedQuestionDraft.fromJson(
        Map<String, dynamic>.from(response),
      );
      if (draft.paperText == exam.paperText &&
          draft.schemeText == exam.schemeText) {
        return draft.questions
            .map(
              (q) => {
                'prompt': q.stem,
                'answer': q.answer,
                'options': q.options,
                'marks': q.marks,
                'explanation': q.explanation,
                'criteria': '',
              },
            )
            .toList();
      }
    }
    for (final assignment in store.interventions) {
      final part = exam.id == 'pack-exam-${assignment.id}'
          ? 'assessment'
          : exam.id == 'recheck-${assignment.id}'
          ? 'reassessment'
          : null;
      if (part == null) continue;
      final snapshot = packAssessment(assignment, part, exam.settings);
      if (snapshot.paperText == exam.paperText &&
          snapshot.schemeText == exam.schemeText) {
        return componentQuestions(assignment.pack, part)
            .map(
              (q) => {
                ...q,
                'criteria': q['markingCriteria'] ?? q['criteria'] ?? '',
              },
            )
            .toList();
      }
    }
  } catch (_) {
    // Older or edited materials retain their complete original text below.
  }
  return [];
}

Future<void> openMarkingReference(
  BuildContext context,
  TeachingStore store,
  ClassAssessment exam, {
  bool answers = true,
  EvidenceRepository? files,
}) async {
  final panel = _Reference(
    store: store,
    exam: exam,
    answers: answers,
    files: files,
  );
  if (MediaQuery.sizeOf(context).width < 768) {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(heightFactor: .94, child: panel),
    );
  } else {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        alignment: Alignment.centerRight,
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(width: 620, child: panel),
      ),
    );
  }
}

class _Reference extends StatefulWidget {
  const _Reference({
    required this.store,
    required this.exam,
    required this.answers,
    this.files,
  });
  final TeachingStore store;
  final ClassAssessment exam;
  final bool answers;
  final EvidenceRepository? files;
  @override
  State<_Reference> createState() => _ReferenceState();
}

class _ReferenceState extends State<_Reference> {
  late bool answers = widget.answers;
  Future<void> file(EvidenceFile f) async {
    if (!f.mime.contains('pdf')) {
      await showWorkPhoto(context, widget.store, f, files: widget.files);
      return;
    }
    try {
      final bytes = await (widget.files ?? createEvidenceRepository()).get(
        widget.store.scope,
        f.id,
      );
      if (bytes == null) throw StateError('Missing file');
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: Column(
            children: [
              AppBar(
                automaticallyImplyLeading: false,
                title: Text(f.name),
                actions: [
                  IconButton(
                    tooltip: widget.store.text('Close', 'Tutup'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: PdfPreview(
                  build: (_) async => bytes,
                  allowPrinting: false,
                  allowSharing: false,
                ),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        teachingMessage(
          context,
          widget.store.text(
            'File unavailable. Retry.',
            'Fail tidak tersedia. Cuba semula.',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.exam,
        t = widget.store.text,
        qs = referenceQuestions(widget.store, a);
    final criteria = qs.map((q) => q['criteria']?.toString() ?? '').toList();
    final common =
        criteria.isNotEmpty &&
        criteria.first.trim().isNotEmpty &&
        criteria.every((v) => v == criteria.first);
    final sum = qs.fold<num>(0, (n, q) => n + (q['marks'] as num));
    final mismatch = qs.isNotEmpty && sum != ExactMark.parse(a.maximum).value;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t('Marking reference', 'Rujukan pemarkahan'),
                  style: AppType.section,
                ),
              ),
              IconButton(
                tooltip: t('Close', 'Tutup'),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(a.name, style: AppType.section),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(t('Questions only', 'Soalan sahaja')),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(t('With answers', 'Dengan jawapan')),
                  ),
                ],
                selected: {answers},
                onSelectionChanged: (v) => setState(() => answers = v.single),
              ),
              const SizedBox(height: 12),
              if (mismatch)
                Text(
                  t(
                    'Question marks differ from the assessment maximum. Check assessment information.',
                    'Markah soalan berbeza daripada markah penuh. Semak maklumat pentaksiran.',
                  ),
                  style: const TextStyle(color: AppColors.amberInk),
                ),
              if (answers && common)
                TeachingCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('Marking criteria', 'Kriteria pemarkahan'),
                        style: AppType.section,
                      ),
                      SelectableText(criteria.first),
                    ],
                  ),
                ),
              for (var i = 0; i < qs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TeachingCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${t('Question', 'Soalan')} ${i + 1}  /  ${qs[i]['marks']} ${t('marks', 'markah')}',
                          style: AppType.supporting,
                        ),
                        _ReferenceText(qs[i]['prompt'] as String),
                        for (
                          var n = 0;
                          n < (qs[i]['options'] as List? ?? []).length;
                          n++
                        )
                          Text(
                            '${String.fromCharCode(65 + n)}. ${(qs[i]['options'] as List)[n]}',
                          ),
                        if (answers) ...[
                          const Divider(height: 20),
                          Text(
                            t('Answer', 'Jawapan'),
                            style: AppType.supporting,
                          ),
                          _ReferenceText(qs[i]['answer'] as String),
                          if (qs[i]['explanation'] is String)
                            SelectableText(qs[i]['explanation'] as String),
                          if (!common && criteria[i].isNotEmpty)
                            SelectableText(criteria[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              if (qs.isEmpty) ...[
                Text(
                  t('Question paper', 'Kertas soalan'),
                  style: AppType.section,
                ),
                if (a.paper != null)
                  ListTile(
                    title: Text(a.paper!.name),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => file(a.paper!),
                  ),
                SelectableText(
                  a.paperText.isEmpty
                      ? t('No text recorded.', 'Tiada teks direkod.')
                      : a.paperText,
                ),
                if (answers) ...[
                  const SizedBox(height: 16),
                  Text(
                    t('Answer scheme', 'Skema jawapan'),
                    style: AppType.section,
                  ),
                  if (a.scheme != null)
                    ListTile(
                      title: Text(a.scheme!.name),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () => file(a.scheme!),
                    ),
                  SelectableText(
                    a.schemeText.isEmpty
                        ? t('No text recorded.', 'Tiada teks direkod.')
                        : a.schemeText,
                  ),
                ],
              ] else
                ExpansionTile(
                  title: Text(t('Original materials', 'Bahan asal')),
                  children: [
                    SelectableText(a.paperText),
                    if (a.paper != null)
                      TextButton(
                        onPressed: () => file(a.paper!),
                        child: Text(a.paper!.name),
                      ),
                    if (answers) ...[
                      SelectableText(a.schemeText),
                      if (a.scheme != null)
                        TextButton(
                          onPressed: () => file(a.scheme!),
                          child: Text(a.scheme!.name),
                        ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReferenceText extends StatelessWidget {
  const _ReferenceText(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final trimmed = text.trim();
    if (trimmed.startsWith(r'\(') && trimmed.endsWith(r'\)')) {
      return Semantics(
        label: text,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Math.tex(
            trimmed.substring(2, trimmed.length - 2),
            textStyle: const TextStyle(fontSize: 20),
            onErrorFallback: (_) => SelectableText(text),
          ),
        ),
      );
    }
    return SelectableText(text, style: const TextStyle(fontSize: 16));
  }
}
