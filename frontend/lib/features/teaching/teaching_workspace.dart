import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../assessment/assessment_pages.dart';
import '../assessment/analysis_overview.dart';
import '../assessment/year6_discover.dart';
import 'class_pages.dart';
import 'pack_detail_page.dart';
import 'progress_pages.dart';
import 'teacher_profile_page.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'tutorial_page.dart';
import 'teaching_widgets.dart';

class TeachVisionLogo extends StatelessWidget {
  const TeachVisionLogo({super.key, this.size = 25});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'TeachVision',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          textScaler: TextScaler.noScaling,
          const TextSpan(
            children: [
              TextSpan(
                text: 'teach',
                style: TextStyle(color: AppColors.ink),
              ),
              TextSpan(
                text: 'vision',
                style: TextStyle(color: AppColors.brand),
              ),
            ],
          ),
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: size,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.4,
          ),
        ),
      ],
    ),
  );
}

class TeachingWorkspace extends StatefulWidget {
  const TeachingWorkspace({
    super.key,
    this.scope = 'guest',
    this.displayName = 'Teacher',
    this.email,
    this.onSignOut,
    this.onAccount,
    this.store,
  });
  final String scope, displayName;
  final String? email;
  final VoidCallback? onSignOut, onAccount;
  final TeachingStore? store;
  @override
  State<TeachingWorkspace> createState() => _TeachingWorkspaceState();
}

class _TeachingWorkspaceState extends State<TeachingWorkspace> {
  late final TeachingStore _store =
      widget.store ??
      TeachingStore(scope: widget.scope, includeDemoData: false);
  int _tab = 0;
  bool _offerDismissed = false;

  void _tutorial() => open(
    TeachingTutorialPage(
      store: _store,
      onOpenTab: (tab) {
        Navigator.pop(context);
        setState(() => _tab = tab);
      },
    ),
  );

  Future<void> _dismissOffer({bool openGuide = false}) async {
    setState(() => _offerDismissed = true);
    _store.tutorialOfferVersion = teachingTutorialVersion;
    await _store.save();
    if (mounted && openGuide) _tutorial();
  }

  @override
  void initState() {
    super.initState();
    _store.currentTeacherName = widget.displayName;
    if (!_store.loaded) {
      _store.load();
    }
  }

  @override
  void dispose() {
    if (widget.store == null) {
      _store.dispose();
    }
    super.dispose();
  }

