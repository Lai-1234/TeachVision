import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'app_environment.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';

const Color _background = Color(0xFF090D10);
const Color _panel = Color(0xFF151A1D);
const Color _panelLight = Color(0xFF20272B);
const Color _cyan = Color(0xFF6CE4E7);
const Color _orange = Color(0xFFFFA85A);
const Color _red = Color(0xFFFF6B61);
const Color _green = Color(0xFF5EE38A);
const Color _muted = Color(0xFF8D999D);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const TeachVisionApp());
}

class TeachVisionApp extends StatelessWidget {
  const TeachVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TeachVision',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _cyan,
          brightness: Brightness.dark,
          surface: _panel,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: _cyan)),
          );
        }

        return snapshot.hasData ? const MainShell() : const SignInScreen();
      },
    );
  }
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _authService.signInOrCreateAccount(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } on FirebaseAuthException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(error.message ?? 'Could not sign in.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _PhoneWidth(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            children: [
              const SizedBox(height: 60),
              const _LogoTitle(centered: true),
              const SizedBox(height: 60),
                Text(
                  'Sign In to Your Account',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 22),
                _AuthField(
                  controller: _emailController,
                  label: 'Email / Username',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 14),
                _AuthField(
                  controller: _passwordController,
                  label: 'Password',
                  icon: Icons.lock_outline,
                  obscureText: true,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {},
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(color: _cyan),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 56,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _cyan,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    Text(
                      'Need an account? ',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .8),
                      ),
                    ),
                    const Text(
                      'Sign up here.',
                      style: TextStyle(
                        color: _cyan,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Center(
                  child: Text(
                    AppEnvironment.current.label,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    SnapPage(),
    AnalysisPage(),
    ManageClassPage(),
    DiscoverPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: _pages),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF111518),
        indicatorColor: _cyan.withValues(alpha: .16),
        selectedIndex: _selectedIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt),
            label: 'Snap',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Analysis',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Class',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class SnapPage extends StatelessWidget {
  const SnapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'demo_uid';
    return _PageScaffold(
      title: 'EduAide AI - Educator Hub',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeroActionCard(
            icon: Icons.assignment_add,
            title: 'Create New Assessment',
            body:
                'Create multi-format assessments, upload answer schemes, scan student work, and diagnose with AI.',
            primaryLabel: 'New Assessment',
            primaryIcon: Icons.document_scanner_outlined,
            onPrimary: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const NewAssessmentFlow()),
            ),
          ),
          const SizedBox(height: 14),
          _ActionButton(
            icon: Icons.auto_awesome,
            label: 'Generate Worksheet',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const WorksheetFlow())),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('My Assessments'),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('diagnostic_results')
                .where('ownerUid', isEqualTo: uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(
                          color: _cyan, strokeWidth: 2),
                    ),
                  ),
                );
              }
              if (snapshot.hasError) {
                debugPrint('[SnapPage] firestore error: ${snapshot.error}');
              }
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return _GlassPanel(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: const [
                    Icon(Icons.inbox_outlined, color: _muted, size: 32),
                    SizedBox(height: 8),
                    Text('No assessments yet',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    SizedBox(height: 4),
                    Text('Tap "New Assessment" to scan your first paper.',
                        style: TextStyle(color: _muted, fontSize: 11)),
                  ]),
                );
              }

              // Group by assessmentId
              final groups = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
              for (final d in docs) {
                final id = (d.data()['assessmentId'] as String?) ?? '';
                groups.putIfAbsent(id, () => []).add(d);
              }
              final ordered = groups.entries.toList()
                ..sort((a, b) {
                  Timestamp tsOf(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      (d.data()['createdAt'] as Timestamp?) ??
                      Timestamp(0, 0);
                  final latestA = a.value
                      .map(tsOf)
                      .reduce((x, y) => x.compareTo(y) > 0 ? x : y);
                  final latestB = b.value
                      .map(tsOf)
                      .reduce((x, y) => x.compareTo(y) > 0 ? x : y);
                  return latestB.compareTo(latestA);
                });

              return Column(children: [
                for (final entry in ordered)
                  _AssessmentGroupTile(docs: entry.value),
              ]);
            },
          ),
        ],
      ),
    );
  }
}

class _AssessmentGroupTile extends StatelessWidget {
  const _AssessmentGroupTile({required this.docs});
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;

  @override
  Widget build(BuildContext context) {
    final first = docs.first.data();
    final name = (first['assessmentName'] as String?) ?? 'Untitled Assessment';
    final ts = (first['createdAt'] as Timestamp?)?.toDate();
    final dateLabel = ts == null
        ? ''
        : '${_monthShort(ts.month)} ${ts.day}, ${ts.year}';
    final studentCount = docs.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: GestureDetector(
        onTap: () => _showStudentList(context, name, docs),
        child: _GlassPanel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: _cyan.withValues(alpha: .18),
              child: const Icon(Icons.assignment_turned_in_outlined,
                  color: _cyan, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(dateLabel,
                      style: const TextStyle(color: _muted, fontSize: 11)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: _cyan.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$studentCount ${studentCount == 1 ? 'student' : 'students'}',
                style: const TextStyle(
                    color: _cyan, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  static String _monthShort(int m) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return months[(m - 1).clamp(0, 11)];
  }

  static void _showStudentList(
    BuildContext context,
    String name,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Text('${docs.length} marked',
                  style: const TextStyle(color: _muted, fontSize: 11)),
              const SizedBox(height: 12),
              for (final d in docs)
                _StudentScoreRow(data: d.data()),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _StudentScoreRow extends StatelessWidget {
  const _StudentScoreRow({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name = (data['studentName'] as String?) ?? '?';
    final total = (data['totalQuestions'] as num?)?.toInt() ?? 0;
    final correct = (data['correctCount'] as num?)?.toInt() ?? 0;
    final pct = total == 0 ? 0 : ((correct / total) * 100).round();
    final color = pct >= 80 ? _green : pct >= 60 ? _orange : _red;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          child: Text(name,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
        Text('$correct/$total',
            style: const TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text('$pct%',
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key});

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  bool _loading = true;
  String? _selectedAssessmentId;
  List<Map<String, dynamic>> _diagnosticResults = [];
  List<({String id, String name})> _assessments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final drSnap = await FirebaseFirestore.instance
          .collection('diagnostic_results')
          .where('ownerUid', isEqualTo: uid)
          .get();
      final drs = drSnap.docs
          .map((d) => <String, dynamic>{'_id': d.id, ...d.data()})
          .toList();
      final seen = <String>{};
      final assessments = <({String id, String name})>[];
      for (final dr in drs) {
        final aid = (dr['assessmentId'] as String?) ?? '';
        if (aid.isNotEmpty && seen.add(aid)) {
          assessments.add((id: aid, name: (dr['assessmentName'] as String?) ?? aid));
        }
      }
      if (mounted) {
        setState(() {
          _diagnosticResults = drs;
          _assessments = assessments;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('[Analysis] load: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _dr => _selectedAssessmentId == null
      ? _diagnosticResults
      : _diagnosticResults
          .where((d) => d['assessmentId'] == _selectedAssessmentId)
          .toList();

  // All individual question entries derived from diagnostic_results.questions array
  List<Map<String, dynamic>> get _qr {
    final result = <Map<String, dynamic>>[];
    for (final dr in _dr) {
      final questions = (dr['questions'] as List<dynamic>?) ?? [];
      final sid = (dr['studentId'] as String?) ?? '';
      for (final q in questions) {
        if (q is Map<String, dynamic>) {
          result.add({...q, 'studentId': sid, 'assessmentId': dr['assessmentId']});
        }
      }
    }
    return result;
  }

  List<_StudentStat> get _studentRanking {
    final map = <String, _StudentStat>{};
    for (final dr in _dr) {
      final id = (dr['studentId'] as String?) ?? '';
      if (id.isEmpty) continue;
      final name = (dr['studentName'] as String?) ?? id;
      final c = (dr['correctCount'] as num?)?.toInt() ?? 0;
      final t = (dr['totalQuestions'] as num?)?.toInt() ?? 0;
      map.update(
        id,
        (s) => _StudentStat(id: id, name: s.name, correct: s.correct + c, total: s.total + t),
        ifAbsent: () => _StudentStat(id: id, name: name, correct: c, total: t),
      );
    }
    return map.values.toList()..sort((a, b) => b.rate.compareTo(a.rate));
  }

  List<_TopicStat> get _topicRanking {
    final map = <String, (int, int)>{};
    for (final qr in _qr) {
      final topic = (qr['topic'] as String?) ?? 'Unknown';
      final ok = (qr['isCorrect'] as bool?) ?? false;
      final prev = map[topic] ?? (0, 0);
      map[topic] = (prev.$1 + (ok ? 1 : 0), prev.$2 + 1);
    }
    return map.entries
        .map((e) => _TopicStat(topic: e.key, correct: e.value.$1, total: e.value.$2))
        .toList()
      ..sort((a, b) => b.rate.compareTo(a.rate));
  }

  List<_QStat> get _questionRanking {
    final map = <int, (int, int)>{};
    for (final qr in _qr) {
      final qn = (qr['questionNumber'] as num?)?.toInt() ?? 0;
      final ok = (qr['isCorrect'] as bool?) ?? false;
      final prev = map[qn] ?? (0, 0);
      map[qn] = (prev.$1 + (ok ? 1 : 0), prev.$2 + 1);
    }
    return map.entries
        .map((e) => _QStat(qNum: e.key, correct: e.value.$1, total: e.value.$2))
        .toList()
      ..sort((a, b) => b.rate.compareTo(a.rate));
  }

  @override
  Widget build(BuildContext context) {
    String subtitle = 'All Assessments';
    if (_selectedAssessmentId != null) {
      for (final a in _assessments) {
        if (a.id == _selectedAssessmentId) { subtitle = a.name; break; }
      }
    }
    return _PageScaffold(
      title: 'Analysis',
      subtitle: subtitle,
      child: _loading
          ? const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator(color: _cyan)))
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _buildSelector(),
              const SizedBox(height: 16),
              if (_dr.isEmpty)
                _GlassPanel(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: const [
                    Icon(Icons.bar_chart, color: _muted, size: 40),
                    SizedBox(height: 8),
                    Text('No data yet', style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    Text('Complete an assessment to see analytics.',
                        style: TextStyle(color: _muted, fontSize: 12),
                        textAlign: TextAlign.center),
                  ]),
                )
              else if (_selectedAssessmentId != null)
                _buildPerAssessment()
              else
                _buildOverall(),
            ]),
    );
  }

  Widget _buildSelector() {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _AssessmentChip(
            label: 'All',
            selected: _selectedAssessmentId == null,
            onTap: () => setState(() => _selectedAssessmentId = null),
          ),
          for (final a in _assessments)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _AssessmentChip(
                label: a.name,
                selected: _selectedAssessmentId == a.id,
                onTap: () => setState(() => _selectedAssessmentId = a.id),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverall() {
    final students = _studentRanking;
    final topics = _topicRanking;
    final questions = _questionRanking;
    final atRisk = students.where((s) => s.rate < 0.4).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _SectionTitle('Student Performance'),
      const SizedBox(height: 8),
      _buildStudentPanel(students),
      const SizedBox(height: 16),
      const _SectionTitle('Topic Mastery'),
      const SizedBox(height: 8),
      _buildTopicPanel(topics),
      const SizedBox(height: 16),
      const _SectionTitle('Question Difficulty'),
      const SizedBox(height: 8),
      _buildQuestionTiles(questions),
      if (atRisk.isNotEmpty) ...[
        const SizedBox(height: 16),
        const _SectionTitle('Needs Attention  (avg < 40%)'),
        const SizedBox(height: 8),
        for (final s in atRisk)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _GlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                const Icon(Icons.warning_amber, color: _orange, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(s.name,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
                Text('${(s.rate * 100).round()}%',
                    style: const TextStyle(
                        color: _orange, fontWeight: FontWeight.w700, fontSize: 13)),
              ]),
            ),
          ),
      ],
    ]);
  }

  static String _starsFor(double rate) {
    final n = rate < 0.2 ? 1 : rate < 0.4 ? 2 : rate < 0.6 ? 3 : rate < 0.8 ? 4 : 5;
    return '${'★' * n}${'☆' * (5 - n)}';
  }

  Widget _buildPerAssessment() {
    final students = _studentRanking;
    final topics = _topicRanking;
    final questions = _questionRanking;
    final totalCorrect = _dr.fold<int>(
        0, (acc, d) => acc + ((d['correctCount'] as num?)?.toInt() ?? 0));
    final totalQ = _dr.fold<int>(
        0, (acc, d) => acc + ((d['totalQuestions'] as num?)?.toInt() ?? 0));
    final correctRate = totalQ > 0 ? totalCorrect / totalQ : 0.0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: _MetricCard(
            label: 'Mastery',
            value: _starsFor(correctRate))),
        const SizedBox(width: 10),
        Expanded(child: _MetricCard(
            label: 'Correct',
            value: '${(correctRate * 100).round()}%')),
        const SizedBox(width: 10),
        Expanded(child: _MetricCard(
            label: 'Incorrect',
            value: '${((1 - correctRate) * 100).round()}%')),
      ]),
      const SizedBox(height: 16),
      const _SectionTitle('Student Performance'),
      const SizedBox(height: 8),
      _buildStudentPanel(students),
      const SizedBox(height: 16),
      const _SectionTitle('Topic Mastery'),
      const SizedBox(height: 8),
      _buildTopicPanel(topics),
      const SizedBox(height: 16),
      const _SectionTitle('Question Difficulty'),
      const SizedBox(height: 8),
      _buildQuestionTiles(questions),
      const SizedBox(height: 16),
      const _SectionTitle('Assessment Heatmap'),
      const SizedBox(height: 8),
      _buildHeatmap(),
    ]);
  }

  Widget _buildStudentPanel(List<_StudentStat> students) {
    final top = _ranked(students, top: true);
    final last = _ranked(students, top: false);
    return _GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Row(children: [
          Icon(Icons.emoji_events, color: _cyan, size: 14),
          SizedBox(width: 4),
          Text('Top Performers',
              style: TextStyle(color: _cyan, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        for (final (rank, stat) in top)
          _StudentRankRow(rank: rank, stat: stat as _StudentStat?),
        const Divider(color: Colors.white10, height: 20),
        const Row(children: [
          Icon(Icons.trending_down, color: _orange, size: 14),
          SizedBox(width: 4),
          Text('Lowest Performers',
              style: TextStyle(color: _orange, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        for (final (rank, stat) in last)
          _StudentRankRow(rank: rank, stat: stat as _StudentStat?),
      ]),
    );
  }

  Widget _buildTopicPanel(List<_TopicStat> topics) {
    final top = _ranked(topics, top: true);
    final last = _ranked(topics, top: false);
    return _GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Row(children: [
          Icon(Icons.trending_up, color: _green, size: 14),
          SizedBox(width: 4),
          Text('Highest Mastery',
              style: TextStyle(color: _green, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        for (final (_, topic) in top)
          topic == null
              ? const _BlankMasteryRow()
              : _MasteryRow(
                  topic: (topic as _TopicStat).topic,
                  mastery: (topic).rate),
        const Divider(color: Colors.white10, height: 20),
        const Row(children: [
          Icon(Icons.trending_down, color: _red, size: 14),
          SizedBox(width: 4),
          Text('Lowest Mastery',
              style: TextStyle(color: _red, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        for (final (_, topic) in last)
          topic == null
              ? const _BlankMasteryRow()
              : _MasteryRow(
                  topic: (topic as _TopicStat).topic,
                  mastery: (topic).rate),
      ]),
    );
  }

  Widget _buildQuestionTiles(List<_QStat> questions) {
    if (questions.isEmpty) {
      return _GlassPanel(
        padding: const EdgeInsets.all(12),
        child: const Text('No question data yet.', style: TextStyle(color: _muted)),
      );
    }
    final best = questions.first;
    final worst = questions.last;
    return Column(children: [
      _QuestionPerformanceTile(
        label: 'MOST CORRECT QUESTION',
        question: 'Q${best.qNum}  ·  ${best.correct}/${best.total} correct',
        correctRate: '${(best.rate * 100).round()}%',
        color: _green,
        icon: Icons.emoji_events_outlined,
      ),
      const SizedBox(height: 8),
      _QuestionPerformanceTile(
        label: 'MOST WRONG QUESTION',
        question: 'Q${worst.qNum}  ·  ${worst.correct}/${worst.total} correct',
        correctRate: '${(worst.rate * 100).round()}%',
        color: _red,
        icon: Icons.trending_down,
      ),
    ]);
  }

  Widget _buildHeatmap() {
    final students = _studentRanking;
    if (students.isEmpty) return const SizedBox.shrink();
    final maxQ = _dr.fold<int>(0, (mx, d) {
      final t = (d['totalQuestions'] as num?)?.toInt() ?? 0;
      return t > mx ? t : mx;
    });
    if (maxQ == 0) return const SizedBox.shrink();
    final wrongByStudent = <String, Set<int>>{};
    for (final qr in _qr.where((q) => !((q['isCorrect'] as bool?) ?? true))) {
      final sid = (qr['studentId'] as String?) ?? '';
      final qn = (qr['questionNumber'] as num?)?.toInt() ?? 0;
      wrongByStudent.putIfAbsent(sid, () => {}).add(qn);
    }
    final qNums = List.generate(maxQ, (i) => i + 1);
    return _GlassPanel(
      padding: const EdgeInsets.all(10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const SizedBox(width: 84),
            for (final qn in qNums)
              SizedBox(
                width: 28,
                child: Center(
                    child: Text('Q$qn',
                        style: const TextStyle(color: _muted, fontSize: 10))),
              ),
          ]),
          const SizedBox(height: 4),
          for (final s in students)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(children: [
                SizedBox(
                    width: 84,
                    child: Text(s.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11))),
                for (final qn in qNums)
                  Container(
                    width: 26,
                    height: 20,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: (wrongByStudent[s.id]?.contains(qn) ?? false)
                          ? _red.withValues(alpha: .72)
                          : _green.withValues(alpha: .72),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ]),
            ),
          const SizedBox(height: 6),
          Row(children: [
            Container(
                width: 14, height: 10,
                decoration: BoxDecoration(
                    color: _green.withValues(alpha: .72),
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 4),
            const Text('Correct', style: TextStyle(color: _muted, fontSize: 10)),
            const SizedBox(width: 12),
            Container(
                width: 14, height: 10,
                decoration: BoxDecoration(
                    color: _red.withValues(alpha: .72),
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 4),
            const Text('Wrong', style: TextStyle(color: _muted, fontSize: 10)),
          ]),
        ]),
      ),
    );
  }

  // Returns 3 (rank, item?) pairs: top=true → first 3, top=false → last 3 (non-overlapping)
  static List<(int?, Object?)> _ranked(List<Object> sorted, {required bool top}) {
    const n = 3;
    if (top) {
      return List.generate(n,
          (i) => i < sorted.length ? (i + 1 as int?, sorted[i] as Object?) : (null, null));
    } else {
      final rem = sorted.length > n ? sorted.sublist(n) : <Object>[];
      return List.generate(n, (i) {
        final ri = rem.length - n + i;
        if (ri < 0) return (null, null);
        return (n + ri + 1 as int?, rem[ri] as Object?);
      });
    }
  }
}

// ─── Analytics Data Classes ──────────────────────────────────────────────────

class _StudentStat {
  const _StudentStat({required this.id, required this.name, required this.correct, required this.total});
  final String id;
  final String name;
  final int correct;
  final int total;
  double get rate => total > 0 ? correct / total : 0.0;
}

class _TopicStat {
  const _TopicStat({required this.topic, required this.correct, required this.total});
  final String topic;
  final int correct;
  final int total;
  double get rate => total > 0 ? correct / total : 0.0;
}

class _QStat {
  const _QStat({required this.qNum, required this.correct, required this.total});
  final int qNum;
  final int correct;
  final int total;
  double get rate => total > 0 ? correct / total : 0.0;
}

class _StudentRecord {
  const _StudentRecord({
    required this.id,
    required this.name,
    required this.classId,
    required this.theme,
    required this.docId,
  });
  final String id;
  final String name;
  final String classId;
  final String theme;
  final String docId;
}

// ─── Analytics Widgets ───────────────────────────────────────────────────────

class _AssessmentChip extends StatelessWidget {
  const _AssessmentChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _cyan.withValues(alpha: .18) : _panelLight,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? _cyan : Colors.white10),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? _cyan : Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13)),
      ),
    );
  }
}

class _StudentRankRow extends StatelessWidget {
  const _StudentRankRow({required this.rank, required this.stat});
  final int? rank;
  final _StudentStat? stat;

  @override
  Widget build(BuildContext context) {
    if (stat == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          const SizedBox(width: 28),
          Expanded(
              child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .05),
                      borderRadius: BorderRadius.circular(999)))),
          const SizedBox(width: 44),
        ]),
      );
    }
    final r = stat!.rate;
    final color = r >= 0.7 ? _green : r >= 0.4 ? _orange : _red;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(
            width: 28,
            child: Text('#$rank',
                style: const TextStyle(
                    color: _muted, fontSize: 12, fontWeight: FontWeight.w700))),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(stat!.name,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: r,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: .08),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 36,
          child: Text('${(r * 100).round()}%',
              textAlign: TextAlign.right,
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _BlankMasteryRow extends StatelessWidget {
  const _BlankMasteryRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        const Expanded(flex: 3, child: SizedBox(height: 10)),
        Expanded(
            flex: 4,
            child: Container(
                height: 7,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .05),
                    borderRadius: BorderRadius.circular(999)))),
        const SizedBox(width: 46),
      ]),
    );
  }
}

