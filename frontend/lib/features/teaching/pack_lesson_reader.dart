import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'pack_cycle.dart';
import 'pack_visual.dart';
import 'pack_lesson_plan.dart';
import 'pack_lesson_timeline.dart';
import 'teaching_models.dart';
import 'teaching_widgets.dart';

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
  final bool assigned, pupilOnly;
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

  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 10),
    child: Text(text, style: AppType.section),
  );
  Widget paragraphs(String text) =>
      Text(text, style: const TextStyle(fontSize: 16, height: 1.55));
  Widget steps(List<dynamic> items) => Column(
    children: [
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: AppColors.section,
                child: Text('${i + 1}', style: AppType.action),
              ),
              const SizedBox(width: 10),
              Expanded(child: paragraphs(items[i] as String)),
            ],
          ),
        ),
    ],
  );
  Widget questions(List<dynamic> items, {bool showMarks = false}) => Column(
    children: [
      for (var i = 0; i < items.length; i++)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceTint,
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
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    paragraphs(items[i]['prompt'] as String),
                    if (showMarks && (items[i]['marks'] as num? ?? 0) > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${items[i]['marks']} ${t('marks', 'markah')}',
                        style: AppType.supporting,
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
  Map<String, dynamic> printable(
    String title,
    Map<String, dynamic> body,
    Map cycle,
    Map? reader,
  ) {
    final result = <String, dynamic>{
      'key': lessonStageKeys[stage],
      'title': title,
      'body': body['body'] ?? '',
      'questions': List<dynamic>.from(body['questions'] as List? ?? []),
      'activities': <dynamic>[],
      'visuals': List<dynamic>.from(body['visuals'] as List? ?? []),
    };
    if (stage == 1 && reader != null) {
      result['body'] =
          '${reader['idea']}\n${(cycle['learnSteps'] as List? ?? []).join('\n')}\n${reader['remember']}';
      result['visuals'] = [reader['visual']];
      result['questions'] = cycle['quickChecks'] ?? [];
    }
    if (stage == 2) {
      result['questions'] = cycle['guidedChecks'] ?? [];
    }
    if (stage == 3) {
      final partner = cycle['partner'] as Map?;
      result['body'] = partner == null
          ? body['body']
          : '${partner['title']}\n${(partner['steps'] as List).join('\n')}\n${partner['deliverable']}';
      result['questions'] =
          partner?['checks'] ??
          (packComponent(widget.pack, 'practice')['questions'] as List)
              .take(2)
              .toList();
      if (partner == null) {
        final activities =
            packComponent(widget.pack, 'lessonPlan')['activities'] as List;
        result['body'] = activities.length == 7
            ? activities[3]['description']
            : t(
                'One partner solves and explains; the other checks. Swap roles for the next question.',
                'Seorang pasangan menyelesaikan dan menerangkan; seorang lagi menyemak. Tukar peranan bagi soalan berikutnya.',
              );
      }
    }
    if (stage == 4) {
      result['questions'] = [
        ...result['questions'] as List,
        for (final q in cycle['extraPractice'] as List? ?? [])
          {
            ...q as Map,
            'prompt':
                '${t('Optional extra: ', 'Tambahan pilihan: ')}${q['prompt']}',
          },
      ];
    }
    if (stage == 6) {
      result['body'] =
          (cycle['reflection'] as List? ??
                  [
                    t(
                      'Explain a method you used and how you checked it.',
                      'Terangkan kaedah yang digunakan dan cara anda menyemaknya.',
                    ),
                    t(
                      'What would you like to practise next?',
                      'Apakah yang anda ingin latih selepas ini?',
                    ),
                  ])
              .join('\n');
      result['questions'] = [
        if (cycle['exitCheck'] != null) cycle['exitCheck'],
      ];
    }
    if (stage != 5) {
      result['questions'] = [
        for (final q in result['questions'] as List)
          {
            for (final entry in (q as Map).entries)
              if (entry.key != 'marks') entry.key: entry.value,
          },
      ];
    }
    final minutes = lessonMinutes(widget.pack)[stage];
    result['title'] =
        '${stage + 1}. $title (${t('approx.', 'kira-kira')} $minutes ${t('min', 'minit')})';
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final reader = pack.module['reader'] as Map?;
    final cycle = lessonCycle(pack);
    final timing = lessonMinutes(pack),
        total = lessonMinutes(pack).reduce((a, b) => a + b);
    final labels = [
      t('Warm up', 'Pemanasan'),
      t('Learn', 'Belajar'),
      t('Guided practice', 'Latihan berpandu'),
      t('Partner activity', 'Aktiviti berpasangan'),
      t('Independent practice', 'Latihan kendiri'),
      t('Check understanding', 'Semak kefahaman'),
      t('Exit check', 'Semakan akhir'),
    ];
    final icons = [
      Icons.lightbulb_outline,
      Icons.auto_stories_outlined,
      Icons.account_tree_outlined,
      Icons.groups_outlined,
      Icons.edit_note_outlined,
      Icons.fact_check_outlined,
      Icons.task_alt,
    ];
    final keys = [
      'diagnostic',
      'notes',
      'examples',
      'lessonPlan',
      'practice',
      'assessment',
      'reassessment',
    ];
    final component = packComponent(pack, keys[stage]);
    final partner = cycle['partner'] as Map?;
    final activities = packComponent(pack, 'lessonPlan')['activities'] as List;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TeachingCard(
          backgroundColor: AppColors.mint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    t('Learning goal', 'Matlamat pembelajaran'),
                    style: AppType.action,
                  ),
                  Text(
                    '${t('Approx.', 'Kira-kira')} $total ${t('minutes', 'minit')}',
                    style: AppType.action,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              paragraphs(
                reader?['goal'] as String? ??
                    t(
                      'Explain the idea, practise the method and show your working.',
                      'Terangkan idea, latih kaedah dan tunjukkan jalan kerja.',
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  'Suggested pace for a full lesson. Your teacher can allow more time or choose fewer tasks.',
                  'Cadangan masa untuk satu pelajaran. Guru boleh memberi masa tambahan atau memilih tugasan yang sesuai.',
                ),
                style: AppType.supporting,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PackLessonTimeline(
          labels: labels,
          compactLabels: [
            t('Warm up', 'Pemanasan'),
            t('Learn', 'Belajar'),
            t('Guided', 'Berpandu'),
            t('Partner', 'Pasangan'),
            t('Practice', 'Latihan'),
            t('Assess', 'Taksir'),
            t('Exit', 'Akhir'),
          ],
          minutes: timing,
          stage: stage,
          onSelected: changeStage,
          language: widget.language,
        ),
        const SizedBox(height: 12),
        TeachingCard(
          key: _chapter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.brand,
                    child: Icon(icons[stage], color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(labels[stage], style: AppType.page),
                        const SizedBox(height: 4),
                        Text(
                          '${stage + 1}/${labels.length} · ${timing[stage]} ${t('min suggested', 'minit dicadangkan')}',
                          style: AppType.supporting,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 28),
              if (stage == 0) ...[
                paragraphs(
                  t(
                    'Try these on paper or a mini-whiteboard. Tell your teacher how you decided; it is fine to be unsure.',
                    'Cuba pada kertas atau papan putih mini. Beritahu guru cara anda membuat keputusan; tidak mengapa jika belum pasti.',
                  ),
                ),
                heading(
                  t('What do you already know?', 'Apa yang anda sudah tahu?'),
                ),
                questions(component['questions'] as List),
                paragraphs(
                  t(
                    'Compare one answer with a partner. Explain one step you used.',
                    'Bandingkan satu jawapan dengan pasangan. Terangkan satu langkah yang anda gunakan.',
                  ),
                ),
              ],
              if (stage == 1) ...[
                paragraphs(
                  reader?['idea'] as String? ?? component['body'] as String,
                ),
                if (reader != null)
                  PackVisual(
                    language: widget.language,
                    visual: Map<String, dynamic>.from(reader['visual'] as Map),
                  )
                else
                  for (final v in component['visuals'] as List? ?? [])
                    PackVisual(
                      language: widget.language,
                      visual: Map<String, dynamic>.from(v as Map),
                    ),
                if (cycle['learnSteps'] != null) ...[
                  heading(t('Explore the model', 'Terokai model')),
                  steps(cycle['learnSteps'] as List),
                ],
                if (cycle['quickChecks'] != null) ...[
                  heading(t('Talk and check', 'Bincang dan semak')),
                  questions(cycle['quickChecks'] as List),
                ],
                if (reader?['remember'] != null)
                  TeachingCard(
                    backgroundColor: AppColors.mint,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('Remember', 'Ingat'), style: AppType.action),
                        const SizedBox(height: 6),
                        paragraphs(reader!['remember'] as String),
                      ],
                    ),
                  ),
              ],
              if (stage == 2) ...[
                paragraphs(
                  t(
                    'Follow the worked method with your teacher. Explain why each step works, then try the new questions.',
                    'Ikuti kaedah contoh bersama guru. Terangkan sebab setiap langkah digunakan, kemudian cuba soalan baharu.',
                  ),
                ),
                if (reader != null)
                  for (
                    var i = 0;
                    i < (reader['examples'] as List).length;
                    i++
                  ) ...[
                    heading(
                      '${t('Worked example', 'Contoh penyelesaian')} ${i + 1}',
                    ),
                    paragraphs(reader['examples'][i]['question'] as String),
                    PackVisual(
                      language: widget.language,
                      visual: {
                        'kind': 'steps',
                        'title': t('Method', 'Kaedah'),
                        'labels': reader['examples'][i]['steps'],
                        'values': <num>[],
                        'denominator': 1,
                        'caption':
                            '${t('Answer', 'Jawapan')}: ${reader['examples'][i]['answer']}',
                      },
                    ),
                  ]
                else ...[
                  paragraphs(component['body'] as String),
                  for (final v in component['visuals'] as List? ?? [])
                    PackVisual(
                      language: widget.language,
                      visual: Map<String, dynamic>.from(v as Map),
                    ),
                ],
                if (cycle['guidedChecks'] != null) ...[
                  heading(
                    t(
                      'Your turn - use a hint if needed',
                      'Giliran anda - gunakan petunjuk jika perlu',
                    ),
                  ),
                  questions(cycle['guidedChecks'] as List),
                  paragraphs(cycle['supportHint'] as String),
                ],
              ],
              if (stage == 3) ...[
                heading(
                  partner?['title'] as String? ??
                      t('Explain it to a partner', 'Terangkan kepada pasangan'),
                ),
                if (partner != null) ...[
                  steps(partner['steps'] as List),
                  TeachingCard(
                    backgroundColor: AppColors.mint,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('What to produce', 'Hasil tugasan'),
                          style: AppType.action,
                        ),
                        const SizedBox(height: 6),
                        paragraphs(partner['deliverable'] as String),
                      ],
                    ),
                  ),
                  heading(
                    t(
                      'Solve and justify together',
                      'Selesaikan dan berikan alasan bersama',
                    ),
                  ),
                  questions(partner['checks'] as List),
                ] else ...[
                  paragraphs(
                    activities.length == 7
                        ? activities[3]['description'] as String
                        : t(
                            'One partner solves a practice question and explains the method; the other checks each step. Swap roles for the next question.',
                            'Seorang pasangan menyelesaikan soalan latihan dan menerangkan kaedah; seorang lagi menyemak setiap langkah. Tukar peranan bagi soalan berikutnya.',
                          ),
                  ),
                  heading(t('Discuss these tasks', 'Bincangkan tugasan ini')),
                  questions(
                    (packComponent(pack, 'practice')['questions'] as List)
                        .take(2)
                        .toList(),
                  ),
                ],
              ],
              if (stage == 4 || stage == 5) ...[
                paragraphs(
                  stage == 4
                      ? t(
                          'Work on your own first. Show your working, use units where needed, then check your method.',
                          'Cuba sendiri dahulu. Tunjukkan jalan kerja, gunakan unit yang sesuai, kemudian semak kaedah anda.',
                        )
                      : t(
                          'Answer independently without looking at the worked examples. Give your working to your teacher and say if you needed help.',
                          'Jawab sendiri tanpa melihat contoh penyelesaian. Serahkan jalan kerja kepada guru dan maklumkan jika anda memerlukan bantuan.',
                        ),
                ),
                const SizedBox(height: 16),
                questions(
                  component['questions'] as List,
                  showMarks: stage == 5,
                ),
                if (stage == 4 && cycle['extraPractice'] != null)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      t(
                        'Finished early? Extra practice',
                        'Sudah selesai? Latihan tambahan',
                      ),
                      style: AppType.section,
                    ),
                    subtitle: Text(
                      t(
                        'Optional - accuracy and explanation come first',
                        'Pilihan - utamakan ketepatan dan penjelasan',
                      ),
                    ),
                    children: [
                      questions(cycle['extraPractice'] as List),
                      heading(t('Reasoning challenge', 'Cabaran penaakulan')),
                      questions([cycle['challenge']]),
                    ],
                  ),
              ],
              if (stage == 6) ...[
                paragraphs(
                  t(
                    'Show one thing you have learned, then reflect on your method. Your teacher will use this to plan the next lesson.',
                    'Tunjukkan satu perkara yang telah dipelajari, kemudian fikirkan kaedah anda. Guru akan menggunakan maklumat ini untuk merancang pelajaran seterusnya.',
                  ),
                ),
                heading(t('One final check', 'Satu semakan akhir')),
                if (cycle['exitCheck'] != null)
                  questions([cycle['exitCheck']])
                else
                  paragraphs(
                    t(
                      'Choose one question you completed. Explain your method and how you checked it.',
                      'Pilih satu soalan yang telah diselesaikan. Terangkan kaedah dan cara anda menyemaknya.',
                    ),
                  ),
                heading(t('Reflect', 'Refleksi')),
                steps(
                  cycle['reflection'] as List? ??
                      [
                        t(
                          'Which method helped you today?',
                          'Kaedah manakah yang membantu anda hari ini?',
                        ),
                        t(
                          'What would you like to practise next?',
                          'Apakah yang anda ingin latih selepas ini?',
                        ),
                      ],
                ),
                const SizedBox(height: 12),
                if (widget.pupilOnly) ...[
                  paragraphs(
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
                ] else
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
              if (!widget.pupilOnly) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => widget.onPrint(
                    printable(labels[stage], component, cycle, reader),
                  ),
                  icon: const Icon(Icons.print_outlined),
                  label: Text(
                    t('Print this stage / PDF', 'Cetak peringkat ini / PDF'),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, c) {
                  final back = OutlinedButton.icon(
                    onPressed: stage == 0 ? null : () => changeStage(stage - 1),
                    icon: const Icon(Icons.arrow_back),
                    label: Text(t('Back', 'Kembali')),
                  );
                  final next = FilledButton.icon(
                    key: const Key('lesson-next'),
                    onPressed: stage == 6 ? null : () => changeStage(stage + 1),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(
                      stage == 6
                          ? t('Last stage', 'Peringkat akhir')
                          : '${t('Next', 'Seterusnya')}: ${labels[stage + 1]}',
                    ),
                  );
                  if (c.maxWidth < 430) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [next, const SizedBox(height: 10), back],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: back),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: next),
                    ],
                  );
                },
              ),
            ],
          ),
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
          constraints: const BoxConstraints(maxWidth: 1000),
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