  void open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  void _storageInfo(
    String Function(String, String) t,
  ) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _store.saveError != null
                  ? t('Unable to save', 'Tidak dapat menyimpan')
                  : _store.saving
                  ? t(
                      _store.cloudBacked ? 'Saving online…' : 'Saving locally…',
                      _store.cloudBacked
                          ? 'Menyimpan dalam talian…'
                          : 'Menyimpan setempat…',
                    )
                  : t(
                      _store.cloudBacked ? 'Saved online' : 'Saved locally',
                      _store.cloudBacked
                          ? 'Disimpan dalam talian'
                          : 'Disimpan setempat',
                    ),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              t(
                _store.cloudBacked
                    ? 'Records and attachments are stored privately online for your signed-in account. Reopen the workspace to load updates from another device. A local recovery copy is retained.'
                    : 'Records are stored in this browser on this device. They are not backed up online or synchronised to another device.',
                _store.cloudBacked
                    ? 'Rekod dan lampiran disimpan secara peribadi dalam talian untuk akaun anda. Buka semula ruang kerja untuk kemas kini peranti lain. Salinan pemulihan setempat dikekalkan.'
                    : 'Rekod disimpan dalam pelayar pada peranti ini. Tiada sandaran dalam talian atau penyegerakan ke peranti lain.',
              ),
            ),
            if (_store.saveError != null) ...[
              const SizedBox(height: 12),
              Text(_store.saveError!),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _store.save();
                },
                child: Text(t('Retry', 'Cuba semula')),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(t('Close', 'Tutup')),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _store,
    builder: (context, _) {
      String t(String en, String ms) => _store.text(en, ms);
      if (!_store.loaded) {
        return Scaffold(
          body: Center(
            child: _store.loadError == null
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_store.loadError!),
                      TextButton(
                        onPressed: _store.load,
                        child: Text(t('Retry', 'Cuba semula')),
                      ),
                    ],
                  ),
          ),
        );
      }
      final labels = [
        t('Assessments', 'Pentaksiran'),
        t('Analysis', 'Analisis'),
        t('Classes', 'Kelas'),
        t('Discover', 'Teroka'),
        t('Profile', 'Profil'),
      ];
      final icons = [
        Icons.assignment_outlined,
        Icons.bar_chart_outlined,
        Icons.groups_outlined,
        Icons.explore_outlined,
        Icons.person_outline,
      ];
      final selectedIcons = [
        Icons.assignment,
        Icons.bar_chart,
        Icons.groups,
        Icons.explore,
        Icons.person,
      ];
      final width = MediaQuery.sizeOf(context).width;
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final rail = width >= 1000;
      final pages = IndexedStack(
        index: _tab,
        children: [
          AssessmentTodayPage(store: _store),
          AnalysisOverviewPage(store: _store),
          TeachingClassesPage(store: _store),
          YearSixDiscoverPage(store: _store),
          TeacherProfilePage(
            store: _store,
            displayName: widget.displayName,
            email: widget.email,
            openSettings: () => open(SchoolSettingsPage(store: _store)),
            openLibrary: () => setState(() => _tab = 3),
            openRecords: () => open(
              Scaffold(
                appBar: AppBar(
                  title: Text(t('Teaching records', 'Rekod pengajaran')),
                ),
                body: TeachingProgressPage(store: _store),
              ),
            ),
            onSignOut: widget.onSignOut,
            onAccount: widget.onAccount,
            onTutorial: _tutorial,
          ),
        ],
      );
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: 48,
          title: const TeachVisionLogo(size: 20),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              if (_store.saveError != null)
                MaterialBanner(
                  content: Semantics(
                    liveRegion: true,
                    child: Text(
                      t(
                        _store.cloudBacked
                            ? 'Not saved online. Keep this page open and retry.'
                            : 'Unable to save locally. Your latest changes may be lost.',
                        _store.cloudBacked
                            ? 'Belum disimpan dalam talian. Kekalkan halaman ini dan cuba semula.'
                            : 'Tidak dapat menyimpan setempat. Perubahan terkini mungkin hilang.',
                      ),
                    ),
                  ),
                  leading: const Icon(
                    Icons.error_outline,
                    color: AppColors.dangerInk,
                  ),
                  actions: [
                    TextButton(
                      onPressed: _store.save,
                      child: Text(t('Retry', 'Cuba semula')),
                    ),
                  ],
                ),
              if (!_offerDismissed &&
                  _store.tutorialOfferVersion < teachingTutorialVersion)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          key: const Key('tutorial-offer-open'),
                          onPressed: () => _dismissOffer(openGuide: true),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(t('Quick guide', 'Panduan ringkas')),
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('tutorial-offer-skip'),
                        tooltip: t(
                          'Dismiss guide offer',
                          'Tutup tawaran panduan',
                        ),
                        onPressed: _dismissOffer,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
              if (_store.syncNotice != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_store.syncNotice!),
                ),
              Expanded(
                child: Row(
                  children: [
                    if (rail)
                      NavigationRail(
                        selectedIndex: _tab,
                        labelType: NavigationRailLabelType.all,
                        onDestinationSelected: (v) => setState(() => _tab = v),
                        destinations: [
                          for (var i = 0; i < labels.length; i++)
                            NavigationRailDestination(
                              icon: Icon(
                                icons[i],
                                key: i == 2
                                    ? const Key('nav-group-class')
                                    : null,
                              ),
                              selectedIcon: Icon(selectedIcons[i]),
                              label: Text(labels[i]),
                            ),
                        ],
                      ),
                    Expanded(child: pages),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: Material(
          color: AppColors.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SafeArea(
                top: false,
                bottom: rail,
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: TextButton(
                      key: const Key('workspace-storage'),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      onPressed: () => _storageInfo(t),
                      child: TeachingStatus(
                        _store.saveError != null
                            ? t('Unable to save', 'Tidak dapat menyimpan')
                            : _store.saving
                            ? t(
                                _store.cloudBacked
                                    ? 'Saving online…'
                                    : 'Saving locally…',
                                _store.cloudBacked
                                    ? 'Menyimpan dalam talian…'
                                    : 'Menyimpan setempat…',
                              )
                            : t(
                                _store.cloudBacked
                                    ? 'Saved online'
                                    : 'Saved locally',
                                _store.cloudBacked
                                    ? 'Disimpan dalam talian'
                                    : 'Disimpan setempat',
                              ),
                        color: _store.saveError != null
                            ? AppColors.dangerInk
                            : _store.saving
                            ? AppColors.amberInk
                            : AppColors.tealInk,
                      ),
                    ),
                  ),
                ),
              ),
              if (!rail)
                textScale > 1.3 || width < 360
                    ? SafeArea(
                        top: false,
                        child: Material(
                          color: AppColors.surface,
                          child: Wrap(
                            children: [
                              for (var i = 0; i < labels.length; i++)
                                SizedBox(
                                  width: width / (textScale > 1.3 ? 3 : 5),
                                  child: Semantics(
                                    selected: _tab == i,
                                    child: TextButton(
                                      key: i == 2
                                          ? const Key('nav-group-class')
                                          : null,
                                      style: TextButton.styleFrom(
                                        backgroundColor: _tab == i
                                            ? const Color(0xFFE9EEF1)
                                            : Colors.transparent,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                          vertical: 8,
                                        ),
                                      ),
                                      onPressed: () => setState(() => _tab = i),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _tab == i
                                                ? selectedIcons[i]
                                                : icons[i],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            labels[i],
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    : NavigationBar(
                        selectedIndex: _tab,
                        onDestinationSelected: (v) => setState(() => _tab = v),
                        destinations: [
                          for (var i = 0; i < labels.length; i++)
                            NavigationDestination(
                              key: i == 2 ? const Key('nav-group-class') : null,
                              icon: Icon(icons[i]),
                              selectedIcon: Icon(selectedIcons[i]),
                              label: labels[i],
                            ),
                        ],
                      ),
            ],
          ),
        ),
      );
    },
  );
}

void openTeachingPack(
  BuildContext context,
  TeachingStore store,
  TeachingPack pack,
) => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => PackDetailPage(store: store, initialPack: pack),
  ),
);