Future<Map<String, List<(String, String)>>> _loadClassStudentMap(String uid) async {
  final classSnap = await FirebaseFirestore.instance
      .collection('classes')
      .where('ownerUid', isEqualTo: uid)
      .get();
  final classes = classSnap.docs.map((d) => (d['name'] as String?) ?? '').where((n) => n.isNotEmpty).toList()..sort();
  final studentSnap = await FirebaseFirestore.instance
      .collection('students')
      .where('ownerUid', isEqualTo: uid)
      .get();
  final map = <String, List<(String, String)>>{for (final c in classes) c: []};
  for (final d in studentSnap.docs) {
    final cid = (d['classId'] as String?) ?? '';
    if (map.containsKey(cid)) {
      map[cid]!.add(((d['studentId'] as String?) ?? '', (d['name'] as String?) ?? ''));
    }
  }
  return map;
}

class ManageClassPage extends StatefulWidget {
  const ManageClassPage({super.key});
  @override
  State<ManageClassPage> createState() => _ManageClassPageState();
}

class _ManageClassPageState extends State<ManageClassPage> {
  bool _loading = true;
  String _selectedClass = '';
  List<String> _classes = [];
  List<_StudentRecord> _allStudents = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final classSnap = await FirebaseFirestore.instance
          .collection('classes')
          .where('ownerUid', isEqualTo: uid)
          .get();
      final classes = classSnap.docs
          .map((d) => (d['name'] as String?) ?? '')
          .where((n) => n.isNotEmpty)
          .toList()
        ..sort();
      final studentSnap = await FirebaseFirestore.instance
          .collection('students')
          .where('ownerUid', isEqualTo: uid)
          .get();
      final students = studentSnap.docs.map((d) => _StudentRecord(
            id: (d['studentId'] as String?) ?? '',
            name: (d['name'] as String?) ?? '',
            classId: (d['classId'] as String?) ?? '',
            theme: (d['theme'] as String?) ?? '',
            docId: d.id,
          )).toList();
      if (mounted) {
        setState(() {
          _classes = classes;
          _allStudents = students;
          if (!classes.contains(_selectedClass)) {
            _selectedClass = classes.isNotEmpty ? classes.first : '';
          }
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('[ManageClass] load: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_StudentRecord> get _classStudents =>
      _allStudents.where((s) => s.classId == _selectedClass).toList();

  String _generateStudentId(String name) {
    final initials = name.trim().split(RegExp(r'\s+')).map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join();
    final existing = _allStudents.map((s) => s.id).toSet();
    if (!existing.contains(initials)) return initials;
    int n = 1;
    while (existing.contains('$initials$n')) { n++; }
    return '$initials$n';
  }

  Future<void> _addClass(String name) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance.collection('classes').add({'name': name, 'ownerUid': uid});
    _selectedClass = name;
    await _load();
  }

  Future<void> _deleteClass(String className) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final classSnap = await FirebaseFirestore.instance
        .collection('classes')
        .where('ownerUid', isEqualTo: uid)
        .where('name', isEqualTo: className)
        .get();
    for (final d in classSnap.docs) { await d.reference.delete(); }
    final studentSnap = await FirebaseFirestore.instance
        .collection('students')
        .where('ownerUid', isEqualTo: uid)
        .where('classId', isEqualTo: className)
        .get();
    for (final d in studentSnap.docs) { await d.reference.delete(); }
    await _load();
  }

  Future<void> _addStudent(String name, String theme) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance.collection('students').add({
      'classId': _selectedClass,
      'studentId': _generateStudentId(name),
      'name': name,
      'theme': theme,
      'ownerUid': uid,
    });
    await _load();
  }

  Future<void> _deleteStudent(String docId) async {
    await FirebaseFirestore.instance.collection('students').doc(docId).delete();
    await _load();
  }

  Future<void> _updateStudentTheme(String docId, String theme) async {
    await FirebaseFirestore.instance.collection('students').doc(docId).update({'theme': theme});
    await _load();
  }

  void _showAddClassSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Add Class', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 14),
          _GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'e.g. 6D',
                hintStyle: TextStyle(color: _muted),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _FlowPrimaryBtn(
            label: 'Add',
            onTap: () {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              _addClass(name);
            },
          ),
        ]),
      ),
    );
  }

  void _showAddStudentSheet() {
    final nameCtrl = TextEditingController();
    int themeIndex = 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Add Student', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 14),
            _GlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: TextField(
                controller: nameCtrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Full name',
                  hintStyle: TextStyle(color: _muted),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Interest Theme', style: TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < _interestThemes.length; i++)
                  GestureDetector(
                    onTap: () => setModal(() => themeIndex = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: themeIndex == i ? _cyan.withValues(alpha: .18) : _panelLight,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: themeIndex == i ? _cyan : Colors.white10),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(_interestThemes[i].$2, size: 13,
                            color: themeIndex == i ? _cyan : _muted),
                        const SizedBox(width: 5),
                        Text(_interestThemes[i].$1,
                            style: TextStyle(
                                fontSize: 11,
                                color: themeIndex == i ? _cyan : Colors.white)),
                      ]),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _FlowPrimaryBtn(
              label: 'Add Student',
              onTap: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(ctx);
                _addStudent(name, _interestThemes[themeIndex].$1);
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _showEditThemeSheet(_StudentRecord student) {
    int themeIndex = _interestThemes.indexWhere((t) => t.$1 == student.theme);
    if (themeIndex < 0) themeIndex = 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Edit Theme – ${student.name}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < _interestThemes.length; i++)
                  GestureDetector(
                    onTap: () => setModal(() => themeIndex = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: themeIndex == i ? _cyan.withValues(alpha: .18) : _panelLight,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: themeIndex == i ? _cyan : Colors.white10),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(_interestThemes[i].$2, size: 13,
                            color: themeIndex == i ? _cyan : _muted),
                        const SizedBox(width: 5),
                        Text(_interestThemes[i].$1,
                            style: TextStyle(
                                fontSize: 11,
                                color: themeIndex == i ? _cyan : Colors.white)),
                      ]),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _FlowPrimaryBtn(
              label: 'Save',
              onTap: () {
                Navigator.pop(ctx);
                _updateStudentTheme(student.docId, _interestThemes[themeIndex].$1);
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _confirmDeleteClass(String className) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: Text('Delete $className?',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: const Text(
            'This will permanently delete the class and all its students.',
            style: TextStyle(color: _muted, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteClass(className);
            },
            child: const Text('Delete', style: TextStyle(color: _red)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteStudent(_StudentRecord student) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: Text('Remove ${student.name}?',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: const Text('This student will be permanently removed.',
            style: TextStyle(color: _muted, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteStudent(student.docId);
            },
            child: const Text('Delete', style: TextStyle(color: _red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final students = _classStudents;
    return _PageScaffold(
      title: 'Manage Classes',
      child: _loading
          ? const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator(color: _cyan)))
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Class chips + add/delete buttons
              Row(children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final c in _classes)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedClass = c),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: _selectedClass == c
                                    ? _cyan.withValues(alpha: .18)
                                    : _panelLight,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                    color: _selectedClass == c ? _cyan : Colors.white10),
                              ),
                              child: Text(c,
                                  style: TextStyle(
                                      color: _selectedClass == c ? _cyan : Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13)),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _showAddClassSheet,
                  child: Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(
                      color: _panelLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: const Icon(Icons.add, color: _cyan, size: 18),
                  ),
                ),
                if (_selectedClass.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _confirmDeleteClass(_selectedClass),
                    child: Container(
                      width: 34, height: 34,
                      decoration: BoxDecoration(
                        color: _panelLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: const Icon(Icons.delete_outline, color: _red, size: 18),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 14),
              if (_classes.isEmpty)
                _GlassPanel(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: const [
                    Icon(Icons.class_outlined, color: _muted, size: 40),
                    SizedBox(height: 8),
                    Text('No classes yet',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 4),
                    Text('Tap + to add your first class.',
                        style: TextStyle(color: _muted, fontSize: 12)),
                  ]),
                )
              else ...[
                const _SectionTitle('Student Roster'),
                const SizedBox(height: 8),
                if (students.isEmpty)
                  _GlassPanel(
                    padding: const EdgeInsets.all(20),
                    child: Column(children: const [
                      Icon(Icons.person_add_outlined, color: _muted, size: 32),
                      SizedBox(height: 6),
                      Text('No students yet',
                          style: TextStyle(color: _muted, fontSize: 13)),
                    ]),
                  )
                else
                  for (final s in students) _buildStudentCard(s),
                const SizedBox(height: 10),
                _FlowPrimaryBtn(
                  label: 'Add Student',
                  onTap: _showAddStudentSheet,
                ),
              ],
            ]),
    );
  }

  Widget _buildStudentCard(_StudentRecord student) {
    final initials = student.id;
    final themeEntry = _interestThemes.firstWhere(
        (t) => t.$1 == student.theme,
        orElse: () => _interestThemes.first);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _GlassPanel(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: _cyan.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Center(
              child: Text(initials,
                  style: const TextStyle(
                      color: _cyan, fontWeight: FontWeight.w800, fontSize: 11)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(student.name,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Row(children: [
              Icon(themeEntry.$2, size: 11, color: _muted),
              const SizedBox(width: 4),
              Text(themeEntry.$1,
                  style: const TextStyle(color: _muted, fontSize: 11)),
            ]),
          ])),
          GestureDetector(
            onTap: () => _showEditThemeSheet(student),
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: _panelLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.edit_outlined, size: 14, color: _muted),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => _confirmDeleteStudent(student),
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: _panelLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.delete_outline, size: 14, color: _red),
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Discover Data ──────────────────────────────────────────────────────────

const _discoverTopics = [
  'All', 'Fractions', 'Decimals', 'Percentages',
  'Ratio', 'Integers', 'Measurement', 'Geometry', 'Algebra', 'Data',
];

class _TeachCard {
  const _TeachCard({
    required this.topic, required this.icon, required this.color,
    required this.title, required this.body, required this.tip,
  });
  final String topic;
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String tip;
}

class _ProblemEntry {
  const _ProblemEntry({
    required this.topic, required this.question,
    required this.answer, required this.level,
  });
  final String topic;
  final String question;
  final String answer;
  final String level;
}

const _teachCards = <_TeachCard>[
  _TeachCard(
    topic: 'Fractions', icon: Icons.pie_chart_outline, color: _orange,
    title: 'Adding & Subtracting Mixed Numbers',
    body: 'Convert to improper fractions first. Find the LCM of denominators. E.g. 2¾ + 1⅔ = 11/4 + 5/3 = 33/12 + 20/12 = 53/12 = 4 5/12.',
    tip: 'Watch out: pupils often add denominators too (½ + ⅓ = 2/5). Use fraction strips to show why this is wrong.',
  ),
  _TeachCard(
    topic: 'Fractions', icon: Icons.close, color: _orange,
    title: 'Multiplying & Dividing Fractions',
    body: 'Multiply: numerator × numerator, denominator × denominator. Divide: KFC method — Keep the first, Flip the second, Change ÷ to ×.',
    tip: 'Real context: "Mak Cik Ros uses ¾ of a bottle of oil per batch of kuih. She makes 2⅔ batches. How much oil does she use?"',
  ),
  _TeachCard(
    topic: 'Decimals', icon: Icons.format_list_numbered, color: _cyan,
    title: 'Place Value & Rounding Decimals',
    body: 'KSSR Year 6 covers up to 3 decimal places. Rounding: look at the digit to the right — ≥5 round up, <5 round down.',
    tip: 'Misconception: pupils think 0.30 > 0.3 because "more digits". Use a number line to correct this visually.',
  ),
  _TeachCard(
    topic: 'Decimals', icon: Icons.calculate_outlined, color: _cyan,
    title: 'Multiplying & Dividing Decimals',
    body: 'Multiply like whole numbers, then count total decimal places in both factors. Divide by making the divisor a whole number first.',
    tip: 'E.g. 2.4 × 1.5 = 24 × 15 ÷ 100 = 3.6. Link to money: "RM 2.40 per item × 15 items = RM 36.00".',
  ),
  _TeachCard(
    topic: 'Percentages', icon: Icons.percent, color: _green,
    title: 'Converting: Fraction ↔ Decimal ↔ Percentage',
    body: 'Fraction→Decimal: divide. Decimal→%: × 100. %→Fraction: write over 100, simplify. E.g. ¾ = 0.75 = 75%.',
    tip: 'Memorise key values: 1/4=25%, 1/3≈33.3%, 1/2=50%, 2/3≈66.7%, 3/4=75%. Make a laminated reference card.',
  ),
  _TeachCard(
    topic: 'Percentages', icon: Icons.shopping_bag_outlined, color: _green,
    title: 'Finding a Percentage of a Quantity',
    body: 'Method: % ÷ 100 × quantity. E.g. 35% of 120 = 35/100 × 120 = 42. Or build from 10% = 12, so 30% = 36, 5% = 6, total 42.',
    tip: 'Malaysian context: "Kedai Pak Ali offers 20% discount. A baju costs RM 45. Find the sale price."',
  ),
  _TeachCard(
    topic: 'Ratio', icon: Icons.compare_arrows, color: _orange,
    title: 'Simplifying & Equivalent Ratios',
    body: 'Simplify by dividing all parts by their HCF. Equivalent ratios multiply/divide all parts by the same number. A ratio 2:3 means total 5 parts.',
    tip: 'Link to fractions: in ratio 2:3, the first quantity is 2/5 of the total. Helps pupils find individual amounts.',
  ),
  _TeachCard(
    topic: 'Ratio', icon: Icons.account_balance_wallet_outlined, color: _orange,
    title: 'Sharing in a Given Ratio',
    body: 'Step 1: find total parts. Step 2: divide total by total parts → value of 1 part. Step 3: multiply each ratio number by value of 1 part.',
    tip: 'E.g. RM 420 shared 2:3:5. Total parts=10. 1 part=RM 42. Shares: RM 84, RM 126, RM 210.',
  ),
  _TeachCard(
    topic: 'Integers', icon: Icons.thermostat_outlined, color: _red,
    title: 'Understanding Directed Numbers',
    body: 'Integers: positive whole numbers, zero, and negative whole numbers. On the number line: positive is right, negative is left of zero.',
    tip: 'Contexts: temperature (Genting -3°C vs KL 32°C), sea level, lift floors, bank balance (overdraft). Make it concrete.',
  ),
  _TeachCard(
    topic: 'Integers', icon: Icons.add_circle_outline, color: _red,
    title: 'Adding & Subtracting Integers',
    body: 'Same signs: add, keep sign. Different signs: subtract, take sign of the larger absolute value. Subtracting a negative = adding a positive.',
    tip: 'E.g. 5 − (−3) = 5 + 3 = 8. Use two-colour counters: red for negative, yellow for positive. Zero pairs cancel out.',
  ),
  _TeachCard(
    topic: 'Algebra', icon: Icons.edit_note_outlined, color: Color(0xFF8B7DFF),
    title: 'Writing Algebraic Expressions',
    body: '3n means 3 × n. n + 5 means 5 more than n. Like terms can be collected: 3n + 2n = 5n. Unlike terms (3n + 2) cannot be simplified further.',
    tip: 'Start with real contexts: "Ahmad has n stickers. Ravi has 4 more." Ravi = n + 4. Together = 2n + 4.',
  ),
  _TeachCard(
    topic: 'Algebra', icon: Icons.balance_outlined, color: Color(0xFF8B7DFF),
    title: 'Solving Simple Linear Equations',
    body: 'Keep both sides balanced: apply the same operation to both sides. Isolate the variable. E.g. 2n + 3 = 11 → 2n = 8 → n = 4.',
    tip: 'Use a balance scale model. "Both pans must stay level." If you remove 3 from one pan, remove 3 from the other.',
  ),
  _TeachCard(
    topic: 'Measurement', icon: Icons.straighten, color: _cyan,
    title: 'Unit Conversion Mastery',
    body: 'Length: km↔m (×1000), m↔cm (×100). Mass: t↔kg (×1000), kg↔g (×1000). Volume: kL↔L (×1000), L↔mL (×1000).',
    tip: 'Draw a conversion staircase on the board: step down = multiply, step up = divide. Let pupils draw their own.',
  ),
  _TeachCard(
    topic: 'Measurement', icon: Icons.crop_square_outlined, color: _cyan,
    title: 'Perimeter & Area of Compound Shapes',
    body: 'Perimeter: trace the outer edge only. Area: split compound shape into rectangles, find each area, add or subtract as needed.',
    tip: 'Common error: pupils include interior dividing lines in the perimeter. Use the "ant walk" analogy — the ant only walks the outer edge.',
  ),
  _TeachCard(
    topic: 'Geometry', icon: Icons.change_history_outlined, color: _orange,
    title: 'Angles in Polygons',
    body: 'Triangle: 180°. Quadrilateral: 360°. Pentagon: 540°. Formula: (n − 2) × 180° for any n-sided polygon.',
    tip: 'Tear the three corners off a paper triangle and arrange them along a straight line — they form exactly 180°. Pupils never forget this.',
  ),
  _TeachCard(
    topic: 'Geometry', icon: Icons.flip, color: _orange,
    title: 'Lines of Symmetry',
    body: 'A line of symmetry divides a shape into two identical mirror-image halves. Regular n-gon has n lines of symmetry. A circle has infinitely many.',
    tip: 'Use physical paper folding. Ask: "Does the shape fold onto itself exactly?" Mark each fold line as a line of symmetry.',
  ),
  _TeachCard(
    topic: 'Data', icon: Icons.bar_chart, color: _green,
    title: 'Reading & Constructing Bar Charts',
    body: 'Check the scale — each small division may represent more than 1 unit. Always label both axes and give the chart a title.',
    tip: 'After reading a chart, ask pupils to write three statements: one observation, one comparison, one calculation.',
  ),
  _TeachCard(
    topic: 'Data', icon: Icons.pie_chart, color: _green,
    title: 'Interpreting Pie Charts',
    body: 'Total = 360° or 100%. Quantity from %: (% ÷ 100) × total. From degrees: (degrees ÷ 360) × total. All sectors must sum to 100%.',
    tip: 'Malaysian survey context: "200 pupils chose favourite activities — Sports 30%, Reading 25%, Games 20%, Arts 15%, Others 10%."',
  ),
];

const _problemEntries = <_ProblemEntry>[
  _ProblemEntry(
    topic: 'Fractions',
    question: 'Ahmad has 3¾ kg of ikan bilis. He sells 1⅗ kg at the pasar. How many kg does he have left?',
    answer: '2 3/20 kg', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Fractions',
    question: 'A rectangle is 5½ cm long and 2¾ cm wide. What is its area?',
    answer: '15⅛ cm²', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Fractions',
    question: 'Siti uses ⅔ of a packet of santan per pot of rendang. She has 4½ packets. How many pots can she make?',
    answer: '6¾ pots', level: 'Advanced',
  ),
  _ProblemEntry(
    topic: 'Decimals',
    question: 'A hawker sold 3.45 kg of nasi lemak on Monday, 2.8 kg on Tuesday, and 4.125 kg on Wednesday. What is the total mass?',
    answer: '10.375 kg', level: 'Basic',
  ),
  _ProblemEntry(
    topic: 'Decimals',
    question: 'Encik Raj buys 4 pieces of batik at RM 12.75 each. How much does he pay in total?',
    answer: 'RM 51.00', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Decimals',
    question: 'A ribbon 8.4 m long is cut into pieces of 0.35 m each. How many pieces are there?',
    answer: '24 pieces', level: 'Advanced',
  ),
  _ProblemEntry(
    topic: 'Percentages',
    question: 'A kedai runcit sells 240 packets of kerepek. 35% are kerepek ubi. How many packets of kerepek ubi are sold?',
    answer: '84 packets', level: 'Basic',
  ),
  _ProblemEntry(
    topic: 'Percentages',
    question: 'Aiman scored 78 out of 120 marks in a test. What is his percentage score? (1 decimal place)',
    answer: '65.0%', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Percentages',
    question: 'A baju originally costs RM 80. A kedai offers a 15% discount. What is the sale price?',
    answer: 'RM 68.00', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Ratio',
    question: 'In Darjah 6 Amanah, boys to girls ratio is 3:4. There are 21 boys. How many pupils are in the class?',
    answer: '49 pupils', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Ratio',
    question: 'Mak Pah mixes flour and sugar in ratio 5:2 for kuih. If she uses 350 g of flour, how much sugar does she need?',
    answer: '140 g', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Ratio',
    question: 'Ali, Bakar, and Chong share a prize of RM 420 in ratio 2:3:5. How much does Chong receive?',
    answer: 'RM 210', level: 'Advanced',
  ),
  _ProblemEntry(
    topic: 'Integers',
    question: 'The temperature at the peak of Gunung Kinabalu is −4°C. At the base it is 26°C. Find the difference in temperature.',
    answer: '30°C', level: 'Basic',
  ),
  _ProblemEntry(
    topic: 'Integers',
    question: 'A lift is at floor −2. It goes up 8 floors, then down 3 floors. What floor is it on now?',
    answer: 'Floor 3', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Integers',
    question: 'Calculate: (−15) + 8 − (−6) + (−3)',
    answer: '−4', level: 'Advanced',
  ),
  _ProblemEntry(
    topic: 'Measurement',
    question: 'A rectangular school field is 85 m long and 60 m wide. Find its perimeter and area.',
    answer: 'Perimeter = 290 m, Area = 5 100 m²', level: 'Basic',
  ),
  _ProblemEntry(
    topic: 'Measurement',
    question: 'An L-shaped garden has outer dimensions 12 m × 8 m with a 4 m × 3 m corner cut out. What is the area?',
    answer: '84 m²', level: 'Advanced',
  ),
  _ProblemEntry(
    topic: 'Measurement',
    question: 'A water tank holds 540 litres when full. It is currently ⅔ full. How many more litres are needed to fill it?',
    answer: '180 litres', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Geometry',
    question: 'Find angle x in a triangle where the other two angles are 52° and 79°.',
    answer: 'x = 49°', level: 'Basic',
  ),
  _ProblemEntry(
    topic: 'Geometry',
    question: 'A regular hexagon has a perimeter of 54 cm. What is the side length? How many lines of symmetry does it have?',
    answer: '9 cm; 6 lines of symmetry', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Algebra',
    question: 'Solve: 3n + 7 = 22',
    answer: 'n = 5', level: 'Basic',
  ),
  _ProblemEntry(
    topic: 'Algebra',
    question: 'Nurul has n comic books. Farid has 3 times as many. Together they have 48. Find n.',
    answer: 'n = 12 (Nurul: 12, Farid: 36)', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Algebra',
    question: 'The cost of p pens and 2 notebooks is RM (3p + 8). If p = 4, find the total cost.',
    answer: 'RM 20', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Data',
    question: 'A pie chart shows favourite fruits of 200 pupils: Mango 30%, Durian 25%, Rambutan 20%, Mangosteen 15%, Others 10%. How many prefer durian?',
    answer: '50 pupils', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Data',
    question: 'A bar chart shows books read per month: Jan 45, Feb 60, Mar 38, Apr 55. What is the monthly average?',
    answer: '49.5 books', level: 'Standard',
  ),
  _ProblemEntry(
    topic: 'Data',
    question: 'In a frequency table the modal class of test scores is 71–80. What does this mean?',
    answer: 'More pupils scored 71–80 than any other range.', level: 'Basic',
  ),
];

// ─── Discover Page ──────────────────────────────────────────────────────────

class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});
  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  String _selectedTopic = 'All';
  String _selectedType = 'All';   // All | Strategies | Problems
  String _selectedLevel = 'All';  // All | Basic | Standard | Advanced
  final _searchCtrl = TextEditingController();
  String _query = '';
  final Set<String> _shownAnswers = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _symbolFor(String topic) {
    switch (topic) {
      case 'Fractions':   return '¾';
      case 'Decimals':    return '.5';
      case 'Percentages': return '%';
      case 'Ratio':       return 'a:b';
      case 'Integers':    return '−n';
      case 'Algebra':     return 'x²';
      case 'Measurement': return 'm²';
      case 'Geometry':    return '△';
      case 'Data':        return '≡';
      default:            return 'Σ';
    }
  }

  List<_TeachCard> get _cards {
    if (_selectedType == 'Problems') return [];
    return _teachCards.where((c) {
      if (_selectedTopic != 'All' && c.topic != _selectedTopic) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return c.title.toLowerCase().contains(q) ||
            c.body.toLowerCase().contains(q) ||
            c.topic.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  List<_ProblemEntry> get _problems {
    if (_selectedType == 'Strategies') return [];
    return _problemEntries.where((p) {
      if (_selectedTopic != 'All' && p.topic != _selectedTopic) return false;
      if (_selectedLevel != 'All' && p.level != _selectedLevel) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return p.question.toLowerCase().contains(q) || p.topic.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  Widget _chip(String label, bool selected, Color accent, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: .18) : _panelLight,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? accent : Colors.white10),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? accent : _muted,
                fontSize: 12,
                fontWeight: FontWeight.w700)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = _cards;
    final problems = _problems;
    return _PageScaffold(
      title: 'Discover',
      subtitle: 'KSSR Year 6 Mathematics',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // ── Search ──────────────────────────────────────────────────────
        TextField(
          controller: _searchCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search, color: _muted),
            hintText: 'Search topics, strategies, problems...',
            hintStyle: const TextStyle(color: _muted),
            filled: true,
            fillColor: _panelLight,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              borderSide: BorderSide.none,
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: _muted, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        // ── Topic filter ────────────────────────────────────────────────
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final t in _discoverTopics)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _chip(t, _selectedTopic == t, _cyan, () {
                    setState(() {
                      _selectedTopic = t;
                      _shownAnswers.clear();
                    });
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // ── Type filter ─────────────────────────────────────────────────
        Row(children: [
          const Text('Type ', style: TextStyle(color: _muted, fontSize: 11)),
          _chip('All', _selectedType == 'All', _orange,
              () => setState(() => _selectedType = 'All')),
          const SizedBox(width: 6),
          _chip('Strategies', _selectedType == 'Strategies', _orange,
              () => setState(() => _selectedType = 'Strategies')),
          const SizedBox(width: 6),
          _chip('Problems', _selectedType == 'Problems', _orange,
              () => setState(() => _selectedType = 'Problems')),
        ]),
        const SizedBox(height: 8),
        // ── Difficulty filter (only meaningful for Problems) ─────────────
        Row(children: [
          const Text('Level ', style: TextStyle(color: _muted, fontSize: 11)),
          for (final pair in [
            ('All', Colors.white54),
            ('Basic', _green),
            ('Standard', _cyan),
            ('Advanced', _orange),
          ]) ...[
            _chip(pair.$1, _selectedLevel == pair.$1, pair.$2,
                () => setState(() => _selectedLevel = pair.$1)),
            const SizedBox(width: 6),
          ],
        ]),
        const SizedBox(height: 18),
        // ── Content ─────────────────────────────────────────────────────
        if (cards.isEmpty && problems.isEmpty)
          _GlassPanel(
            padding: const EdgeInsets.all(24),
            child: Column(children: const [
              Icon(Icons.search_off, color: _muted, size: 40),
              SizedBox(height: 8),
              Text('No results found',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 4),
              Text('Try a different keyword or topic.',
                  style: TextStyle(color: _muted, fontSize: 12)),
            ]),
          )
        else ...[
          if (cards.isNotEmpty) ...[
            const _SectionTitle('Teaching Strategies'),
            const SizedBox(height: 10),
            for (final card in cards) _buildTeachCard(card),
            const SizedBox(height: 8),
          ],
          if (problems.isNotEmpty) ...[
            const _SectionTitle('Word Problem Bank'),
            const SizedBox(height: 10),
            for (final p in problems) _buildProblemCard(p),
          ],
        ],
      ]),
    );
  }

  Widget _buildTeachCard(_TeachCard card) {
    final symbol = _symbolFor(card.topic);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // ── Banner header ──────────────────────────────────────────────
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    card.color.withValues(alpha: .45),
                    card.color.withValues(alpha: .08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(children: [
                // Decorative large symbol (background)
                Positioned(
                  right: 16, bottom: -8,
                  child: Text(symbol,
                      style: TextStyle(
                          fontSize: 80,
                          fontWeight: FontWeight.w900,
                          color: card.color.withValues(alpha: .18),
                          height: 1)),
                ),
                // Decorative grid dots (top-right)
                Positioned(
                  right: 14, top: 14,
                  child: Wrap(
                    spacing: 5, runSpacing: 5,
                    children: List.generate(12, (_) => Container(
                      width: 3, height: 3,
                      decoration: BoxDecoration(
                        color: card.color.withValues(alpha: .25),
                        shape: BoxShape.circle,
                      ),
                    )),
                  ),
                ),
                // Icon + title
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  child: Row(children: [
                    Container(
                      width: 62, height: 62,
                      decoration: BoxDecoration(
                        color: card.color.withValues(alpha: .25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: card.color.withValues(alpha: .4), width: 1.5),
                      ),
                      child: Icon(card.icon, color: card.color, size: 34),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: card.color.withValues(alpha: .25),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(card.topic.toUpperCase(),
                              style: TextStyle(
                                  color: card.color,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8)),
                        ),
                        const SizedBox(height: 6),
                        Text(card.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                height: 1.2)),
                      ],
                    )),
                  ]),
                ),
              ]),
            ),
          ),
          // ── Body ───────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(card.body,
                  style: const TextStyle(color: _muted, fontSize: 12, height: 1.55)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _cyan.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _cyan.withValues(alpha: .2)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.lightbulb_outline, color: _cyan, size: 14),
                  const SizedBox(width: 8),
                  Expanded(child: Text(card.tip,
                      style: const TextStyle(
                          color: _cyan, fontSize: 11, height: 1.45))),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildProblemCard(_ProblemEntry problem) {
    final shown = _shownAnswers.contains(problem.question);
    final levelColor = problem.level == 'Basic'
        ? _green
        : problem.level == 'Standard'
            ? _cyan
            : _orange;
    final levelIcon = problem.level == 'Basic'
        ? Icons.star_border
        : problem.level == 'Standard'
            ? Icons.star_half
            : Icons.star;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Left difficulty stripe
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: levelColor,
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(12)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Tags row
                  Row(children: [
                    Icon(levelIcon, size: 12, color: levelColor),
                    const SizedBox(width: 4),
                    Text(problem.level,
                        style: TextStyle(
                            color: levelColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _panelLight,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(problem.topic,
                          style: const TextStyle(
                              color: _muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600)),
                    ),
                  ]),
                  const SizedBox(height: 9),
                  // Question
                  Text(problem.question,
                      style: const TextStyle(fontSize: 13, height: 1.45)),
                  const SizedBox(height: 10),
                  // Answer reveal
                  if (shown)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: _green.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: _green.withValues(alpha: .25)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.check_circle_outline,
                            color: _green, size: 15),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Answer: ${problem.answer}',
                            style: const TextStyle(
                                color: _green,
                                fontSize: 12,
                                fontWeight: FontWeight.w600))),
                      ]),
                    )
                  else
                    GestureDetector(
                      onTap: () =>
                          setState(() => _shownAnswers.add(problem.question)),
                      child: Row(children: [
                        Icon(Icons.visibility_outlined,
                            size: 13,
                            color: _cyan.withValues(alpha: .8)),
                        const SizedBox(width: 5),
                        Text('Show Answer',
                            style: TextStyle(
                                color: _cyan.withValues(alpha: .8),
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final user = authService.currentUser;
    final displayName = user?.displayName?.isNotEmpty == true
        ? user!.displayName!
        : (user?.email?.split('@').first ?? 'Teacher');

    return _PageScaffold(
      title: 'Profile',
      titleColor: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Image.asset('assets/applogo.png', height: 48, fit: BoxFit.contain),
            ),
          ),
          _GlassPanel(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: _cyan,
                  child: Text(
                    displayName.isNotEmpty ? displayName[0].toUpperCase() : 'T',
                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        user?.email ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _ImpactCard(),
          const SizedBox(height: 14),
          _SettingsTile(
            icon: Icons.layers_outlined,
            title: 'Default Remedial Tier',
            value: 'Intermediate',
          ),
          _SettingsTile(
            icon: Icons.draw_outlined,
            title: 'OCR Handwriting Sensitivity',
          ),
          _SettingsTile(
            icon: Icons.functions,
            title: 'Subject Focus',
            value: 'Fractions & Mixed Ops',
          ),
          _SettingsTile(
            icon: Icons.cloud_done_outlined,
            title: 'Firebase Cloud Sync',
            value: 'Active',
            valueColor: _green,
          ),
          _SettingsTile(icon: Icons.ios_share, title: 'Export Activity Log'),
          _SettingsTile(icon: Icons.notifications_none, title: 'Notifications'),
          _SettingsTile(
            icon: Icons.logout,
            title: 'Sign Out',
            onTap: authService.signOut,
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text(
              'Teachvision v1.0.0',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageScaffold extends StatelessWidget {
  const _PageScaffold({
    required this.title,
    required this.child,
    this.subtitle,
    this.titleColor = _cyan,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!, style: const TextStyle(color: _muted)),
                  ],
                ],
              ),
            ),
            const CircleAvatar(
              radius: 17,
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 20, color: Colors.black),
            ),
          ],
        ),
        const SizedBox(height: 18),
        child,
      ],
    );
  }
}

