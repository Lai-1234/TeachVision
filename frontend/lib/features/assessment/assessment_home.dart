import '../teaching/pack_activity.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
import 'assessment_setup.dart';
import 'assessment_pages.dart';
import 'assessment_progress.dart';

enum _AssessmentList { current, drafts, completed }

class AssessmentTodayPage extends StatefulWidget {
  const AssessmentTodayPage({super.key, required this.store})
    : _list = _AssessmentList.current;
  const AssessmentTodayPage._collection(this.store, this._list);
  final _AssessmentList _list;
  final TeachingStore store;
  @override
  State<AssessmentTodayPage> createState() => _AssessmentTodayPageState();
}

class _AssessmentTodayPageState extends State<AssessmentTodayPage> {
  int _shown = 3;
  bool _searchOpen = false;
  String _query = '', _class = '', _group = '', _sort = 'latest';
  bool _filters = false;
  bool? _lastDemoView;
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  TeachingStore get store => widget.store;
  String t(String en, String ms) => store.text(en, ms);
  bool get home => widget._list == _AssessmentList.current;

  void openCollection(_AssessmentList list) {
    assessmentPush(
      context,
      ListenableBuilder(
        listenable: store,
        builder: (_, _) => Scaffold(
          appBar: AppBar(
            title: Text(
              list == _AssessmentList.drafts
                  ? t('Drafts', 'Draf')
                  : t('Completed assessments', 'Pentaksiran selesai'),
            ),
          ),
          body: AssessmentTodayPage._collection(store, list),
        ),
      ),
    );
  }

