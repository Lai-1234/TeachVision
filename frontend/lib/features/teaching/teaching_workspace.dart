import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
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
  bool _hideWordmark = false;

  void _selectTab(int tab) => setState(() {
    _tab = tab;
    _hideWordmark = false;
  });

  bool _onScroll(UserScrollNotification event) {
    if (event.depth != 0 ||
        event.metrics.axis != Axis.vertical ||
        event.direction == ScrollDirection.idle) {
      return false;
    }
    final hide =
        event.direction == ScrollDirection.reverse &&
        event.metrics.maxScrollExtent > 0;
    if (hide != _hideWordmark) setState(() => _hideWordmark = hide);
    return false;
  }

  bool _offerDismissed = false;

  void _tutorial() => open(
    TeachingTutorialPage(
      store: _store,
      onOpenTab: (tab) {
        Navigator.pop(context);
        _selectTab(tab);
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
            openLibrary: () => _selectTab(3),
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
        body: SafeArea(
          child: Column(
            children: [
              ClipRect(
                child: AnimatedAlign(
                  key: const Key('workspace-wordmark'),
                  alignment: Alignment.topCenter,
                  heightFactor: _hideWordmark ? 0 : 1,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: SizedBox(
                    height: 48,
                    child: AppBar(
                      primary: false,
                      automaticallyImplyLeading: false,
                      toolbarHeight: 48,
                      title: const TeachVisionLogo(size: 20),
                    ),
                  ),
                ),
              ),
              if (_store.saveError != null)
                MaterialBanner(
                  content: Semantics(
                    liveRegion: true,
                    child: Text(
                      t(
                        _store.cloudBacked
                            ? 'Unable to save. Keep this page open and retry.'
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
                        onDestinationSelected: _selectTab,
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
                    Expanded(
                      child: NotificationListener<UserScrollNotification>(
                        onNotification: _onScroll,
                        child: pages,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: Material(
          key: const Key('workspace-navigation'),
          color: AppColors.navigation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!rail)
                textScale > 1.3 || width < 360
                    ? SafeArea(
                        top: false,
                        child: Material(
                          color: AppColors.navigation,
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
                                            ? AppColors.selected
                                            : Colors.transparent,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                          vertical: 8,
                                        ),
                                      ),
                                      onPressed: () => _selectTab(i),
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
                        onDestinationSelected: _selectTab,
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