class _PhoneWidth extends StatelessWidget {
  const _PhoneWidth({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: child,
      ),
    );
  }
}

class _LogoTitle extends StatelessWidget {
  const _LogoTitle({this.centered = false});

  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: centered ? Alignment.center : Alignment.centerLeft,
      child: Image.asset(
        'assets/applogo.png',
        height: 120,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _muted),
        prefixIcon: Icon(icon, color: _muted),
        filled: true,
        fillColor: _panelLight.withValues(alpha: .8),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: BorderSide(color: _cyan.withValues(alpha: .65)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: const BorderSide(color: _cyan, width: 1.4),
        ),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _panel.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .35),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _HeroActionCard extends StatelessWidget {
  const _HeroActionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
  });

  final IconData icon;
  final String title;
  final String body;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        children: [
          Icon(icon, size: 72, color: _orange),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, height: 1.35),
          ),
          const SizedBox(height: 16),
          _ActionButton(
            icon: primaryIcon,
            label: primaryLabel,
            onTap: onPrimary,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  static const Color color = _cyan;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Ink(
        height: 46,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: .75)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: _orange,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}



class _ImpactCard extends StatelessWidget {
  const _ImpactCard();

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI Impact This Month',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Row(
            children: const [
              Expanded(
                child: _ImpactMetric(value: '24 Hrs', label: 'Saved'),
              ),
              Expanded(
                child: _ImpactMetric(
                  value: '1,200+',
                  label: 'Errors Diagnosed',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ImpactMetric extends StatelessWidget {
  const _ImpactMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFFFFD767),
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: _muted)),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.value,
    this.valueColor,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? value;
  final Color? valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.white10)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _muted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (value != null)
              Text(value!, style: TextStyle(color: valueColor ?? _muted)),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: _muted),
          ],
        ),
      ),
    );
  }
}

