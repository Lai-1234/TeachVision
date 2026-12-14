import 'package:flutter/material.dart';
import '../assessment/evidence_repository.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'tp_models.dart';
import '../assessment/assessment_marking_page.dart';
import 'tp_widgets.dart';

class TpClassPanel extends StatelessWidget {
  const TpClassPanel({
    super.key,
    required this.store,
    required this.classId,
    this.pupilIds,
    this.showAcrossAssessments = false,
    this.embedded = false,
  });
  final TeachingStore store;
  final String classId;
  final Set<String>? pupilIds;
  final bool showAcrossAssessments, embedded;
  @override
  Widget build(BuildContext context) {
    final classroom = store.classById(classId);
    if (classroom == null) return const SizedBox.shrink();
    final language = store.settings.language;
    final panel = ExpansionTile(
      leading: embedded
          ? const Icon(Icons.fact_check_outlined, size: 20)
          : null,
      key: ValueKey('tp-class-$classId'),
      tilePadding: EdgeInsets.zero,
      title: Text(store.text('Teacher-recorded TP', 'TP direkod guru')),
      subtitle: embedded
          ? null
          : Text(
              '${classroom.name} · ${store.text('Separate from marks and learning needs', 'Berasingan daripada markah dan keperluan pembelajaran')}',
            ),
      children: [
        if (showAcrossAssessments)
          Text(
            store.text(
              'Latest TP judgements across assessments for these pupils; not TP for this assessment or an average.',
              'Pertimbangan TP terkini merentas pentaksiran bagi murid ini; bukan TP pentaksiran ini atau purata.',
            ),
          ),
        for (final pupil in classroom.pupils.where(
          (p) => pupilIds?.contains(p.id) ?? true,
        ))
          ListTile(
            key: ValueKey('tp-pupil-${pupil.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(pupil.name),
            subtitle: Text(_summary(store, classId, pupil.id, language)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TpPupilPage(
                  store: store,
                  classId: classId,
                  pupilId: pupil.id,
                ),
              ),
            ),
          ),
      ],
    );
    return embedded ? panel : TeachingCard(child: panel);
  }

  String _summary(
    TeachingStore store,
    String classId,
    String pupilId,
    String language,
  ) {
    final records = store.latestTp(classId, pupilId);
    return [
      if (records.where((j) => j.scope != TpScope.overall).isEmpty)
        store.text('No judgement recorded', 'Belum ada pertimbangan direkod'),
      for (final j in records.where((j) => j.scope != TpScope.overall))
        '${tpScopeLabel(j.topicCode, j.skillIds, language)}: ${tpLevelLabel(j.level, language)} · ${teachingDateTime(j.at)}',
    ].join('\n');
  }
}

