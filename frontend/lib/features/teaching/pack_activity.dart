import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'teaching_store.dart';
import 'teaching_models.dart';
import 'teaching_widgets.dart';
import 'pack_detail_page.dart';
import 'pack_module_page.dart';
import 'progress_pages.dart';

class PackActivity extends StatefulWidget {
  const PackActivity({super.key, required this.store});
  final TeachingStore store;
  @override
  State<PackActivity> createState() => _PackActivityState();
}

class _PackActivityState extends State<PackActivity> {
  bool _assigned = false;
  String t(String en, String ms) => widget.store.text(en, ms);
  void open(TeachingPack pack, {String? assignmentId}) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          ['ai-cycle-v1', 'authored-cycle-v1'].contains(pack.templateId)
          ? PackModulePage(
              store: widget.store,
              initialPack: pack,
              assignmentId: assignmentId,
            )
          : PackDetailPage(store: widget.store, initialPack: pack),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final opened =
        widget.store.packs
            .where(
              (p) =>
                  p.module['openedAt'] != null &&
                  (!p.id.startsWith('demo-v1-') ||
                      widget.store.showDemoRecords),
            )
            .toList()
          ..sort(
            (a, b) => (b.module['openedAt'] as String).compareTo(
              a.module['openedAt'] as String,
            ),
          );
    final assigned = widget.store.interventions
        .where(widget.store.visibleIntervention)
        .toList();
    return TeachingCard(
      backgroundColor: AppColors.mint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          teachingSection(
            t('Opened and assigned packs', 'Pek dibuka dan ditugaskan'),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text('${t('Opened', 'Dibuka')} (${opened.length})'),
                selected: !_assigned,
                onSelected: (_) => setState(() => _assigned = false),
              ),
              ChoiceChip(
                label: Text(
                  '${t('Assigned', 'Ditugaskan')} (${assigned.length})',
                ),
                selected: _assigned,
                onSelected: (_) => setState(() => _assigned = true),
              ),
            ],
          ),
          if (!_assigned && opened.isEmpty)
            Text(
              t(
                'Open a teaching pack in Discover to keep it here.',
                'Buka pek pengajaran dalam Teroka untuk menyimpannya di sini.',
              ),
            ),
          if (_assigned && assigned.isEmpty)
            Text(
              t(
                'Assigned teaching packs will appear here.',
                'Pek pengajaran ditugaskan akan muncul di sini.',
              ),
            ),
          if (!_assigned) ...[
            for (final p in opened.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.auto_stories_outlined,
                  color: AppColors.brand,
                ),
                title: Text(p.title),
                subtitle: Text(
                  '${p.ready ? t('Reviewed', 'Disemak') : t('Draft', 'Draf')} | ${p.language}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(p),
              ),
            if (opened.length > 5)
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        title: Text(t('Opened packs', 'Pek dibuka')),
                      ),
                      body: ListView(
                        children: [
                          for (final p in opened)
                            ListTile(
                              title: Text(p.title),
                              onTap: () => open(p),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                child: Text(
                  t('View all opened packs', 'Lihat semua pek dibuka'),
                ),
              ),
          ],
          if (_assigned) ...[
            for (final i in assigned.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.assignment_turned_in_outlined,
                  color: AppColors.brand,
                ),
                title: Text(i.pack.title),
                subtitle: Text(
                  '${i.className} | ${i.groupName} | ${i.pupils.length} ${t('pupils', 'murid')}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => i.cycle['version'] == 1
                    ? open(i.pack, assignmentId: i.id)
                    : Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => InterventionDetailPage(
                            store: widget.store,
                            id: i.id,
                          ),
                        ),
                      ),
              ),
            if (assigned.length > 5)
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        title: Text(t('Assigned packs', 'Pek ditugaskan')),
                      ),
                      body: ListView(
                        children: [
                          for (final i in assigned)
                            ListTile(
                              title: Text(i.pack.title),
                              subtitle: Text(i.className),
                              onTap: () => i.cycle['version'] == 1
                                  ? open(i.pack, assignmentId: i.id)
                                  : Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => InterventionDetailPage(
                                          store: widget.store,
                                          id: i.id,
                                        ),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                child: Text(
                  t('View all assigned packs', 'Lihat semua pek ditugaskan'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