class _MasteryRow extends StatelessWidget {
  const _MasteryRow({required this.topic, required this.mastery});

  final String topic;
  final double mastery;

  Color get _color {
    if (mastery < 0.5) return _red;
    if (mastery < 0.7) return _orange;
    return _green;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(topic, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            flex: 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: mastery,
                minHeight: 7,
                color: _color,
                backgroundColor: Colors.white.withValues(alpha: .08),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: Text(
              '${(mastery * 100).round()}%',
              textAlign: TextAlign.right,
              style: TextStyle(
                  color: _color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionPerformanceTile extends StatelessWidget {
  const _QuestionPerformanceTile({
    required this.label,
    required this.question,
    required this.correctRate,
    required this.color,
    required this.icon,
  });

  final String label;
  final String question;
  final String correctRate;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: .18),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(question,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          Text(correctRate,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w900,
                  fontSize: 16)),
        ],
      ),
    );
  }
}

// ─── New Assessment Flow Data ────────────────────────────────────────────────




// ─── Worksheet Flow Data ─────────────────────────────────────────────────────

const List<(String, IconData)> _interestThemes = [
  ('Cars & Racing', Icons.directions_car_outlined),
  ('Food & Cooking', Icons.restaurant_outlined),
  ('Sports', Icons.sports_soccer_outlined),
  ('Animals', Icons.pets_outlined),
  ('Space & Science', Icons.rocket_launch_outlined),
  ('Nature', Icons.eco_outlined),
];

