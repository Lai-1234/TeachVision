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

class TeachVisionLogo extends StatelessWidget {
  const TeachVisionLogo({super.key, this.size = 25});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'TeachVision',
    child: Text.rich(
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
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: -1.4,
      ),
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
      widget.store ?? TeachingStore(scope: widget.scope, includeDemoData: true);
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
                      FilledButton(
                        onPressed: _store.load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
          ),
        );
      }
      return Scaffold(
        appBar: AppBar(title: const TeachVisionLogo()),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              if (!_offerDismissed &&
                  _store.tutorialOfferVersion < teachingTutorialVersion)
                MaterialBanner(
                  content: Text(
                    t(
                      'New to TeachVision? Open the short guide. Reopen it anytime in Profile.',
                      'Baharu menggunakan TeachVision? Buka panduan ringkas. Buka semula dalam Profil.',
                    ),
                  ),
                  actions: [
                    TextButton(
                      key: const Key('tutorial-offer-skip'),
                      onPressed: _dismissOffer,
                      child: Text(t('Skip', 'Langkau')),
                    ),
                    TextButton(
                      key: const Key('tutorial-offer-open'),
                      onPressed: () => _dismissOffer(openGuide: true),
                      child: Text(t('Open guide', 'Buka panduan')),
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    Icon(
                      _store.saveError != null
                          ? Icons.error_outline
                          : _store.saving
                          ? Icons.sync
                          : Icons.check_circle_outline,
                      size: 14,
                      color: _store.saveError != null
                          ? AppColors.danger
                          : AppColors.muted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        _store.saveError ??
                            (_store.saving
                                ? t('Saving…', 'Sedang menyimpan…')
                                : t(
                                    'Saved on this device',
                                    'Disimpan pada peranti ini',
                                  )),
                        style: TextStyle(
                          fontSize: 11,
                          color: _store.saveError != null
                              ? AppColors.dangerInk
                              : AppColors.muted,
                        ),
                      ),
                    ),
                    if (_store.saveError != null)
                      TextButton(
                        onPressed: _store.save,
                        child: Text(t('Retry', 'Cuba semula')),
                      ),
                    if (_store.hasDemoData)
                      Tooltip(
                        message: t(
                          'Fictional pupils, results and review examples for trying the app.',
                          'Murid, keputusan dan contoh semakan rekaan untuk mencuba aplikasi.',
                        ),
                        child: Text(
                          t('Demo data included', 'Data demo disertakan'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.brand,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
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
                      openSettings: () =>
                          open(SchoolSettingsPage(store: _store)),
                      openLibrary: () => setState(() => _tab = 3),
                      openRecords: () => open(
                        Scaffold(
                          appBar: AppBar(
                            title: Text(
                              t('Teaching records', 'Rekod pengajaran'),
                            ),
                          ),
                          body: TeachingProgressPage(store: _store),
                        ),
                      ),
                      onSignOut: widget.onSignOut,
                      onAccount: widget.onAccount,
                      onTutorial: _tutorial,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (v) => setState(() => _tab = v),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.assignment_outlined),
              selectedIcon: const Icon(Icons.assignment),
              label: t('Assessments', 'Pentaksiran'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart),
              label: t('Analysis', 'Analisis'),
            ),
            NavigationDestination(
              key: const Key('nav-group-class'),
              icon: const Icon(Icons.groups_outlined),
              selectedIcon: const Icon(Icons.groups),
              label: MediaQuery.sizeOf(context).width < 600
                  ? t('Class &\nGroup', 'Kelas &\nKumpulan')
                  : t('Class & Group', 'Kelas & Kumpulan'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore),
              label: t('Discover', 'Teroka'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: t('Profile', 'Profil'),
            ),
          ],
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
