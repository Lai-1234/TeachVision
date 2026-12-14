import '../teaching/pack_activity.dart';
import 'assessment_marking_page.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'assessment_models.dart';
import 'assessment_setup.dart';
import 'assessment_pages.dart';
import 'assessment_progress.dart';

class AssessmentTodayPage extends StatefulWidget {
  const AssessmentTodayPage({super.key, required this.store});
  final TeachingStore store;
  @override
  State<AssessmentTodayPage> createState() => _AssessmentTodayPageState();
}

class _AssessmentTodayPageState extends State<AssessmentTodayPage> {
  final _expanded = <String>{'assessments', 'drafts'};
  String _query = '',
      _status = 'progress',
      _class = '',
      _group = '',
      _sort = 'latest';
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
  Widget section(
    String id,
    String title,
    List<Widget> rows,
    Color accent, {
    String? detail,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: AppColors.section,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            key: ValueKey('home-section-$id'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(
              () => _expanded.contains(id)
                  ? _expanded.remove(id)
                  : _expanded.add(id),
            ),
            child: Semantics(
              expanded: _expanded.contains(id),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            title,
                            style: AppType.section.copyWith(
                              color: AppColors.purple,
                            ),
                          ),
                          if (detail != null)
                            Text(detail, style: AppType.supporting),
                        ],
                      ),
                    ),
                    Text(
                      '${rows.length}',
                      style: AppType.action.copyWith(color: accent),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      _expanded.contains(id)
                          ? Icons.expand_less
                          : Icons.expand_more,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (rows.isEmpty && _expanded.contains(id))
          const Padding(
            padding: EdgeInsets.all(14),
            child: Text('—', style: TextStyle(color: AppColors.muted)),
          )
        else if (_expanded.contains(id)) ...[
          const SizedBox(height: 8),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ],
    ),
  );
  Widget examRow(ClassAssessment exam) {
    final p = AssessmentProgress(exam);
    final name = exam.name.isEmpty
        ? t('Untitled assessment', 'Pentaksiran tanpa tajuk')
        : exam.name;
    final audience = [
      store.classById(exam.classId)?.name ?? '',
      if (exam.studyGroupName != null) exam.studyGroupName!,
    ].where((v) => v.isNotEmpty).join(' · ');
    final status = TeachingStatus(
      p.label(store.settings),
      color: p.state == AssessmentProgressState.completed
          ? AppColors.tealInk
          : p.state == AssessmentProgressState.inProgress
          ? AppColors.amberInk
          : AppColors.body,
    );
    final marked = Text(
      exam.setupComplete
          ? '${t('Marked', 'Ditanda')} ${p.marked}/${exam.pupils.length}${p.absent == 0 ? '' : ' · ${p.absent} ${t('absent', 'tidak hadir')}'}'
          : '${t('Setup', 'Persediaan')} ${exam.setupDisplayStep + 1}/3',
      style: const TextStyle(fontSize: 13),
    );
    final date = Text(
      exam.dueAt == null
          ? t('No due date', 'Tiada tarikh akhir')
          : '${t('Due', 'Tarikh akhir')} ${teachingDateTime(exam.dueAt!).split(',').first}',
      style: const TextStyle(fontSize: 13, color: AppColors.body),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth >= 640 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 19) {
                return Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: Text(audience)),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [status, const SizedBox(height: 4), marked],
                      ),
                    ),
                    Expanded(flex: 2, child: date),
                    const Icon(Icons.chevron_right),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(audience, style: const TextStyle(fontSize: 13)),
                      status,
                      marked,
                      date,
                    ],
                  ),
                  if (exam.setupComplete)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(
                        value: p.fraction,
                        minHeight: 4,
                        backgroundColor: AppColors.border,
                        semanticsLabel: t(
                          'Pupils with marks',
                          'Murid dengan markah',
                        ),
                        semanticsValue: '${(p.fraction * 100).round()}%',
                      ),
                    ),
                ],
              );
            },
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
    final reviews = <Widget>[
      for (final a in store.assessments.where(
        (a) => a.setupComplete && store.visibleClass(a.classId),
      ))
        for (final p in a.pupils)
          if (needsTeacherReview(a, p.id))
            ListTile(
              key: ValueKey('home-review-${a.id}-${p.id}'),
              title: Text(p.name),
              subtitle: Text(
                '${a.name} · ${a.result(p.id).files.isEmpty ? t('Add work or notes', 'Tambah kerja atau catatan') : t('Check pupil work', 'Semak kerja murid')}',
              ),
              onTap: () => assessmentPush(
                context,
                AssessmentMarkingPage(
                  store: store,
                  examId: a.id,
                  pupilId: p.id,
                ),
              ),
            ),
    ];
    final visible = store.assessments
        .where((a) => store.visibleClass(a.classId))
        .toList();
    final list = visible.where((a) => a.setupComplete).where((a) {
      final state = AssessmentProgress(a).state;
      return ('${a.name} ${store.classById(a.classId)?.name ?? ''} ${a.studyGroupName ?? ''}'
              .toLowerCase()
              .contains(_query.trim().toLowerCase())) &&
          (_class.isEmpty || a.classId == _class) &&
          (_group.isEmpty || a.studyGroupId == _group) &&
          (_status == 'completed'
              ? state == AssessmentProgressState.completed
              : state != AssessmentProgressState.completed);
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
    final dueSoon = visible
        .where(
          (a) =>
              a.setupComplete &&
              a.dueAt != null &&
              !a.dueAt!.isBefore(now) &&
              a.dueAt!.isBefore(now.add(const Duration(days: 7))) &&
              AssessmentProgress(a).state != AssessmentProgressState.completed,
        )
        .length;
    final activeFilters =
        (_class.isNotEmpty ? 1 : 0) +
        (_group.isNotEmpty ? 1 : 0) +
        (_sort != 'latest' ? 1 : 0);
    return TeachingPageBody(
      title: t('Assessments', 'Pentaksiran'),
      subtitle: '',
      action: FilledButton.icon(
        key: const Key('home-create-assessment'),
        onPressed: () => startAssessment(context, store),
        icon: const Icon(Icons.add),
        label: Text(t('New', 'Baharu')),
      ),
      children: [
        TeachingCard(
          backgroundColor: AppColors.mint,
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(Icons.auto_stories_outlined, color: AppColors.brand),
              Text(
                t('Teaching packs', 'Pek pengajaran'),
                style: AppType.section,
              ),
              OutlinedButton.icon(
                key: const Key('home-applied-packs'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TeachingPackActivityPage(store: store),
                  ),
                ),
                icon: const Icon(Icons.assignment_turned_in_outlined),
                label: Text(
                  '${t('Applied packs', 'Pek digunakan')} (${store.interventions.where(store.visibleIntervention).length})',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                key: const Key('assessment-search'),
                controller: _search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: t('Search assessments', 'Cari pentaksiran'),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: t('Clear search', 'Padam carian'),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              expanded: _filters,
              child: Badge(
                isLabelVisible: activeFilters > 0,
                label: Text('$activeFilters'),
                child: IconButton.outlined(
                  key: const Key('assessment-filters'),
                  tooltip:
                      "${t('Filters', 'Tapis')}${activeFilters == 0 ? '' : ' ($activeFilters)'}",
                  isSelected: _filters,
                  onPressed: () => setState(() => _filters = !_filters),
                  icon: const Icon(Icons.tune),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final status in ['progress', 'completed'])
              ChoiceChip(
                key: ValueKey('assessment-status-$status'),
                selected: _status == status,
                label: Text(switch (status) {
                  'progress' => t('In progress', 'Dalam proses'),
                  _ => t('Completed', 'Selesai'),
                }),
                onSelected: (_) => setState(() => _status = status),
              ),
          ],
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
        const SizedBox(height: 12),
        section(
          'assessments',
          t('My assessments', 'Pentaksiran saya'),
          list.map(examRow).toList(),
          AppColors.brand,
          detail: dueSoon == 0
              ? null
              : "${t('Due soon', 'Hampir tamat')} $dueSoon",
        ),
        if (list.isEmpty && visible.any((a) => a.setupComplete))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              t(
                'No assessments match these filters.',
                'Tiada pentaksiran sepadan dengan penapis.',
              ),
            ),
          ),
        section(
          'attention',
          t('What to do next', 'Apa seterusnya'),
          reviews,
          AppColors.amber,
        ),
        section(
          'drafts',
          t('Assessment drafts', 'Draf pentaksiran'),
          visible.where((a) => !a.setupComplete).map(examRow).toList(),
          AppColors.brand,
        ),
        const SizedBox(height: 12),
        PackActivity(store: store),
      ],
    );
  }
}