const List<(String, String, Color)> _difficultyTiers = [
  ('Basic', 'One-step problems, visual language, guided hints', _green),
  ('Intermediate', 'Two-step problems, moderate word length', _cyan),
  ('Advanced', 'Multi-step, abstract word problems, no hints', _orange),
];

// ─── New Assessment Flow ─────────────────────────────────────────────────────

class _QuestionEdit {
  const _QuestionEdit({
    required this.newAnswer,
    required this.wasCorrect,
    required this.nowCorrect,
  });
  final String newAnswer;
  final bool wasCorrect;
  final bool nowCorrect;
}

class NewAssessmentFlow extends StatefulWidget {
  const NewAssessmentFlow({super.key});
  @override
  State<NewAssessmentFlow> createState() => _NewAssessmentFlowState();
}

class _NewAssessmentFlowState extends State<NewAssessmentFlow> {
  final _pageController = PageController();
  int _step = 0;

  String _selectedClass = '';
  Map<String, List<(String, String)>> _classStudents = {};
  final Set<String> _selectedStudents = {};
  final _nameController = TextEditingController(text: 'Math Quiz – Chap 4');
  String _schemeMethod = 'photo';
  late final String _assessmentId =
      'asm_${DateTime.now().millisecondsSinceEpoch}';

  // Step 2 — scheme capture (photo / upload mode)
  XFile? _schemeQPhoto;
  XFile? _schemeAPhoto;
  bool _schemeExtracting = false;
  bool _schemeExtracted = false;
  bool _schemeError = false;
  List<Map<String, String>> _extractedQA = [];

  // Step 2 — manual input
  List<TextEditingController> _manualQControllers =
      [TextEditingController(), TextEditingController(), TextEditingController()];
  List<TextEditingController> _manualMarksControllers =
      [TextEditingController(), TextEditingController(), TextEditingController()];
  List<TextEditingController> _manualStepsControllers =
      [TextEditingController(), TextEditingController(), TextEditingController()];
  List<TextEditingController> _manualAnsControllers =
      [TextEditingController(), TextEditingController(), TextEditingController()];

  final _imagePicker = ImagePicker();
  final Map<String, XFile?> _capturedPhotos = {};
  String _activeScanStudent = '';
  Map<String, dynamic>? _diagnosisResult;
  bool _apiError = false;
  bool _diagnosing = false;
  bool _saving = false;
  bool _batchPhotosReady = false;
  final Map<String, Map<String, dynamic>> _diagnosisByStudent = {};
  final Map<int, _QuestionEdit> _edits = {};
  final List<String> _scanQueue = [];
  final Set<String> _scannedStudents = {};
  int _scanIndex = 0;

