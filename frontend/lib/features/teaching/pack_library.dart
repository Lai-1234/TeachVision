import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../assessment/curriculum_catalog.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';
import 'pack_module_page.dart';

Future<Map<String, dynamic>> loadYearSixPackLibrary() async =>
    Map<String, dynamic>.from(
      jsonDecode(
            await rootBundle.loadString(
              'assets/teaching_packs/year6/library.json',
            ),
          )
          as Map,
    );
TeachingPack authoredYearSixPack(Map<String, dynamic> source) {
  final components = (source['components'] as List)
      .map((c) => Map<String, dynamic>.from(c as Map))
      .toList();
  Map<String, dynamic> part(String key) =>
      components.firstWhere((c) => c['key'] == key);
  List<PracticeItem> qs(String key) => [
    for (final q in part(key)['questions'] as List)
      PracticeItem(
        q['prompt'] as String,
        q['answer'] as String,
        skillId: q['skillId'] as String,
      ),
  ];
  final skill = curriculumSkill(source['skillId'] as String)!;
  return TeachingPack(
    id: 'authored-year6-${source['code']}-en',
    templateId: 'authored-cycle-v1',
    title: source['title'] as String,
    topic: skill.topicEn,
    difficulty: 'Standard',
    language: 'English',
    observation: '',
    explanation: part('notes')['body'] as String,
    example: part('examples')['body'] as String,
    teachingNotes: part('lessonPlan')['body'] as String,
    questions: qs('practice'),
    followUp: qs('reassessment'),
    updatedAt: DateTime.now(),
    skillIds: [skill.id],
    sourceNote: source['source'] as String,
    module: {
      'version': 1,
      'origin': 'authored-year6-library',
      'libraryCode': source['code'],
      'components': components,
      'duration': 60,
      'purpose': 'lesson',
      'sourceFile': source['sourceFile'],
      'sourceScope': source['scope'],
      'languageNote': source['languageNote'],
      'preparation': source['preparation'],
      'supportGuide': source['supportGuide'],
    },
  );
}

class YearSixPackLibraryPage extends StatefulWidget {
  const YearSixPackLibraryPage({super.key, required this.store, this.library});
  final TeachingStore store;
  final Future<Map<String, dynamic>>? library;
  @override
  State<YearSixPackLibraryPage> createState() => _YearSixPackLibraryPageState();
}

class _YearSixPackLibraryPageState extends State<YearSixPackLibraryPage> {
  late Future<Map<String, dynamic>> _library =
      widget.library ?? loadYearSixPackLibrary();
  String _query = '';
  String t(String en, String ms) => widget.store.text(en, ms);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(t('Year 6 pack library', 'Koleksi pek Tahun 6')),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _library,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => _library = loadYearSixPackLibrary()),
              child: Text(
                t(
                  'Unable to open the library. Retry',
                  'Tidak dapat membuka koleksi. Cuba semula',
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final packs = (snapshot.data!['packs'] as List)
            .map((p) => Map<String, dynamic>.from(p as Map))
            .toList();
        final matches = packs
            .where(
              (p) =>
                  '${p['code']} ${p['title']} ${curriculumSkill(p['skillId'] as String)!.label(widget.store.settings.language)}'
                      .toLowerCase()
                      .contains(_query.trim().toLowerCase()),
            )
            .toList();
        final topics = curriculumSkills.map((s) => s.topicEn).toSet();
        return TeachingPageBody(
          title: t('38 ready-to-review lessons', '38 pelajaran untuk disemak'),
          subtitle: t(
            'English teaching packs with short BM explanations. Choose a learning standard, review the lesson, then assign it.',
            'Pek bahasa Inggeris dengan penerangan ringkas BM. Pilih standard, semak pelajaran, kemudian tugaskan.',
          ),
          children: [
            TeachingCard(
              backgroundColor: AppColors.mint,
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  TeachingStatus(
                    t('38 learning standards', '38 standard pembelajaran'),
                    color: AppColors.brand,
                  ),
                  TeachingStatus(
                    t('60-minute lesson plans', 'Rancangan 60 minit'),
                    color: AppColors.tealInk,
                  ),
                  TeachingStatus(
                    t('380 question prompts', '380 soalan'),
                    color: AppColors.brand,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('library-pack-search'),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: t(
                  'Find a topic, pack or SP code',
                  'Cari topik, pek atau kod SP',
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            for (final topic in topics)
              if (matches.any(
                (p) =>
                    curriculumSkill(p['skillId'] as String)!.topicEn == topic,
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TeachingCard(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      key: ValueKey(
                        'library-topic-$topic-${_query.isNotEmpty}',
                      ),
                      initiallyExpanded: _query.isNotEmpty,
                      title: Text(topic, style: AppType.section),
                      subtitle: Text(
                        '${matches.where((p) => curriculumSkill(p['skillId'] as String)!.topicEn == topic).length} ${t('packs', 'pek')}',
                      ),
                      children: [
                        for (final source in matches.where(
                          (p) =>
                              curriculumSkill(
                                p['skillId'] as String,
                              )!.topicEn ==
                              topic,
                        ))
                          ListTile(
                            key: ValueKey('library-pack-${source['code']}'),
                            title: Text(
                              '${source['code']} - ${source['title']}',
                            ),
                            subtitle: Text(
                              t(
                                'English | Review before use',
                                'Bahasa Inggeris | Semak sebelum guna',
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              final existing = widget.store.packs
                                  .where(
                                    (p) =>
                                        p.module['libraryCode'] ==
                                        source['code'],
                                  )
                                  .firstOrNull;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PackModulePage(
                                    store: widget.store,
                                    initialPack:
                                        existing ?? authoredYearSixPack(source),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
            if (matches.isEmpty)
              Text(t('No matching packs', 'Tiada pek sepadan')),
          ],
        );
      },
    ),
  );
}
