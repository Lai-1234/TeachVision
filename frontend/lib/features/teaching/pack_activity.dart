import 'pack_language.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'teaching_store.dart';
import 'teaching_models.dart';
import 'teaching_widgets.dart';
import 'pack_detail_page.dart';
import 'pack_module_page.dart';
import 'progress_pages.dart';
import 'pack_library.dart';

class TeachingPackActivityPage extends StatelessWidget {
  const TeachingPackActivityPage({
    super.key,
    required this.store,
    this.applied = true,
  });
  final TeachingStore store;
  final bool applied;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(store.text('Teaching packs', 'Pek pengajaran')),
      ),
      body: TeachingPageBody(
        title: '',
        subtitle: '',
        children: [
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => YearSixPackLibraryPage(store: store),
              ),
            ),
            icon: const Icon(Icons.auto_stories_outlined),
            label: Text(
              store.text('Find a teaching pack', 'Cari pek pengajaran'),
            ),
          ),
          const SizedBox(height: 12),
          PackActivity(store: store, initialAssigned: applied, showAll: true),
        ],
      ),
    ),
  );
}

class PackActivity extends StatefulWidget {
  const PackActivity({
    super.key,
    required this.store,
    this.initialAssigned = false,
    this.showAll = false,
  });
  final TeachingStore store;
  final bool initialAssigned, showAll;
  @override
  State<PackActivity> createState() => _PackActivityState();
}

class _PackActivityState extends State<PackActivity> {
  late bool _assigned = widget.initialAssigned;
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
          teachingSection(t('Teaching packs', 'Pek pengajaran')),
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
                  '${t('Applied', 'Digunakan')} (${assigned.length})',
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
            for (final p in opened.take(widget.showAll ? opened.length : 5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.auto_stories_outlined,
                  color: AppColors.brand,
                ),
                title: PackTitle(store: widget.store, pack: p),
                subtitle: Text(t('Open lesson', 'Buka pelajaran')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(p),
              ),
            if (!widget.showAll && opened.length > 5)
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
                              title: PackTitle(store: widget.store, pack: p),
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
            for (final i in assigned.take(widget.showAll ? assigned.length : 5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.assignment_turned_in_outlined,
                  color: AppColors.brand,
                ),
                title: PackTitle(store: widget.store, pack: i.pack),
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
            if (!widget.showAll && assigned.length > 5)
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
                              title: PackTitle(
                                store: widget.store,
                                pack: i.pack,
                              ),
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