  String get _activeScanStudentName {
    final students = _classStudents[_selectedClass] ?? [];
    for (final (id, name) in students) {
      if (id == _activeScanStudent) return name;
    }
    return _activeScanStudent;
  }

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _loadClassStudentMap(uid).then((map) {
        if (mounted) {
          setState(() {
            _classStudents = map;
            if (_selectedClass.isEmpty && map.isNotEmpty) {
              _selectedClass = map.keys.first;
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    for (final c in [
      ..._manualQControllers, ..._manualMarksControllers,
      ..._manualStepsControllers, ..._manualAnsControllers,
    ]) { c.dispose(); }
    super.dispose();
  }

  void _next() {
    if (_step < 3) {
      final next = _step + 1;
      if (next == 2) {
        final students = _classStudents[_selectedClass] ?? [];
        _scanQueue
          ..clear()
          ..addAll(students
              .where((s) => _selectedStudents.contains(s.$2))
              .map((s) => s.$1));
        _scannedStudents.clear();
        _scanIndex = 0;
        _batchPhotosReady = false;
        _diagnosisByStudent.clear();
        _activeScanStudent =
            _scanQueue.isNotEmpty ? _scanQueue.first : '';
      }
      setState(() => _step = next);
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _skipToNextStudent() {
    if (_scanIndex + 1 < _scanQueue.length) {
      setState(() {
        _scanIndex++;
        _activeScanStudent = _scanQueue[_scanIndex];
        _diagnosisResult = null;
        _edits.clear();
        _apiError = false;
      });
    } else {
      // No more students — leave the flow
      Navigator.of(context).pop();
    }
  }

  void _advanceAfterStudent() {
    _scannedStudents.add(_activeScanStudent);
    if (_scanIndex + 1 < _scanQueue.length) {
      setState(() {
        _scanIndex++;
        _activeScanStudent = _scanQueue[_scanIndex];
        _diagnosisResult = null;
        _edits.clear();
        _apiError = false;
        _step = 2;
      });
      _pageController.jumpToPage(2);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final xFile = await _imagePicker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (xFile != null && mounted) {
      setState(() => _capturedPhotos[_activeScanStudent] = xFile);
    }
  }

  String _normaliseAnswer(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(r'\frac', '')
        .replaceAll('{', '')
        .replaceAll('}', '')
        .replaceAll(r'$', '')
        .replaceAll(r'\\', '')
        .trim();
  }

  void _editFlagged(Map<String, dynamic> q) {
    final qNum = (q['question_number'] as num?)?.toInt() ?? 0;
    final controller = TextEditingController(
        text: (q['student_answer_latex'] as String?) ?? '');
    showModalBottomSheet(
      context: context,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      isScrollControlled: true,
      builder: (ctx) {
        final insets = MediaQuery.of(ctx).viewInsets;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + insets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Q$qNum',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              _LatexText(
                (q['original_equation_latex'] as String?) ?? '',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              const Text('Correct answer:',
                  style: TextStyle(color: _muted, fontSize: 11)),
              _LatexText(
                (q['correct_answer_latex'] as String?) ?? '',
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.white),
              ),
              const SizedBox(height: 14),
              const Text("Student wrote (correct OCR if wrong):",
                  style: TextStyle(color: _muted, fontSize: 11)),
              const SizedBox(height: 4),
              TextField(
                controller: controller,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Type what the student actually wrote',
                  hintStyle: const TextStyle(color: _muted),
                  filled: true,
                  fillColor: _panelLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _FlowPrimaryBtn(
                label: 'Save',
                onTap: () {
                  final newAnswer = controller.text.trim();
                  final correct = (q['correct_answer_latex'] as String?) ?? '';
                  final wasCorrect = (q['is_correct'] as bool?) ?? false;
                  final nowCorrect = _normaliseAnswer(newAnswer) ==
                      _normaliseAnswer(correct) && newAnswer.isNotEmpty;
                  setState(() {
                    final qs =
                        _diagnosisResult?['questions'] as List<dynamic>?;
                    if (qs != null) {
                      for (final item in qs) {
                        if ((item['question_number'] as num?)?.toInt() == qNum) {
                          item['student_answer_latex'] = newAnswer;
                          item['is_correct'] = nowCorrect;
                          item['needs_teacher_review'] = false;
                          item['confidence'] = 1.0;
                        }
                      }
                    }
                    _edits[qNum] = _QuestionEdit(
                      newAnswer: newAnswer,
                      wasCorrect: wasCorrect,
                      nowCorrect: nowCorrect,
                    );
                  });
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _runDiagnosis() async {
    setState(() { _apiError = false; _diagnosing = true; });
    try {
      final xFile = _capturedPhotos[_activeScanStudent];
      if (xFile == null) return;
      final bytes = await xFile.readAsBytes();
      final uri = Uri.parse('${AppEnvironment.current.backendUrl}/analyze-homework/');
      final request = http.MultipartRequest('POST', uri)
        ..fields['student_id'] = _activeScanStudent
        ..fields['student_name'] = _activeScanStudentName
        ..fields['class_id'] = _selectedClass
        ..fields['assessment_id'] = _assessmentId
        ..fields['assessment_name'] = _nameController.text.trim().isEmpty
            ? 'Untitled Assessment'
            : _nameController.text.trim()
        ..fields['owner_uid'] = FirebaseAuth.instance.currentUser?.uid ?? 'demo_uid'
        ..files.add(http.MultipartFile.fromBytes(
            'student_photos', bytes, filename: 'scan.jpg'));
      if (_schemeAPhoto != null) {
        final schemeBytes = await _schemeAPhoto!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
            'answer_scheme', schemeBytes, filename: 'answer_scheme.jpg'));
      }
      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      if (mounted) {
        setState(() => _diagnosisResult = jsonDecode(body) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[Diagnosis] $e');
      if (mounted) setState(() => _apiError = true);
    } finally {
      if (mounted) setState(() => _diagnosing = false);
    }
  }

  Future<void> _runBatchDiagnosis() async {
    setState(() { _apiError = false; _diagnosing = true; _diagnosisByStudent.clear(); });
    try {
      final students = _classStudents[_selectedClass] ?? [];
      for (final studentId in _scanQueue) {
        final xFile = _capturedPhotos[studentId];
        if (xFile == null) continue;
        String studentName = studentId;
        for (final (id, name) in students) {
          if (id == studentId) { studentName = name; break; }
        }
        final bytes = await xFile.readAsBytes();
        final uri = Uri.parse('${AppEnvironment.current.backendUrl}/analyze-homework/');
        final request = http.MultipartRequest('POST', uri)
          ..fields['student_id'] = studentId
          ..fields['student_name'] = studentName
          ..fields['class_id'] = _selectedClass
          ..fields['assessment_id'] = _assessmentId
          ..fields['assessment_name'] = _nameController.text.trim().isEmpty
              ? 'Untitled Assessment' : _nameController.text.trim()
          ..fields['owner_uid'] = FirebaseAuth.instance.currentUser?.uid ?? 'demo_uid'
          ..files.add(http.MultipartFile.fromBytes('student_photos', bytes, filename: 'scan.jpg'));
        if (_schemeAPhoto != null) {
          final schemeBytes = await _schemeAPhoto!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('answer_scheme', schemeBytes, filename: 'answer_scheme.jpg'));
        }
        final streamed = await request.send();
        final body = await streamed.stream.bytesToString();
        if (mounted) {
          setState(() => _diagnosisByStudent[studentId] = jsonDecode(body) as Map<String, dynamic>);
        }
      }
    } catch (e) {
      debugPrint('[BatchDiagnosis] $e');
      if (mounted) setState(() => _apiError = true);
    } finally {
      if (mounted) setState(() => _diagnosing = false);
    }
  }

  Future<void> _saveAndFinish() async {
    setState(() => _saving = true);
    try {
      final diagnosticId =
          _diagnosisResult?['diagnostic_result_id'] as String?;
      if (diagnosticId != null && _edits.isNotEmpty) {
        final firestore = FirebaseFirestore.instance;
        final qs =
            (_diagnosisResult?['questions'] as List<dynamic>?) ?? [];
        final newCorrectCount =
            qs.where((q) => q['is_correct'] == true).length;
        await firestore
            .collection('diagnostic_results')
            .doc(diagnosticId)
            .update({
          'correctCount': newCorrectCount,
          'needsTeacherReview':
              qs.any((q) => q['needs_teacher_review'] == true),
        });
        for (final entry in _edits.entries) {
          final qNum = entry.key;
          final edit = entry.value;
          final query = await firestore
              .collection('mistake_book')
              .where('assessmentId', isEqualTo: _assessmentId)
              .where('studentId', isEqualTo: _activeScanStudent)
              .where('questionNumber', isEqualTo: qNum)
              .get();
          for (final doc in query.docs) {
            if (edit.nowCorrect) {
              await doc.reference.delete();
            } else {
              await doc.reference.update({
                'studentAnswerLatex': edit.newAnswer,
                'needsTeacherReview': false,
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[SaveResult] $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    final savedName = _activeScanStudentName;
    final hasMore = _scanIndex + 1 < _scanQueue.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hasMore
            ? 'Saved $savedName · next student'
            : 'Saved $savedName · all ${_scanQueue.length} done'),
        backgroundColor: _cyan.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _advanceAfterStudent();
  }

  void _saveAllAndFinish() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved all ${_scanQueue.length} student${_scanQueue.length == 1 ? '' : 's'}'),
        backgroundColor: _cyan.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
      _pageController.previousPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _header(String title, String sub, {Widget? badge}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(children: [
        GestureDetector(
          onTap: _back,
          child: Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white10),
            ),
            child: const Icon(Icons.arrow_back_ios_new, size: 14, color: _muted),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            Text(sub, style: const TextStyle(color: _muted, fontSize: 10)),
          ],
        )),
        ?badge,
      ]),
    );
  }

  Widget _stepDots() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(4, (i) {
          final Color c = i < _step
              ? _cyan.withValues(alpha: .4)
              : i == _step
                  ? _cyan
                  : Colors.white12;
          return Container(
            width: 20, height: 3,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration:
                BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildSetup(),
            _buildScheme(),
            _buildScan(),
            _buildValidation(),
          ],
        ),
      ),
    );
  }

  // Screen 1 – Assessment Setup
  Widget _buildSetup() {
    return Column(children: [
      _header('New Assessment', 'Step 1 of 4 – Setup',
          badge: _FlowChip('Setup', _cyan)),
      _stepDots(),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const _FlowLabel('Select Class'),
          Row(
            children: _classStudents.keys.toList().map((c) {
              final sel = c == _selectedClass;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _selectedClass = c;
                    _selectedStudents.clear();
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? _cyan.withValues(alpha: .18) : _panelLight,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: sel ? _cyan : Colors.transparent),
                    ),
                    child: Center(child: Text(c,
                        style: TextStyle(
                            color: sel ? _cyan : Colors.white,
                            fontWeight: FontWeight.w700))),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const _FlowLabel('Select Students'),
          _GlassPanel(
            padding: const EdgeInsets.all(10),
            child: Column(children: [
              for (final (initials, name) in _classStudents[_selectedClass] ?? <(String, String)>[])
                _StudentSelectRow(
                  initials: initials,
                  name: name,
                  selected: _selectedStudents.contains(name),
                  onToggle: () => setState(() {
                    _selectedStudents.contains(name)
                        ? _selectedStudents.remove(name)
                        : _selectedStudents.add(name);
                  }),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${_selectedStudents.length} selected · tap to toggle',
                    style: const TextStyle(color: _cyan, fontSize: 11),
                    textAlign: TextAlign.center),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          const _FlowLabel('Assessment Name'),
          _GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'e.g. Math Quiz – Chap 4',
                hintStyle: TextStyle(color: _muted),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _FlowPrimaryBtn(label: 'Next – Answer Scheme', onTap: _next),
        ],
      )),
    ]);
  }

  Future<void> _pickSchemeFile(
      {required bool isQuestion, required ImageSource source}) async {
    final xFile =
        await _imagePicker.pickImage(source: source, imageQuality: 85, maxWidth: 1920);
    if (xFile != null && mounted) {
      setState(() {
        if (isQuestion) {
          _schemeQPhoto = xFile;
        } else {
          _schemeAPhoto = xFile;
        }
        _schemeExtracted = false;
        _extractedQA = [];
      });
    }
  }

  Future<void> _extractScheme() async {
    setState(() { _schemeExtracting = true; _schemeError = false; });
    try {
      final qpBytes = await _schemeQPhoto!.readAsBytes();
      final asBytes = await _schemeAPhoto!.readAsBytes();
      final uri = Uri.parse(
          '${AppEnvironment.current.backendUrl}/extract-scheme/');
      final request = http.MultipartRequest('POST', uri)
        ..files.add(http.MultipartFile.fromBytes(
            'question_paper', qpBytes, filename: 'question_paper.jpg'))
        ..files.add(http.MultipartFile.fromBytes(
            'answer_scheme', asBytes, filename: 'answer_scheme.jpg'));
      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = (data['questions'] as List<dynamic>);
      if (mounted) {
        setState(() {
          _schemeExtracting = false;
          _schemeExtracted = true;
          _extractedQA = [
            for (final item in list)
              {
                'q':       item['q'].toString(),
                'question': item['question'].toString(),
                'answer':  item['answer'].toString(),
                'marks':   item['marks'].toString(),
                'steps':   item['steps'].toString(),
              }
          ];
        });
      }
    } catch (e) {
      debugPrint('[ExtractScheme] $e');
      if (mounted) setState(() { _schemeExtracting = false; _schemeError = true; });
    }
  }

  void _editQARow(int index) {
    final entry = _extractedQA[index];
    final qCtrl = TextEditingController(text: entry['question']);
    final aCtrl = TextEditingController(text: entry['answer']);
    showModalBottomSheet(
      context: context,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, _) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(entry['q']!,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 14),
            TextField(
              controller: qCtrl,
              maxLines: 3,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Question text',
                labelStyle: const TextStyle(color: _muted),
                filled: true, fillColor: _panelLight,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: aCtrl,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Correct answer',
                labelStyle: const TextStyle(color: _muted),
                filled: true, fillColor: _panelLight,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity, height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: _cyan, foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                onPressed: () {
                  setState(() {
                    _extractedQA[index] = {
                      'q': entry['q']!,
                      'question': qCtrl.text,
                      'answer': aCtrl.text,
                      'marks': entry['marks']!,
                    };
                  });
                  Navigator.pop(context);
                },
                child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _addManualQuestion() {
    setState(() {
      _manualQControllers = [..._manualQControllers, TextEditingController()];
      _manualMarksControllers = [..._manualMarksControllers, TextEditingController()];
      _manualStepsControllers = [..._manualStepsControllers, TextEditingController()];
      _manualAnsControllers = [..._manualAnsControllers, TextEditingController()];
    });
  }

  void _removeManualQuestion(int i) {
    _manualQControllers[i].dispose();
    _manualMarksControllers[i].dispose();
    _manualStepsControllers[i].dispose();
    _manualAnsControllers[i].dispose();
    setState(() {
      _manualQControllers = List.from(_manualQControllers)..removeAt(i);
      _manualMarksControllers = List.from(_manualMarksControllers)..removeAt(i);
      _manualStepsControllers = List.from(_manualStepsControllers)..removeAt(i);
      _manualAnsControllers = List.from(_manualAnsControllers)..removeAt(i);
    });
  }

  // Screen 2 – Answer Scheme
  Widget _buildScheme() {
    final isManual = _schemeMethod == 'manual';
    final bothCaptured = _schemeQPhoto != null && _schemeAPhoto != null;
    return Column(children: [
      _header('Answer Scheme', 'Math Quiz – Chap 4',
          badge: _FlowChip('Step 2', _cyan)),
      _stepDots(),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // ── Method toggle ─────────────────────────────────────
          Row(children: [
            Expanded(child: _SchemeMethodCard(
              icon: Icons.document_scanner_outlined,
              title: 'Photo / File',
              subtitle: 'Camera or gallery',
              selected: !isManual,
              onTap: () => setState(() => _schemeMethod = 'photo'),
            )),
            const SizedBox(width: 8),
            Expanded(child: _SchemeMethodCard(
              icon: Icons.edit_note_outlined,
              title: 'Manual Key-in',
              subtitle: 'Type Q&A directly',
              selected: isManual,
              onTap: () => setState(() => _schemeMethod = 'manual'),
            )),
          ]),
          const SizedBox(height: 14),

          if (!isManual) ...[
            // ── SECTION 1 – Question Paper ─────────────────────
            _SchemeCaptureSection(
              title: 'Question Paper',
              subtitle: 'Upload or photograph the test question sheet',
              icon: Icons.quiz_outlined,
              capturedFile: _schemeQPhoto,
              onCamera: () => _pickSchemeFile(isQuestion: true,  source: ImageSource.camera),
              onUpload: () => _pickSchemeFile(isQuestion: true,  source: ImageSource.gallery),
            ),
            const SizedBox(height: 10),

            // ── SECTION 2 – Answer Scheme ──────────────────────
            _SchemeCaptureSection(
              title: 'Answer Scheme',
              subtitle: 'Upload or photograph the marking scheme',
              icon: Icons.fact_check_outlined,
              capturedFile: _schemeAPhoto,
              onCamera: () => _pickSchemeFile(isQuestion: false, source: ImageSource.camera),
              onUpload: () => _pickSchemeFile(isQuestion: false, source: ImageSource.gallery),
            ),
            const SizedBox(height: 14),

            // ── Extract button + error state ───────────────────
            if (bothCaptured && !_schemeExtracted) ...[
              if (_schemeError)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: _orange.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _orange.withValues(alpha: .3)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.warning_amber_outlined, color: _orange, size: 15),
                    const SizedBox(width: 8),
                    const Expanded(child: Text(
                      'Extraction failed — check backend connection and retry.',
                      style: TextStyle(color: _orange, fontSize: 11),
                    )),
                  ]),
                ),
              _FlowPrimaryBtn(
                label: _schemeExtracting
                    ? 'Extracting Q&A...'
                    : _schemeError ? 'Retry Extraction' : 'Extract Q&A with Gemini',
                onTap: _schemeExtracting ? null : _extractScheme,
              ),
            ],

            // ── Extracted Q&A list ─────────────────────────────
            if (_schemeExtracted) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _SectionTitle('Extracted Q&A'),
                  Text('tap row to edit',
                      style: TextStyle(color: _muted, fontSize: 10)),
                ],
              ),
              const SizedBox(height: 8),
              _GlassPanel(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(children: [
                  for (int i = 0; i < _extractedQA.length; i++)
                    _ExtractedQARow(
                      entry: _extractedQA[i],
                      onEdit: () => _editQARow(i),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              _FlowPrimaryBtn(label: 'Confirm Scheme', onTap: _next),
            ],

            if (!bothCaptured && !_schemeExtracted)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Capture both documents above to continue',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ),

          ] else ...[
            // ── MANUAL – Section 1: Questions ──────────────────
            _GlassPanel(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _SectionTitle('Questions'),
                    GestureDetector(
                      onTap: _addManualQuestion,
                      child: Row(children: const [
                        Icon(Icons.add_circle_outline, color: _cyan, size: 14),
                        SizedBox(width: 4),
                        Text('Add Question',
                            style: TextStyle(color: _cyan, fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (int i = 0; i < _manualQControllers.length; i++)
                  _ManualQRow(
                    index: i,
                    controller: _manualQControllers[i],
                    canRemove: _manualQControllers.length > 1,
                    onRemove: () => _removeManualQuestion(i),
                  ),
              ]),
            ),
            const SizedBox(height: 10),

            // ── MANUAL – Section 2: Answers ────────────────────
            _GlassPanel(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _SectionTitle('Answers'),
                const SizedBox(height: 2),
                const Text('Per question: marks · calculation steps · final answer',
                    style: TextStyle(color: _muted, fontSize: 10)),
                const SizedBox(height: 10),
                for (int i = 0; i < _manualAnsControllers.length; i++)
                  _ManualARow(
                    index: i,
                    marksCtrl:  _manualMarksControllers[i],
                    stepsCtrl:  _manualStepsControllers[i],
                    answerCtrl: _manualAnsControllers[i],
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            _FlowPrimaryBtn(label: 'Confirm Scheme', onTap: _next),
          ],
        ],
      )),
    ]);
  }

  // Screen 3 – Scan Student Work
  Widget _buildScan() {
    final selectedList = (_classStudents[_selectedClass] ?? [])
        .where((s) => _selectedStudents.contains(s.$2))
        .toList();
    final studentCount = selectedList.length;
    return Column(children: [
      _header('Scan Student Work',
          'Student ${_scanIndex + 1} of $studentCount – $_activeScanStudentName',
          badge: _FlowChip('Step 3', _cyan)),
      _stepDots(),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: _cyan.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _cyan.withValues(alpha: .2)),
            ),
            child: Row(children: const [
              Icon(Icons.info_outline, color: _cyan, size: 15),
              SizedBox(width: 8),
              Expanded(child: Text(
                'Photo stored locally – AI evaluation starts after all scans complete',
                style: TextStyle(color: _cyan, fontSize: 11),
              )),
            ]),
          ),
          _capturedPhotos[_activeScanStudent] != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(_capturedPhotos[_activeScanStudent]!.path),
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                )
              : Container(
                  height: 130,
                  decoration: BoxDecoration(
                    color: _panelLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.document_scanner_outlined, color: _muted, size: 36),
                      SizedBox(height: 8),
                      Text('No photo yet – tap Take or Upload',
                          style: TextStyle(color: _muted, fontSize: 12)),
                    ],
                  ),
                ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _FlowOutlineBtn(
                icon: Icons.camera_alt_outlined,
                label: 'Take Photo',
                onTap: () => _pickImage(ImageSource.camera))),
            const SizedBox(width: 8),
            Expanded(child: _FlowOutlineBtn(
                icon: Icons.upload_file_outlined,
                label: 'Upload File',
                onTap: () => _pickImage(ImageSource.gallery))),
          ]),
          const SizedBox(height: 14),
          _GlassPanel(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionTitle('Pending Scans'),
                const SizedBox(height: 6),
                for (final (id, name) in selectedList)
                  _PendingScanRow(
                    name: name,
                    isCurrent: id == _activeScanStudent,
                    isDone: _scannedStudents.contains(id) || _capturedPhotos[id] != null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_apiError)
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: _orange.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _orange.withValues(alpha: .3)),
              ),
              child: Row(children: [
                const Icon(Icons.warning_amber_outlined, color: _orange, size: 16),
                const SizedBox(width: 8),
                const Expanded(child: Text(
                  'Could not reach backend. Check connection and try again.',
                  style: TextStyle(color: _orange, fontSize: 11),
                )),
                GestureDetector(
                  onTap: () async {
                    await _runDiagnosis();
                    if (mounted && _diagnosisResult != null) _next();
                  },
                  child: const Text('Retry',
                      style: TextStyle(color: _cyan, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
          if (!_batchPhotosReady && _scanIndex + 1 < _scanQueue.length)
            _FlowPrimaryBtn(
                label: 'Save Photo – Next Student',
                onTap: _capturedPhotos[_activeScanStudent] != null
                    ? _skipToNextStudent
                    : null)
          else if (_diagnosing)
            _FlowPrimaryBtn(label: 'Sending to AI...', onTap: null)
          else if (!_batchPhotosReady)
            _FlowPrimaryBtn(
                label: 'Confirm and Evaluate',
                onTap: _capturedPhotos[_activeScanStudent] != null
                    ? () async {
                        _batchPhotosReady = true;
                        if (_scanQueue.length > 1) {
                          await _runBatchDiagnosis();
                          if (mounted && _diagnosisByStudent.isNotEmpty) _next();
                        } else {
                          setState(() {
                            _diagnosisResult = null;
                            _edits.clear();
                            _apiError = false;
                          });
                          await _runDiagnosis();
                          if (mounted && _diagnosisResult != null) _next();
                        }
                      }
                    : null),
        ],
      )),
    ]);
  }

  // Screen 4 – Handwriting Validation
  Widget _buildValidation() {
    // ── Batch combined view ──────────────────────────────────────────────────
    if (_diagnosisByStudent.isNotEmpty) {
      final allStudents = _classStudents[_selectedClass] ?? [];
      String nameFor(String id) {
        for (final (sid, sname) in allStudents) {
          if (sid == id) return sname;
        }
        return id;
      }

      final totalFlags = _diagnosisByStudent.values.fold<int>(0, (acc, r) {
        final qs = (r['questions'] as List<dynamic>?) ?? [];
        return acc + qs.where((q) =>
            ((q['confidence'] as num?)?.toDouble() ?? 1.0) < 0.75 ||
            (q['needs_teacher_review'] as bool? ?? false)).length;
      });

      return Column(children: [
        _header('Handwriting Check',
            '${_scanQueue.length} students · $totalFlags flag${totalFlags == 1 ? '' : 's'}',
            badge: totalFlags > 0
                ? _FlowChip('⚠ $totalFlags Flag${totalFlags == 1 ? '' : 's'}', _orange)
                : _FlowChip('✓ All Clear', _green)),
        _stepDots(),
        Expanded(child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            for (final studentId in _scanQueue) ...[
              if (_diagnosisByStudent.containsKey(studentId)) ...[
                () {
                  final r = _diagnosisByStudent[studentId]!;
                  final conf = (r['overall_confidence'] as num?)?.toDouble() ?? 0.0;
                  final qs = (r['questions'] as List<dynamic>?) ?? [];
                  final flagged = qs.where((q) =>
                      ((q['confidence'] as num?)?.toDouble() ?? 1.0) < 0.75 ||
                      (q['needs_teacher_review'] as bool? ?? false)).toList();
                  final fc = flagged.length;
                  return _GlassPanel(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(nameFor(studentId),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        fc > 0
                            ? _FlowChip('⚠ $fc Flag${fc == 1 ? '' : 's'}', _orange)
                            : const _FlowChip('✓ Clear', _green),
                      ]),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: conf,
                          minHeight: 6,
                          backgroundColor: Colors.white.withValues(alpha: .08),
                          valueColor: AlwaysStoppedAnimation(conf >= 0.85 ? _cyan : _orange),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('${qs.length - fc}/${qs.length} clear',
                            style: const TextStyle(color: _muted, fontSize: 10)),
                        Text('${(conf * 100).round()}%',
                            style: TextStyle(
                                color: conf >= 0.85 ? _cyan : _orange,
                                fontSize: 10, fontWeight: FontWeight.w700)),
                      ]),
                      if (fc > 0) ...[
                        const SizedBox(height: 8),
                        for (final q in flagged)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(Icons.flag, color: _orange, size: 13),
                              ),
                              const SizedBox(width: 6),
                              Expanded(child: _LatexText(
                                'Q${q['question_number'] ?? '?'}: '
                                '${((q['student_answer_latex'] as String?)?.isEmpty ?? true) ? '(blank)' : q['student_answer_latex']}'
                                ' → ${(q['correct_answer_latex'] as String?) ?? '?'}',
                                style: const TextStyle(fontSize: 11, color: _muted),
                              )),
                            ]),
                          ),
                      ],
                    ]),
                  );
                }(),
                const SizedBox(height: 12),
              ],
            ],
            _FlowPrimaryBtn(
              label: 'Confirm & Save All',
              onTap: _saveAllAndFinish,
            ),
          ],
        )),
      ]);
    }

    // ── Single student view ──────────────────────────────────────────────────
    final result = _diagnosisResult;
    final confidence = (result?['overall_confidence'] as num?)?.toDouble() ?? 0.0;
    final questions = (result?['questions'] as List<dynamic>?) ?? [];
    final flagged = questions.where((q) =>
        ((q['confidence'] as num?)?.toDouble() ?? 1.0) < 0.75 ||
        (q['needs_teacher_review'] as bool? ?? false)).toList();
    final flagCount = flagged.length;
    final studentName = _activeScanStudentName;
    final confirmed = questions.length - flagCount;

    return Column(children: [
      _header('Handwriting Check',
          '$studentName · $flagCount flag${flagCount == 1 ? '' : 's'}',
          badge: flagCount > 0
              ? _FlowChip('⚠ $flagCount Flag${flagCount == 1 ? '' : 's'}', _orange)
              : _FlowChip('✓ All Clear', _green)),
      _stepDots(),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _GlassPanel(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _SectionTitle('Gemini Confidence'),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: confidence,
                  minHeight: 7,
                  backgroundColor: Colors.white.withValues(alpha: .08),
                  valueColor: AlwaysStoppedAnimation(
                      confidence >= 0.85 ? _cyan : _orange),
                ),
              ),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('$confirmed of ${questions.length} questions clear',
                    style: const TextStyle(color: _muted, fontSize: 10)),
                Text('${(confidence * 100).round()}%',
                    style: TextStyle(
                        color: confidence >= 0.85 ? _cyan : _orange,
                        fontSize: 10, fontWeight: FontWeight.w700)),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          if (flagCount == 0)
            _GlassPanel(
              padding: const EdgeInsets.all(16),
              child: Column(children: const [
                Icon(Icons.check_circle_outline, color: _green, size: 36),
                SizedBox(height: 8),
                Text('No flagged questions',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('Gemini is confident in all answers.',
                    style: TextStyle(color: _muted, fontSize: 12)),
              ]),
            )
          else ...[
            const _SectionTitle('Flagged – tap to edit'),
            const SizedBox(height: 8),
            for (final q in flagged)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () => _editFlagged(q as Map<String, dynamic>),
                  child: _GlassPanel(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.flag, color: _orange, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _LatexText(
                          'Q${q['question_number'] ?? '?'}: '
                          '${(q['original_equation_latex'] as String?) ?? ''}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        _LatexText(
                          'Student: ${((q['student_answer_latex'] as String?)?.isEmpty ?? true) ? '(blank)' : q['student_answer_latex']}',
                          style: const TextStyle(fontSize: 12, color: _muted),
                        ),
                        _LatexText(
                          'Correct: ${(q['correct_answer_latex'] as String?) ?? '?'}',
                          style: const TextStyle(fontSize: 12, color: _muted),
                        ),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(
                            '${(((q['confidence'] as num?)?.toDouble() ?? 0) * 100).round()}%',
                            style: const TextStyle(fontSize: 12, color: _orange)),
                        const Icon(Icons.edit, color: _muted, size: 14),
                      ]),
                    ]),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 16),
          _FlowPrimaryBtn(
            label: _saving ? 'Saving...' : 'Confirm & Evaluate',
            onTap: _saving ? null : _saveAndFinish,
          ),
        ],
      )),
    ]);
  }

}

