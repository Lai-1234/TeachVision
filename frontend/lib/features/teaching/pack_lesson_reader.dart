import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'pack_cycle.dart';
import 'pack_visual.dart';
import 'teaching_models.dart';
import 'teaching_widgets.dart';

/// Pupil-facing sequence. Answers and teacher preparation live outside this view.
class PackLessonReader extends StatefulWidget {
  const PackLessonReader({
    super.key,
    required this.pack,
    required this.language,
    required this.onPrint,
    required this.onCheck,
    required this.assigned,
    this.pupilOnly = false,
  });
  final TeachingPack pack;
  final String language;
  final void Function(Map<String, dynamic>) onPrint;
  final VoidCallback onCheck;
  final bool assigned;
  final bool pupilOnly;
  @override
  State<PackLessonReader> createState() => _PackLessonReaderState();
}

class _PackLessonReaderState extends State<PackLessonReader> {
  int stage = 0;
  final _chapter = GlobalKey();
  String t(String en, String ms) => widget.language == 'ms' ? ms : en;
  void changeStage(int value) {
    setState(() => stage = value);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _chapter.currentContext != null) {
        Scrollable.ensureVisible(
          _chapter.currentContext!,
          duration: const Duration(milliseconds: 200),
          alignment: 0.05,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final reader = widget.pack.module['reader'] as Map?;
    final keys = ['notes', 'examples', 'practice', 'assessment'];
    final labels = [
      t('Learn', 'Belajar'),
      t('See examples', 'Lihat contoh'),
      t('Practise', 'Latihan'),
      t('Check understanding', 'Semak kefahaman'),
    ];
    final icons = [
      Icons.auto_stories_outlined,
      Icons.account_tree_outlined,
      Icons.edit_note_outlined,
      Icons.fact_check_outlined,
    ];
    final component = packComponent(widget.pack, keys[stage]);
    final visuals = stage == 0 && reader != null
        ? [reader['visual']]
        : component['visuals'] as List? ?? [];
    final questions = component['questions'] as List;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TeachingCard(
          backgroundColor: AppColors.mint,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.flag_outlined, color: AppColors.brand),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Learning goal', 'Matlamat pembelajaran'),
                      style: AppType.action,
                    ),
                    Text(
                      reader?['goal'] as String? ??
                          t(
                            'Explain the idea, practise the method and show your working.',
                            'Terangkan idea, latih kaedah dan tunjukkan jalan kerja.',
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < labels.length; i++)
              ChoiceChip(
                key: ValueKey('lesson-stage-$i'),
                selected: stage == i,
                avatar: Icon(icons[i], size: 18, color: AppColors.brand),
                label: Text('${i + 1}. ${labels[i]}'),
                onSelected: (_) => changeStage(i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: TeachingCard(
            key: _chapter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.brand,
                      child: Icon(icons[stage], color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(labels[stage], style: AppType.page)),
                  ],
                ),
                const SizedBox(height: 16),
                if (stage == 0) ...[
                  Text(
                    reader?['idea'] as String? ?? component['body'] as String,
                    style: const TextStyle(fontSize: 17, height: 1.6),
                  ),
                  for (final v in visuals)
                    PackVisual(visual: Map<String, dynamic>.from(v as Map)),
                  if (reader?['remember'] != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('Remember', 'Ingat'), style: AppType.action),
                          Text(reader!['remember'] as String),
                        ],
                      ),
                    ),
                ] else if (stage == 1 && reader != null) ...[
                  for (
                    var i = 0;
                    i < (reader['examples'] as List).length;
                    i++
                  ) ...[
                    Text(
                      '${t('Example', 'Contoh')} ${i + 1}',
                      style: AppType.action,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      reader['examples'][i]['question'] as String,
                      style: AppType.section,
                    ),
                    const SizedBox(height: 8),
                    PackVisual(
                      visual: {
                        'kind': 'steps',
                        'title': t('Follow the method', 'Ikuti kaedah'),
                        'labels': reader['examples'][i]['steps'],
                        'values': <num>[],
                        'denominator': 1,
                        'caption':
                            '${t('Answer', 'Jawapan')}: ${reader['examples'][i]['answer']}',
                      },
                    ),
                    if (i < (reader['examples'] as List).length - 1)
                      const Divider(height: 28),
                  ],
                ] else ...[
                  Text(
                    component['body'] as String,
                    style: const TextStyle(height: 1.6),
                  ),
                  for (final v in visuals)
                    PackVisual(visual: Map<String, dynamic>.from(v as Map)),
                  if (questions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      t(
                        'Write your answers on paper. Show how you worked them out.',
                        'Tulis jawapan pada kertas. Tunjukkan jalan kerja.',
                      ),
                      style: AppType.supporting,
                    ),
                    for (var i = 0; i < questions.length; i++)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: i.isEven ? AppColors.mint : AppColors.section,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.brand,
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    questions[i]['prompt'] as String,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      height: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${questions[i]['marks']} ${t('marks', 'markah')}',
                                    style: AppType.supporting,
                                  ),
                                  const SizedBox(height: 22),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
                const SizedBox(height: 16),
                if (!widget.pupilOnly)
                  OutlinedButton.icon(
                    onPressed: () => widget.onPrint(component),
                    icon: const Icon(Icons.print_outlined),
                    label: Text(
                      t('Print pupil page / PDF', 'Cetak halaman murid / PDF'),
                    ),
                  ),
                if (stage == 3 && widget.pupilOnly) ...[
                  const SizedBox(height: 12),
                  Text(
                    t(
                      'Give your answers and working to your teacher.',
                      'Serahkan jawapan dan jalan kerja kepada guru.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: widget.onCheck,
                    icon: const Icon(Icons.check),
                    label: Text(t('Finish lesson', 'Selesai pelajaran')),
                  ),
                ],
                if (stage == 3 && !widget.pupilOnly) ...[
                  const SizedBox(height: 12),
                  Text(
                    t(
                      'Teacher: after pupils finish, record their marks and review their working.',
                      'Guru: selepas murid selesai, rekod markah dan semak jalan kerja mereka.',
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: widget.onCheck,
                    icon: const Icon(Icons.fact_check_outlined),
                    label: Text(
                      widget.assigned
                          ? t('Record pupil answers', 'Rekod jawapan murid')
                          : t('Use with my class', 'Gunakan bersama kelas'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (stage > 0)
              OutlinedButton.icon(
                onPressed: () => changeStage(stage - 1),
                icon: const Icon(Icons.arrow_back),
                label: Text(t('Back', 'Kembali')),
              ),
            if (stage < 3)
              FilledButton.icon(
                key: const Key('lesson-next'),
                onPressed: () => changeStage(stage + 1),
                icon: const Icon(Icons.arrow_forward),
                label: Text('${t('Next', 'Seterusnya')}: ${labels[stage + 1]}'),
              ),
          ],
        ),
      ],
    );
  }
}

class PupilLessonPage extends StatelessWidget {
  const PupilLessonPage({
    super.key,
    required this.pack,
    required this.language,
  });
  final TeachingPack pack;
  final String language;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(pack.title)),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: PackLessonReader(
            pack: pack,
            language: language,
            pupilOnly: true,
            assigned: true,
            onPrint: (_) {},
            onCheck: () => Navigator.pop(context),
          ),
        ),
      ),
    ),
  );
}