class TpPupilPage extends StatelessWidget {
  const TpPupilPage({
    super.key,
    required this.store,
    required this.classId,
    required this.pupilId,
  });
  final TeachingStore store;
  final String classId, pupilId;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final pupil = store
          .classById(classId)!
          .pupils
          .firstWhere((p) => p.id == pupilId);
      final latest = store
          .latestTp(classId, pupilId)
          .where((j) => j.scope != TpScope.overall)
          .toList();
      final history = store
          .tpHistory(classId, pupilId)
          .where((j) => j.scope != TpScope.overall)
          .toList();
      return Scaffold(
        appBar: AppBar(title: Text('${pupil.name} · TP')),
        body: TeachingPageBody(
          title: store.text('Teacher TP records', 'Rekod TP guru'),
          subtitle: pupil.name,
          children: [
            TpInformation(language: store.settings.language),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('record-tp'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TpReviewPage(
                    store: store,
                    classId: classId,
                    pupilId: pupilId,
                  ),
                ),
              ),
              icon: const Icon(Icons.rate_review_outlined),
              label: Text(
                store.text('Review and record TP', 'Semak dan rekod TP'),
              ),
            ),
            const SizedBox(height: 20),
            teachingSection(
              store.text(
                'Latest judgement for each scope',
                'Pertimbangan terkini bagi setiap skop',
              ),
            ),
            if (latest.isEmpty)
              Text(
                store.text(
                  'No judgement recorded',
                  'Belum ada pertimbangan direkod',
                ),
              ),
            for (final record in latest)
              _TpRecordCard(store: store, record: record),
            const SizedBox(height: 20),
            ExpansionTile(
              key: const Key('tp-history'),
              tilePadding: EdgeInsets.zero,
              title: Text(
                '${store.text('Judgement history', 'Sejarah pertimbangan')} (${history.length})',
              ),
              children: [
                for (final record in history)
                  _TpRecordCard(store: store, record: record),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _TpRecordCard extends StatelessWidget {
  const _TpRecordCard({required this.store, required this.record});
  final TeachingStore store;
  final TpJudgement record;
  @override
  Widget build(BuildContext context) {
    final language = store.settings.language;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TeachingCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TeachingTag(tpLevelLabel(record.level, language)),
            const SizedBox(height: 10),
            Text(
              tpScopeLabel(record.topicCode, record.skillIds, language),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text('${record.teacherName} · ${teachingDateTime(record.at)}'),
            if (record.previousId != null)
              Text(
                store.text(
                  'Reconsidered judgement; previous record retained',
                  'Pertimbangan disemak semula; rekod terdahulu dikekalkan',
                ),
              ),
            const SizedBox(height: 8),
            Text(record.reason),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                store.text(
                  'Descriptor and supporting evidence',
                  'Deskriptor dan bukti sokongan',
                ),
              ),
              children: [
                if (record.descriptor.isNotEmpty) Text(record.descriptor),
                Text(record.curriculumReference),
                for (final evidence in record.evidence)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(evidence.description),
                    subtitle: Text(
                      '${_kindLabel(evidence.kind, language)} · ${teachingDateTime(evidence.at)}',
                    ),
                    trailing: evidence.attachmentIds.isEmpty
                        ? null
                        : IconButton(
                            tooltip: store.text(
                              'View saved work',
                              'Lihat kerja tersimpan',
                            ),
                            icon: const Icon(Icons.image_outlined),
                            onPressed: () => _viewFiles(
                              context,
                              store,
                              evidence.attachmentIds,
                            ),
                          ),
                  ),
                if (record.evidence.isEmpty)
                  Text(
                    store.text(
                      'No evidence selected; TP not yet determined.',
                      'Tiada bukti dipilih; TP belum ditentukan.',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _kindLabel(TpEvidenceKind kind, String language) => language != 'ms'
    ? switch (kind) {
        TpEvidenceKind.written => 'Written work',
        TpEvidenceKind.observation => 'Teacher observation',
        TpEvidenceKind.oral => 'Oral response',
        TpEvidenceKind.followUp => 'Follow-up',
        TpEvidenceKind.project => 'Project',
      }
    : switch (kind) {
        TpEvidenceKind.written => 'Kerja bertulis',
        TpEvidenceKind.observation => 'Pemerhatian guru',
        TpEvidenceKind.oral => 'Respons lisan',
        TpEvidenceKind.followUp => 'Susulan',
        TpEvidenceKind.project => 'Projek',
      };

Future<void> _viewFiles(
  BuildContext context,
  TeachingStore store,
  List<String> ids,
) async {
  final repository = createEvidenceRepository();
  for (final id in ids) {
    final bytes = await repository.get(store.scope, id);
    if (!context.mounted) return;
    if (bytes == null) {
      teachingMessage(
        context,
        store.text(
          'Saved work is unavailable on this device.',
          'Kerja tersimpan tiada pada peranti ini.',
        ),
      );
      continue;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(
                  bytes,
                  errorBuilder: (_, _, _) => const Text('Image unavailable'),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(store.text('Close', 'Tutup')),
            ),
          ],
        ),
      ),
    );
  }
}

class TpReviewPage extends StatelessWidget {
  const TpReviewPage({
    super.key,
    required this.store,
    required this.classId,
    required this.pupilId,
    this.initialSkillIds = const [],
    this.examId,
  });
  final TeachingStore store;
  final String classId, pupilId;
  final String? examId;
  final List<String> initialSkillIds;
  @override
  Widget build(BuildContext context) {
    final exams = store.assessments
        .where(
          (a) =>
              a.setupComplete &&
              a.classId == classId &&
              a.pupils.any((p) => p.id == pupilId),
        )
        .toList();
    final selected = examId == null
        ? (exams.length == 1 ? exams.single : null)
        : exams.where((a) => a.id == examId).firstOrNull;
    if (selected != null) {
      return AssessmentMarkingPage(
        store: store,
        examId: selected.id,
        pupilId: pupilId,
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(store.text('Choose an assessment', 'Pilih pentaksiran')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (exams.isEmpty)
            Text(
              store.text(
                'Create an assessment for this pupil first.',
                'Cipta pentaksiran untuk murid ini dahulu.',
              ),
            ),
          for (final a in exams)
            ListTile(
              title: Text(a.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => AssessmentMarkingPage(
                    store: store,
                    examId: a.id,
                    pupilId: pupilId,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