  Widget examRow(ClassAssessment exam, DateTime now) {
    final progress = AssessmentProgress(exam);
    final name = exam.name.trim().isEmpty
        ? t('Untitled assessment', 'Pentaksiran tanpa tajuk')
        : exam.name;
    final audience = store.classById(exam.classId)?.name ?? '';
    final due = exam.dueAt;
    final dueSoon =
        home &&
        due != null &&
        !due.isBefore(now) &&
        due.isBefore(now.add(const Duration(days: 7)));
    final color = switch (progress.state) {
      AssessmentProgressState.completed => AppColors.tealInk,
      AssessmentProgressState.inProgress => AppColors.amberInk,
      _ => AppColors.muted,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: TeachingActionSurface(
        actionKey: ValueKey(
          'home-${exam.setupComplete ? 'assessment' : 'draft'}-${exam.id}',
        ),
        onTap: () => assessmentPush(
          context,
          exam.setupComplete
              ? AssessmentDetailPage(store: store, id: exam.id)
              : AssessmentSetupPage(store: store, id: exam.id),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (audience.isNotEmpty)
                          Text(audience, style: AppType.supporting),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Icon(Icons.circle, size: 8, color: color),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                progress.label(store.settings),
                                style: AppType.supporting,
                              ),
                            ),
                          ],
                        ),
                        if (dueSoon)
                          Text(
                            t('Due soon', 'Hampir tamat'),
                            style: AppType.supporting.copyWith(
                              color: AppColors.amberInk,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_lastDemoView != store.showDemoRecords) {
      _class = '';
      _group = '';
      _lastDemoView = store.showDemoRecords;
    }
    final list = store.assessments.where((a) {
      if (!store.visibleClass(a.classId)) return false;
      final state = AssessmentProgress(a).state;
      final belongs = switch (widget._list) {
        _AssessmentList.drafts => state == AssessmentProgressState.draft,
        _AssessmentList.completed => state == AssessmentProgressState.completed,
        _AssessmentList.current =>
          state == AssessmentProgressState.ready ||
              state == AssessmentProgressState.inProgress,
      };
      return belongs &&
          (_class.isEmpty || a.classId == _class) &&
          (_group.isEmpty || a.studyGroupId == _group) &&
          '${a.name} ${store.classById(a.classId)?.name ?? ''} ${a.studyGroupName ?? ''}'
              .toLowerCase()
              .contains(_query.trim().toLowerCase());
    }).toList();
    list.sort((a, b) {
      int order;
      if (_sort == 'name') {
        order = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      } else if (_sort == 'due') {
        order = a.dueAt == null
            ? (b.dueAt == null ? 0 : 1)
            : b.dueAt == null
            ? -1
            : a.dueAt!.compareTo(b.dueAt!);
      } else {
        order = b.createdAt.compareTo(a.createdAt);
      }
      return order == 0 ? a.id.compareTo(b.id) : order;
    });
    final now = DateTime.now();
    final activeFilters =
        (_class.isNotEmpty ? 1 : 0) +
        (_group.isNotEmpty ? 1 : 0) +
        (_sort != 'latest' ? 1 : 0);
    return TeachingPageBody(
      title: home ? t('Assessments', 'Pentaksiran') : '',
      subtitle: '',
      action: home
          ? IconButton.filled(
              key: const Key('home-create-assessment'),
              tooltip: t('New assessment', 'Pentaksiran baharu'),
              onPressed: () => startAssessment(context, store),
              icon: const Icon(Icons.add),
            )
          : null,
      footer: home
          ? Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                if (list.length > _shown)
                  TextButton(
                    key: const Key('assessment-more'),
                    onPressed: () => setState(() => _shown += 3),
                    child: Text(t('Show more', 'Tunjukkan lagi')),
                  ),
                TextButton(
                  key: const Key('assessment-completed'),
                  onPressed: () => openCollection(_AssessmentList.completed),
                  child: Text(
                    t('Completed assessments', 'Pentaksiran selesai'),
                  ),
                ),
              ],
            )
          : null,
      children: [
        if (home) ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const Key('home-applied-packs'),
              onPressed: () => assessmentPush(
                context,
                TeachingPackActivityPage(store: store),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                backgroundColor: AppColors.section,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_stories_outlined, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t('Teaching pack', 'Pek pengajaran'),
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            if (home)
              Semantics(
                header: true,
                child: Text(
                  t('My assessments', 'Pentaksiran saya'),
                  style: AppType.section,
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  key: const Key('assessment-search-toggle'),
                  tooltip: _searchOpen
                      ? t('Close search', 'Tutup carian')
                      : t('Search assessments', 'Cari pentaksiran'),
                  isSelected: _searchOpen,
                  onPressed: () => setState(() {
                    _searchOpen = !_searchOpen;
                    if (!_searchOpen) {
                      _search.clear();
                      _query = '';
                      _shown = 3;
                    }
                  }),
                  icon: Icon(_searchOpen ? Icons.search_off : Icons.search),
                ),
                Badge(
                  isLabelVisible: activeFilters > 0,
                  label: Text('$activeFilters'),
                  child: IconButton(
                    key: const Key('assessment-filters'),
                    tooltip: t('Filters', 'Penapis'),
                    isSelected: _filters,
                    onPressed: () => setState(() => _filters = !_filters),
                    icon: const Icon(Icons.tune),
                  ),
                ),
                if (home)
                  TextButton(
                    key: const Key('assessment-drafts'),
                    onPressed: () => openCollection(_AssessmentList.drafts),
                    child: Text(t('Drafts', 'Draf')),
                  ),
              ],
            ),
          ],
        ),
        AnimatedSize(
          alignment: Alignment.topCenter,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: !_searchOpen
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: TextField(
                    autofocus: true,
                    key: const Key('assessment-search'),
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: t('Search assessments', 'Cari pentaksiran'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: t('Clear search', 'Padam carian'),
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() {
                                _search.clear();
                                _query = '';
                                _shown = 3;
                              }),
                            ),
                    ),
                    onChanged: (value) => setState(() {
                      _query = value;
                      _shown = 3;
                    }),
                  ),
                ),
        ),
        if (_filters) ...[
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey('class-filter-$_class-${store.showDemoRecords}'),
            initialValue:
                store.classes.any(
                  (c) => c.id == _class && store.visibleClass(c.id),
                )
                ? _class
                : '',
            isExpanded: true,
            decoration: InputDecoration(labelText: t('Class', 'Kelas')),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(t('All classes', 'Semua kelas')),
              ),
              for (final c in store.classes.where(
                (c) => store.visibleClass(c.id),
              ))
                DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: (v) => setState(() {
              _class = v ?? '';
              _group = '';
            }),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey(
              'group-filter-$_group-$_class-${store.showDemoRecords}',
            ),
            initialValue:
                store.groups.any(
                  (g) =>
                      g.id == _group &&
                      store.visibleClass(g.classId) &&
                      (_class.isEmpty || g.classId == _class),
                )
                ? _group
                : '',
            isExpanded: true,
            decoration: InputDecoration(
              labelText: t('Study group', 'Kumpulan belajar'),
            ),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(t('All groups', 'Semua kumpulan')),
              ),
              for (final g in store.groups.where(
                (g) =>
                    store.visibleClass(g.classId) &&
                    (_class.isEmpty || g.classId == _class),
              ))
                DropdownMenuItem(
                  value: g.id,
                  child: Text(
                    '${store.classById(g.classId)?.name ?? ''} · ${g.name}',
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _group = v ?? ''),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey('assessment-sort-$_sort'),
            initialValue: _sort,
            isExpanded: true,
            decoration: InputDecoration(labelText: t('Sort', 'Susun')),
            items: [
              DropdownMenuItem(
                value: 'latest',
                child: Text(t('Latest created', 'Terbaharu dicipta')),
              ),
              DropdownMenuItem(
                value: 'due',
                child: Text(t('Due soon', 'Tarikh akhir terdekat')),
              ),
              DropdownMenuItem(value: 'name', child: Text(t('Name', 'Nama'))),
            ],
            onChanged: (v) => setState(() => _sort = v ?? 'latest'),
          ),
        ],
        if (_query.isNotEmpty || activeFilters > 0)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() {
                _search.clear();
                _query = '';
                _class = '';
                _group = '';
                _sort = 'latest';
              }),
              child: Text(t('Clear filters', 'Padam penapis')),
            ),
          ),
        const SizedBox(height: 6),
        for (final exam in list.take(home ? _shown : list.length))
          examRow(exam, now),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _query.isNotEmpty || _class.isNotEmpty || _group.isNotEmpty
                  ? t(
                      'No assessments match these filters.',
                      'Tiada pentaksiran sepadan dengan penapis.',
                    )
                  : switch (widget._list) {
                      _AssessmentList.current => t(
                        'No current assessments.',
                        'Tiada pentaksiran semasa.',
                      ),
                      _AssessmentList.drafts => t('No drafts.', 'Tiada draf.'),
                      _AssessmentList.completed => t(
                        'No completed assessments.',
                        'Tiada pentaksiran selesai.',
                      ),
                    },
              style: AppType.supporting,
            ),
          ),
      ],
    );
  }
}