// ─── Assessment Flow Shared Widgets ─────────────────────────────────────────

class _FlowChip extends StatelessWidget {
  const _FlowChip(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}

class _FlowLabel extends StatelessWidget {
  const _FlowLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text.toUpperCase(),
          style: const TextStyle(
              color: _muted, fontSize: 9, letterSpacing: 0.5)),
    );
  }
}

class _FlowPrimaryBtn extends StatelessWidget {
  const _FlowPrimaryBtn({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1.0,
      child: SizedBox(
      height: 50,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: _cyan,
          foregroundColor: Colors.black,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14)),
      ),
    ));
  }
}

class _FlowOutlineBtn extends StatelessWidget {
  const _FlowOutlineBtn(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: _cyan,
          side: BorderSide(color: _cyan.withValues(alpha: .5)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}

class _StudentSelectRow extends StatelessWidget {
  const _StudentSelectRow({
    required this.initials,
    required this.name,
    required this.selected,
    required this.onToggle,
  });
  final String initials;
  final String name;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 18, height: 18,
            decoration: BoxDecoration(
              color: selected ? _cyan : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
              border:
                  Border.all(color: selected ? _cyan : Colors.white30),
            ),
            child: selected
                ? const Icon(Icons.check, size: 12, color: Colors.black)
                : null,
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 14,
            backgroundColor: _cyan.withValues(alpha: .14),
            child: Text(initials,
                style: const TextStyle(
                    color: _cyan, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Text(name, style: const TextStyle(fontSize: 12)),
        ]),
      ),
    );
  }
}

class _SchemeMethodCard extends StatelessWidget {
  const _SchemeMethodCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? _cyan.withValues(alpha: .09) : _panel,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: selected ? _cyan : Colors.white12),
        ),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: selected
                  ? _cyan.withValues(alpha: .18)
                  : _panelLight,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon,
                color: selected ? _cyan : _muted, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      color: selected ? _cyan : Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
              Text(subtitle,
                  style: const TextStyle(
                      color: _muted, fontSize: 10)),
            ],
          )),
          Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_off,
            color: selected ? _cyan : Colors.white24,
            size: 18,
          ),
        ]),
      ),
    );
  }
}

// ── Step 2 helper widgets ──────────────────────────────────────────────────

class _SchemeCaptureSection extends StatelessWidget {
  const _SchemeCaptureSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.capturedFile,
    required this.onCamera,
    required this.onUpload,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final XFile? capturedFile;
  final VoidCallback onCamera;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _panelLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: capturedFile != null ? _cyan.withValues(alpha: .35) : Colors.white12,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(children: [
            Icon(icon, color: capturedFile != null ? _cyan : _muted, size: 16),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      color: capturedFile != null ? _cyan : Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
              Text(subtitle,
                  style: const TextStyle(color: _muted, fontSize: 10)),
            ]),
            if (capturedFile != null) ...[
              const Spacer(),
              const Icon(Icons.check_circle_outline, color: _cyan, size: 16),
            ],
          ]),
        ),
        if (capturedFile != null)
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(11)),
            child: Image.file(
              File(capturedFile!.path),
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(children: [
              Expanded(
                child: _OutlineIconBtn(
                    icon: Icons.camera_alt_outlined,
                    label: 'Take Photo',
                    onTap: onCamera),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OutlineIconBtn(
                    icon: Icons.upload_file_outlined,
                    label: 'Upload File',
                    onTap: onUpload),
              ),
            ]),
          ),
        if (capturedFile != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(children: [
              Expanded(
                child: _OutlineIconBtn(
                    icon: Icons.replay,
                    label: 'Retake',
                    onTap: onCamera),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OutlineIconBtn(
                    icon: Icons.upload_file_outlined,
                    label: 'Replace',
                    onTap: onUpload),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _OutlineIconBtn extends StatelessWidget {
  const _OutlineIconBtn({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .04),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 14, color: _muted),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
        ]),
      ),
    );
  }
}

class _ExtractedQARow extends StatelessWidget {
  const _ExtractedQARow({required this.entry, required this.onEdit});
  final Map<String, String> entry;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onEdit,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .04),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: _cyan.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(entry['q'] ?? '',
                style: const TextStyle(
                    color: _cyan, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(entry['question'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.white70)),
              const SizedBox(height: 2),
              Text('Answer: ${entry['answer'] ?? ''} · ${entry['marks'] ?? '?'} marks',
                  style: const TextStyle(color: _muted, fontSize: 10)),
            ]),
          ),
          const Icon(Icons.edit_outlined, color: _muted, size: 14),
        ]),
      ),
    );
  }
}

class _ManualQRow extends StatelessWidget {
  const _ManualQRow({
    required this.index,
    required this.controller,
    required this.canRemove,
    required this.onRemove,
  });
  final int index;
  final TextEditingController controller;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 28, height: 36,
          alignment: Alignment.center,
          child: Text('Q${index + 1}',
              style: const TextStyle(
                  color: _cyan, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: TextField(
            controller: controller,
            maxLines: 2,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Enter question text or equation…',
              hintStyle: const TextStyle(color: _muted, fontSize: 11),
              filled: true, fillColor: _panel,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none),
            ),
          ),
        ),
        if (canRemove)
          GestureDetector(
            onTap: onRemove,
            child: const Padding(
              padding: EdgeInsets.only(left: 6, top: 8),
              child: Icon(Icons.remove_circle_outline, color: _muted, size: 18),
            ),
          ),
      ]),
    );
  }
}

class _ManualARow extends StatelessWidget {
  const _ManualARow({
    required this.index,
    required this.marksCtrl,
    required this.stepsCtrl,
    required this.answerCtrl,
  });
  final int index;
  final TextEditingController marksCtrl;
  final TextEditingController stepsCtrl;
  final TextEditingController answerCtrl;

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 11),
    filled: true, fillColor: _panel,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .03),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Q${index + 1}',
            style: const TextStyle(
                color: _cyan, fontSize: 11, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Row(children: [
          SizedBox(
            width: 72,
            child: TextField(
              controller: marksCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 12),
              decoration: _dec('Marks'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: answerCtrl,
              style: const TextStyle(fontSize: 12),
              decoration: _dec('Final answer'),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        TextField(
          controller: stepsCtrl,
          maxLines: 2,
          style: const TextStyle(fontSize: 12),
          decoration: _dec('Calculation steps (e.g. Step 1: ¾ ÷ 2 = ⅜)'),
        ),
      ]),
    );
  }
}


class _PendingScanRow extends StatelessWidget {
  const _PendingScanRow({
    required this.name,
    this.isCurrent = false,
    this.isDone = false,
  });
  final String name;
  final bool isCurrent;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;
    if (isDone) {
      label = '✓ Done';
      color = _green;
    } else if (isCurrent) {
      label = 'Current';
      color = _cyan;
    } else {
      label = 'Pending';
      color = _muted;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(fontSize: 11)),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}



