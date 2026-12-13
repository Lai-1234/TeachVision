import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import '../teaching/pack_detail_page.dart';
import 'curriculum_catalog.dart';
import 'year6_materials.dart';
import 'worksheet_page.dart';

class YearSixDiscoverPage extends StatefulWidget {
  const YearSixDiscoverPage({super.key, required this.store});
  final TeachingStore store;
  @override
  State<YearSixDiscoverPage> createState() => _YearSixDiscoverPageState();
}

class _YearSixDiscoverPageState extends State<YearSixDiscoverPage> {
  String? _language;
  String _query = '';
  String get lang => _language ?? widget.store.settings.language;
  String t(String en, String ms) => lang == 'ms' ? ms : en;
  @override
  Widget build(BuildContext context) {
    final topics = curriculumSkills.map((s) => s.topicEn).toSet().toList();
    final matches = curriculumSkills
        .where(
          (s) => '${s.code} ${s.en} ${s.ms} ${s.topicEn} ${s.topicMs}'
              .toLowerCase()
              .contains(_query.toLowerCase()),
        )
        .toList();
    return TeachingPageBody(
      title: widget.store.text('Discover', 'Teroka'),
      subtitle: '',
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('generate-worksheet'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorksheetBuilderPage(
                      store: widget.store,
                      language: lang,
                    ),
                  ),
                ),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: Text(
                  t('Generate new worksheet', 'Jana lembaran kerja baharu'),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filledTonal(
              key: const Key('discover-bookmarks'),
              tooltip: t('Bookmarks', 'Penanda buku'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MaterialBookmarksPage(store: widget.store),
                ),
              ),
              icon: const Icon(Icons.bookmark_outline),
            ),
          ],
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          key: const Key('discover-language'),
          isExpanded: true,
          initialValue: lang,
          decoration: InputDecoration(
            labelText: t('Materials language', 'Bahasa bahan'),
          ),
          items: const [
            DropdownMenuItem(value: 'en', child: Text('English')),
            DropdownMenuItem(value: 'ms', child: Text('Bahasa Melayu')),
          ],
          onChanged: (v) => setState(() => _language = v),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('pack-search'),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: t(
              'Find a topic or learning standard',
              'Cari topik atau standard pembelajaran',
            ),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < topics.length; i++)
          if (matches.any((s) => s.topicEn == topics[i]))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TeachingCard(
                accent: [
                  AppColors.brand,
                  AppColors.teal,
                  AppColors.amber,
                ][i % 3],
                padding: EdgeInsets.zero,
                child: ExpansionTile(
                  key: ValueKey('discover-topic-${i + 1}'),
                  maintainState: true,
                  initiallyExpanded: _query.isNotEmpty,
                  title: Text(
                    '${i + 1}. ${t(topics[i], curriculumSkills.firstWhere((s) => s.topicEn == topics[i]).topicMs)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${matches.where((s) => s.topicEn == topics[i]).length} ${t('learning standards', 'standard pembelajaran')}',
                  ),
                  children: [
                    for (final skill in matches.where(
                      (s) => s.topicEn == topics[i],
                    ))
                      ListTile(
                        key: ValueKey('material-${skill.code}'),
                        title: Text(skill.label(lang)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PackDetailPage(
                              store: widget.store,
                              initialPack:
                                  widget.store.packs
                                      .where(
                                        (p) =>
                                            p.templateId ==
                                                'year6-skill-${skill.code}' &&
                                            p.language ==
                                                (lang == 'ms'
                                                    ? 'Bahasa Melayu'
                                                    : 'English'),
                                      )
                                      .firstOrNull ??
                                  createYearSixSkillPack(skill.code, lang),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        if (matches.isEmpty)
          Text(t('No matching topics', 'Tiada topik yang sepadan')),
      ],
    );
  }
}

class MaterialBookmarksPage extends StatelessWidget {
  const MaterialBookmarksPage({super.key, required this.store});
  final TeachingStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      String t(String en, String ms) => store.text(en, ms);
      return Scaffold(
        appBar: AppBar(title: Text(t('Bookmarks', 'Penanda buku'))),
        body: TeachingPageBody(
          title: t('Bookmarks', 'Penanda buku'),
          subtitle: '',
          children: [
            for (final question in [false, true]) ...[
              teachingSection(
                question
                    ? t('Questions', 'Soalan')
                    : t('Teaching materials', 'Bahan pengajaran'),
              ),
              if (!store.bookmarks.any(
                (b) => (b.questionIndex != null) == question,
              ))
                const Padding(padding: EdgeInsets.all(16), child: Text('—')),
              for (final b in store.bookmarks.where(
                (b) => (b.questionIndex != null) == question,
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TeachingCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      title: Text(
                        b.questionIndex == null
                            ? b.pack.title
                            : b.pack.questions[b.questionIndex!].prompt,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text('${b.pack.topic} · ${b.pack.language}'),
                      trailing: IconButton(
                        tooltip: t('Remove bookmark', 'Buang penanda buku'),
                        icon: const Icon(Icons.bookmark),
                        onPressed: () =>
                            store.toggleBookmark(b.pack, b.questionIndex),
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PackDetailPage(
                            store: store,
                            initialPack: b.pack,
                            initialQuestionIndex: b.questionIndex,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ],
        ),
      );
    },
  );
}
