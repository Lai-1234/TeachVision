import 'dart:convert';
import 'package:flutter/material.dart';
import 'cloud_transport.dart';
import 'teaching_widgets.dart';

class WorkspaceArchivesPage extends StatefulWidget {
  const WorkspaceArchivesPage({
    super.key,
    required this.uid,
    this.language = 'en',
  });
  final String uid, language;
  @override
  State<WorkspaceArchivesPage> createState() => _WorkspaceArchivesPageState();
}

class _WorkspaceArchivesPageState extends State<WorkspaceArchivesPage> {
  String t(String en, String ms) => widget.language == 'ms' ? ms : en;
  late final _cloud = CloudTransport(widget.uid);
  late Future<Map<String, dynamic>> _records = _cloud.request(
    '/workspace/archives/',
  );
  @override
  void dispose() {
    _cloud.client.close();
    super.dispose();
  }

  Future<void> _open(String id) async {
    try {
      final result = await _cloud.request('/workspace/archives/$id');
      final data = jsonDecode(result['raw'] as String) as Map;
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(t('Archived records', 'Rekod arkib'))),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  t(
                    'Read-only archive. These records are excluded from current classes and analysis.',
                    'Arkib baca sahaja. Rekod ini tidak termasuk dalam kelas dan analisis semasa.',
                  ),
                ),
                teachingSection(t('Classes', 'Kelas')),
                for (final c in data['classes'] as List)
                  ListTile(
                    title: Text(c['name'] as String),
                    subtitle: Text('${(c['pupils'] as List).length} pupils'),
                  ),
                teachingSection(t('Assessments', 'Pentaksiran')),
                for (final a in data['assessments'] as List)
                  ListTile(
                    title: Text(a['name'] as String),
                    subtitle: Text(
                      '${(a['pupils'] as List).length} pupils · ${(a['results'] as Map).length} result records',
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'Archive could not be opened. Retry.',
                'Arkib tidak dapat dibuka. Cuba semula.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('Saved archives', 'Arkib tersimpan'))),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _records,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(
                () => _records = _cloud.request('/workspace/archives/'),
              ),
              child: Text(
                t(
                  'Could not load archives. Retry',
                  'Tidak dapat memuatkan arkib. Cuba semula',
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = snapshot.data!['archives'] as List;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              t(
                'Recent private archives. Opening one does not replace your working records.',
                'Arkib peribadi terkini. Membukanya tidak menggantikan rekod semasa.',
              ),
            ),
            if (rows.isEmpty)
              ListTile(title: Text(t('No archives yet.', 'Belum ada arkib.'))),
            for (final row in rows)
              ListTile(
                title: Text(
                  teachingDateTime(DateTime.parse(row['createdAt'] as String)),
                ),
                subtitle: Text(
                  '${row['counts']['classes'] ?? 0} classes · ${row['counts']['assessments'] ?? 0} assessments',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(row['id'] as String),
              ),
          ],
        );
      },
    ),
  );
}