class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.icon,
    required this.label,
    this.active = false,
    this.onComplete = false,
  });
  final IconData icon;
  final String label;
  final bool active;
  final bool onComplete;

  @override
  Widget build(BuildContext context) {
    final labelColor = active ? _cyan : _muted;
    final tagText =
        active ? 'Active' : onComplete ? 'On complete' : 'Next';
    final tagColor = active ? _cyan : _muted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Icon(icon, color: labelColor, size: 16),
        const SizedBox(width: 10),
        Expanded(child: Text(label,
            style: TextStyle(fontSize: 12, color: labelColor))),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: tagColor.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(tagText,
              style: TextStyle(
                  color: tagColor,
                  fontSize: 9,
                  fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}


// ─── Worksheet Flow ──────────────────────────────────────────────────────────

class WorksheetFlow extends StatefulWidget {
  const WorksheetFlow({super.key});
  @override
  State<WorksheetFlow> createState() => _WorksheetFlowState();
}

class _WorksheetFlowState extends State<WorksheetFlow> {
  final _pageController = PageController();
  int _step = 0;

  String _selectedClass = '';
  Map<String, List<(String, String)>> _classStudents = {};
  Map<String, String> _studentThemes = {};
  final Set<String> _selectedStudentIds = {};
  final _topicController = TextEditingController();
  int _selectedTierIndex = 1;

  // Generation step state
  String? _generateError;
  List<Map<String, dynamic>> _generatedQuestions = [];

  String get _resolvedTheme {
    final themes = _selectedStudentIds
        .map((id) => _studentThemes[id] ?? '')
        .where((t) => t.isNotEmpty)
        .toSet();
    return themes.isEmpty ? 'General' : themes.join(' & ');
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final map = await _loadClassStudentMap(uid);
    final snap = await FirebaseFirestore.instance
        .collection('students')
        .where('ownerUid', isEqualTo: uid)
        .get();
    if (!mounted) return;
    final themes = <String, String>{};
    for (final d in snap.docs) {
      final sid = (d['studentId'] as String?) ?? '';
      if (sid.isNotEmpty) themes[sid] = (d['theme'] as String?) ?? '';
    }
    setState(() {
      _classStudents = map;
      _studentThemes = themes;
      if (_selectedClass.isEmpty && map.isNotEmpty) _selectedClass = map.keys.first;
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<String> get _selectedStudentNames {
    final roster = _classStudents[_selectedClass] ?? [];
    return [
      for (final (id, name) in roster)
        if (_selectedStudentIds.contains(id)) name,
    ];
  }

  Future<void> _runGenerate() async {
    setState(() {
      _generateError = null;
      _generatedQuestions = [];
    });
    try {
      final uri = Uri.parse(
          '${AppEnvironment.current.backendUrl}/generate-worksheet/');
      final request = http.MultipartRequest('POST', uri)
        ..fields['student_ids'] = _selectedStudentIds.join(',')
        ..fields['student_names'] = _selectedStudentNames.join(',')
        ..fields['class_id'] = _selectedClass
        ..fields['owner_uid'] =
            FirebaseAuth.instance.currentUser?.uid ?? 'demo_uid'
        ..fields['topic'] = _topicController.text.trim()
        ..fields['theme'] = _resolvedTheme
        ..fields['difficulty'] = _difficultyTiers[_selectedTierIndex].$1;
      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      if (streamed.statusCode != 200) {
        throw Exception('HTTP ${streamed.statusCode}: $body');
      }
      final data = jsonDecode(body) as Map<String, dynamic>;
      final qs = (data['questions'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      if (mounted) {
        setState(() => _generatedQuestions = qs);
        if (_step < 4) _advance();
      }
    } catch (e) {
      debugPrint('[GenerateWorksheet] $e');
      if (mounted) {
        setState(() => _generateError = e.toString());
      }
    }
  }

  void _advance() {
    if (_step < 4) {
      setState(() => _step++);
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _next() {
    if (_step == 0) {
      if (_selectedStudentIds.isEmpty) return;
      _advance();
      return;
    }
    if (_step == 1) {
      if (_topicController.text.trim().isEmpty) return;
      _advance();
      return;
    }
    if (_step == 2) {
      _advance();
      _runGenerate();
      return;
    }
    _advance();
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
      _pageController.previousPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _wsHeader(String title, String sub,
      {Widget? badge, bool backEnabled = true}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(children: [
        GestureDetector(
          onTap: backEnabled ? _back : null,
          child: Opacity(
            opacity: backEnabled ? 1.0 : 0.3,
            child: Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white10),
              ),
              child: const Icon(Icons.arrow_back_ios_new, size: 14, color: _muted),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            Text(sub, style: const TextStyle(color: _muted, fontSize: 10)),
          ],
        )),
        ?badge,
      ]),
    );
  }

  Widget _wsDots() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (i) {
          final Color c = i < _step
              ? _cyan.withValues(alpha: .4)
              : i == _step
                  ? _cyan
                  : Colors.white12;
          return Container(
            width: 20, height: 3,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration:
                BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildClassStudent(),
            _buildTopic(),
            _buildTier(),
            _buildGenerating(),
            _buildPreview(),
          ],
        ),
      ),
    );
  }

  // Screen 1 – Class & Student
  Widget _buildClassStudent() {
    return Column(children: [
      _wsHeader('Generate Worksheet', 'Step 1 of 4 – Class & Student',
          badge: _FlowChip('Worksheet', _cyan)),
      _wsDots(),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const _FlowLabel('Select Class'),
          Row(
            children: _classStudents.keys.toList().map((c) {
              final sel = c == _selectedClass;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedClass = c),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? _cyan.withValues(alpha: .18) : _panelLight,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: sel ? _cyan : Colors.transparent),
                    ),
                    child: Center(child: Text(c,
                        style: TextStyle(
                            color: sel ? _cyan : Colors.white,
                            fontWeight: FontWeight.w700))),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const _FlowLabel('Select Students'),
          _GlassPanel(
            padding: const EdgeInsets.all(10),
            child: Column(children: [
              for (final (initials, name) in _classStudents[_selectedClass] ?? <(String, String)>[])
                _StudentSelectRow(
                  initials: initials,
                  name: name,
                  selected: _selectedStudentIds.contains(initials),
                  onToggle: () => setState(() {
                    if (_selectedStudentIds.contains(initials)) {
                      _selectedStudentIds.remove(initials);
                    } else {
                      _selectedStudentIds.add(initials);
                    }
                  }),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                    '${_selectedStudentIds.length} selected · tap to toggle',
                    style: const TextStyle(color: _cyan, fontSize: 11),
                    textAlign: TextAlign.center),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          _FlowPrimaryBtn(
            label: 'Next – Topic',
            onTap: _selectedStudentIds.isEmpty ? null : _next,
          ),
        ],
      )),
    ]);
  }

  // Screen 2 – Topic (free text)
  Widget _buildTopic() {
    final names = _selectedStudentNames.join(', ');
    return Column(children: [
      _wsHeader('Topic', '$names · ${_selectedStudentIds.length} student'
          '${_selectedStudentIds.length == 1 ? '' : 's'}',
          badge: _FlowChip('Step 2', _cyan)),
      _wsDots(),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const _FlowLabel('Type the topic'),
          _GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              controller: _topicController,
              autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: const InputDecoration(
                hintText: 'e.g. Fractions, Long Division, Percentages',
                hintStyle: TextStyle(color: _muted),
                border: InputBorder.none,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _cyan.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _cyan.withValues(alpha: .2)),
            ),
            child: Row(children: const [
              Icon(Icons.info_outline, color: _cyan, size: 15),
              SizedBox(width: 8),
              Expanded(child: Text(
                'Gemini will reference past mistakes from the selected students '
                'on this topic if any are recorded. Otherwise it generates '
                'standard practice questions.',
                style: TextStyle(color: _cyan, fontSize: 11),
              )),
            ]),
          ),
          const SizedBox(height: 16),
          _FlowPrimaryBtn(
            label: 'Next – Interest Theme',
            onTap: _topicController.text.trim().isEmpty ? null : _next,
          ),
        ],
      )),
    ]);
  }

  // Screen 3 – Tier
  Widget _buildTier() {
    return Column(children: [
      _wsHeader('Difficulty Tier', 'Choose worksheet complexity',
          badge: _FlowChip('Step 3', _cyan)),
      _wsDots(),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          for (var i = 0; i < _difficultyTiers.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TierCard(
                label: _difficultyTiers[i].$1,
                description: _difficultyTiers[i].$2,
                color: _difficultyTiers[i].$3,
                selected: _selectedTierIndex == i,
                onTap: () => setState(() => _selectedTierIndex = i),
              ),
            ),
          const SizedBox(height: 10),
          _FlowPrimaryBtn(label: 'Generate Worksheet', onTap: _next),
        ],
      )),
    ]);
  }

  // Screen 4 – Generating
  Widget _buildGenerating() {
    final themeName = _resolvedTheme;
    final tierName = _difficultyTiers[_selectedTierIndex].$1;
    final names = _selectedStudentNames.join(', ');
    return Column(children: [
      _wsHeader('Generating...', '$names · $themeName · $tierName',
          badge: _FlowChip('Working', const Color(0xFF8B7DFF)),
          backEnabled: false),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (_generateError != null) ...[
            _GlassPanel(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                const Icon(Icons.warning_amber_outlined, color: _orange, size: 32),
                const SizedBox(height: 8),
                const Text('Worksheet generation failed',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(_generateError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted, fontSize: 11)),
              ]),
            ),
            const SizedBox(height: 12),
            _FlowPrimaryBtn(label: 'Retry', onTap: _runGenerate),
          ] else ...[
            const Center(
              child: SizedBox(
                width: 52, height: 52,
                child: CircularProgressIndicator(color: _cyan, strokeWidth: 3.5),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Gemini is writing your worksheet',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${_topicController.text.trim()} · $themeName · $tierName',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 11)),
            const SizedBox(height: 18),
            _GlassPanel(
              padding: const EdgeInsets.all(12),
              child: Column(children: const [
                _TaskRow(icon: Icons.book_outlined,
                    label: 'Reviewing mistake book', active: true),
                _TaskRow(icon: Icons.palette_outlined,
                    label: 'Applying interest theme'),
                _TaskRow(icon: Icons.tune_outlined,
                    label: 'Setting difficulty tier'),
                _TaskRow(icon: Icons.format_list_numbered_outlined,
                    label: 'Formatting 10 MCQ questions'),
                _TaskRow(icon: Icons.check_circle_outline,
                    label: 'Ready to preview', onComplete: true),
              ]),
            ),
          ],
        ],
      )),
    ]);
  }

  // Screen 5 – Preview
  Widget _buildPreview() {
    final topicName = _topicController.text.trim();
    final themeName = _resolvedTheme;
    final tierName = _difficultyTiers[_selectedTierIndex].$1;
    final tierColor = _difficultyTiers[_selectedTierIndex].$3;
    final names = _selectedStudentNames.join(', ');

    return Column(children: [
      _wsHeader('Worksheet Preview', '$names · ${_generatedQuestions.length} MCQ',
          badge: _FlowChip('Preview', _green)),
      Expanded(child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            _FlowChip(topicName, _red),
            _FlowChip(themeName, _cyan),
            _FlowChip(tierName, tierColor),
          ]),
          const SizedBox(height: 14),
          const _SectionTitle('Questions'),
          const SizedBox(height: 8),
          for (final q in _generatedQuestions)
            _WsMcqTile(question: q),
          const SizedBox(height: 16),
          _FlowPrimaryBtn(
            label: 'Download PDF',
            onTap: _downloadPdf,
          ),
          const SizedBox(height: 8),
          _FlowOutlineBtn(
            icon: Icons.refresh,
            label: 'Regenerate',
            onTap: () {
              setState(() => _step = 3);
              _pageController.jumpToPage(3);
            },
          ),
        ],
      )),
    ]);
  }

  Future<void> _downloadPdf() async {
    try {
      final topic = _topicController.text.trim();
      final theme = _resolvedTheme;
      final tier = _difficultyTiers[_selectedTierIndex].$1;
      final names = _selectedStudentNames.join(', ');
      final pdf = pw.Document();
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (ctx) => [
            pw.Text('TeachVision Remedial Worksheet',
                style: pw.TextStyle(
                    fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text('$topic · $theme · $tier',
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
            pw.SizedBox(height: 2),
            pw.Text('For: $names',
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
            pw.SizedBox(height: 18),
            for (var i = 0; i < _generatedQuestions.length; i++) ...[
              pw.Text(
                'Q${_generatedQuestions[i]['question_number'] ?? i + 1}. '
                '${_latexToPlain((_generatedQuestions[i]['question_text'] as String?) ?? '')}',
                style: pw.TextStyle(
                    fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Padding(
                padding: const pw.EdgeInsets.only(left: 14),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                        'a) ${_latexToPlain((_generatedQuestions[i]['option_a'] as String?) ?? '')}',
                        style: const pw.TextStyle(fontSize: 11)),
                    pw.Text(
                        'b) ${_latexToPlain((_generatedQuestions[i]['option_b'] as String?) ?? '')}',
                        style: const pw.TextStyle(fontSize: 11)),
                    pw.Text(
                        'c) ${_latexToPlain((_generatedQuestions[i]['option_c'] as String?) ?? '')}',
                        style: const pw.TextStyle(fontSize: 11)),
                    pw.Text(
                        'd) ${_latexToPlain((_generatedQuestions[i]['option_d'] as String?) ?? '')}',
                        style: const pw.TextStyle(fontSize: 11)),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),
            ],
          ],
        ),
      );
      final bytes = await pdf.save();
      final safeName = topic.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'worksheet_${safeName}_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
    } catch (e) {
      debugPrint('[PDF] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF failed: $e')),
        );
      }
    }
  }
}

// ─── Worksheet Flow Helper Widgets ──────────────────────────────────────────

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.label,
    required this.description,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final String description;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: .08) : _panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : Colors.white12),
        ),
        child: Row(children: [
          Container(
            width: 6, height: 72,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(12)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 15)),
                const SizedBox(height: 4),
                Text(description,
                    style: const TextStyle(color: _muted, fontSize: 11)),
              ],
            ),
          )),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? color : Colors.white24,
              size: 20,
            ),
          ),
        ]),
      ),
    );
  }
}

class _WsQuestionTile extends StatefulWidget {
  const _WsQuestionTile({required this.qNum, required this.question});
  final String qNum;
  final String question;

  @override
  State<_WsQuestionTile> createState() => _WsQuestionTileState();
}

class _WsQuestionTileState extends State<_WsQuestionTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => setState(() => _expanded = !_expanded),
        child: _GlassPanel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: _cyan.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Center(child: Text(widget.qNum,
                      style: const TextStyle(
                          color: _cyan, fontSize: 9, fontWeight: FontWeight.w700))),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(widget.question,
                    style: const TextStyle(fontSize: 12))),
                Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                    color: _muted, size: 18),
              ]),
              if (_expanded) ...[
                const SizedBox(height: 10),
                const Divider(color: Colors.white10, height: 1),
                const SizedBox(height: 8),
                Row(children: const [
                  Icon(Icons.check_circle_outline, color: _green, size: 14),
                  SizedBox(width: 6),
                  Text('Answer: 3 km',
                      style: TextStyle(
                          color: _green, fontSize: 11, fontWeight: FontWeight.w600)),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WsMcqTile extends StatelessWidget {
  const _WsMcqTile({required this.question});
  final Map<String, dynamic> question;

  @override
  Widget build(BuildContext context) {
    final qNum = question['question_number'] ?? '?';
    final qText = (question['question_text'] as String?) ?? '';
    final correct = (question['correct_option'] as String?)?.toLowerCase() ?? '';
    final options = <String, String>{
      'a': (question['option_a'] as String?) ?? '',
      'b': (question['option_b'] as String?) ?? '',
      'c': (question['option_c'] as String?) ?? '',
      'd': (question['option_d'] as String?) ?? '',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _GlassPanel(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _LatexText(
            'Q$qNum. $qText',
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white),
          ),
          const SizedBox(height: 8),
          for (final entry in options.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Container(
                  width: 22, height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: entry.key == correct
                        ? _green.withValues(alpha: .2)
                        : _panelLight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: entry.key == correct ? _green : Colors.white12,
                    ),
                  ),
                  child: Text(entry.key.toUpperCase(),
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: entry.key == correct ? _green : _muted)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LatexText(
                    entry.value,
                    style: TextStyle(
                        fontSize: 12,
                        color: entry.key == correct
                            ? _green
                            : Colors.white),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

// ─── LaTeX rendering helpers ────────────────────────────────────────────────

class _LatexText extends StatelessWidget {
  const _LatexText(this.text, {this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? const TextStyle(color: Colors.white);
    if (!text.contains(r'$') && !text.contains(r'\frac')) {
      return Text(text, style: base);
    }
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\$([^$]+)\$');
    int last = 0;
    for (final m in regex.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(
            text: text.substring(last, m.start), style: base));
      }
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Math.tex(
          m.group(1) ?? '',
          textStyle: base,
          mathStyle: MathStyle.text,
          onErrorFallback: (_) =>
              Text(m.group(0) ?? '', style: base),
        ),
      ));
      last = m.end;
    }
    if (last < text.length) {
      // Tail might be bare LaTeX (no $..$). Try render if it has \frac.
      final tail = text.substring(last);
      if (tail.contains(r'\frac')) {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Math.tex(tail,
              textStyle: base,
              mathStyle: MathStyle.text,
              onErrorFallback: (_) => Text(tail, style: base)),
        ));
      } else {
        spans.add(TextSpan(text: tail, style: base));
      }
    }
    return RichText(text: TextSpan(children: spans));
  }
}

/// Convert LaTeX to a readable plain-text form for PDF output.
String _latexToPlain(String input) {
  var s = input;
  // Nested \frac handled by repeating until none left.
  final fracRegex = RegExp(r'\\frac\{([^{}]*)\}\{([^{}]*)\}');
  while (fracRegex.hasMatch(s)) {
    s = s.replaceAllMapped(fracRegex, (m) => '${m.group(1)}/${m.group(2)}');
  }
  s = s.replaceAll(r'$', '');
  s = s.replaceAll(r'\times', '×');
  s = s.replaceAll(r'\div', '÷');
  s = s.replaceAll(r'\cdot', '·');
  s = s.replaceAll(r'\pi', 'π');
  s = s.replaceAll(r'\%', '%');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return s;
}
