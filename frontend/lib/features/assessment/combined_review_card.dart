import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../teaching/teaching_store.dart';
import '../teaching/teaching_widgets.dart';
import 'evidence_repository.dart';
import 'assessment_models.dart';
import 'assessment_marking_page.dart';
import '../mastery/tp_widgets.dart';

class CombinedReviewCard extends StatefulWidget {
  const CombinedReviewCard({
    super.key,
    required this.store,
    required this.examId,
    required this.pupilId,
    this.expanded = false,
    this.embedded = false,
  });
  final TeachingStore store;
  final String examId, pupilId;
  final bool expanded, embedded;
  @override
  State<CombinedReviewCard> createState() => _CombinedReviewCardState();
}

class _CombinedReviewCardState extends State<CombinedReviewCard> {
  final _reason = TextEditingController();
  final _selected = <int>{};
  int? _tp;
  Object? _seen;
  bool _checked = false, _busy = false;
  String? _error;
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String t(String en, String ms) => widget.store.text(en, ms);
  Future<void> _confirm() async {
    setState(() => _busy = true);
    try {
      final ok = await widget.store.confirmAssessmentJudgement(
        widget.examId,
        widget.pupilId,
        level: _tp,
        acceptedNeeds: _selected.toList(),
        reason: _reason.text,
        reviewed: _checked,
      );
      if (!ok) throw StateError(widget.store.saveError ?? 'Save failed.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final a = widget.store.assessment(widget.examId),
          r = a.result(widget.pupilId),
          m = r.marking;
      final ai = m['ai'] as Map?;
      if (_seen != ai && ai != null) {
        _seen = ai;
        _tp = ai['suggestedTp'] as int?;
        _reason.text = ai['reason'] as String? ?? '';
        _selected.clear();
        _checked = false;
      }
      final state = m['state'];
      final name = a.pupils.firstWhere((p) => p.id == widget.pupilId).name;
      final panel = ExpansionTile(
        key: ValueKey('combined-review-${a.id}-${r.pupilId}'),
        initiallyExpanded: widget.expanded,
        tilePadding: EdgeInsets.zero,
        title: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              r.status == ResultStatus.absent
                  ? t('Absent', 'Tidak hadir')
                  : r.marks == null
                  ? t('Not marked', 'Belum ditanda')
                  : '${r.marks}/${a.maximum}',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
        subtitle: a.band(r.pupilId) == ScoreBand.priority
            ? TeachingStatus(
                t('Priority support', 'Sokongan utama'),
                color: AppColors.amberInk,
              )
            : state == 'confirmed' || m.isEmpty
            ? null
            : TeachingStatus(
                state == 'ready'
                    ? t('Check AI suggestion', 'Semak cadangan AI')
                    : ['failed', 'saveFailed'].contains(state)
                    ? t('Retry needed', 'Perlu cuba semula')
                    : t('AI is reviewing...', 'AI sedang menyemak...'),
                color: AppColors.amberInk,
              ),
        children: [
          if (['queued', 'working'].contains(state)) ...[
            const LinearProgressIndicator(),
            Text(
              t(
                'Marks and notes are saved. AI suggestions will appear here.',
                'Markah dan catatan disimpan. Cadangan AI akan muncul di sini.',
              ),
            ),
          ],
          if (state == 'failed' || state == 'saveFailed')
            TextButton(
              onPressed: widget.store.marking.busy(a.id, r.pupilId)
                  ? null
                  : () => widget.store.marking.start(
                      a.id,
                      r.pupilId,
                      createEvidenceRepository(),
                    ),
              child: Text(t('Retry AI / save', 'Cuba semula AI / simpan')),
            ),
          Text(
            '${t('Correct answers', 'Jawapan betul')}: ${m['correct'] ?? '-'} / ${m['total'] ?? '-'}',
          ),
          for (final check in (m['checks'] as Map? ?? {}).entries)
            Text('${check.key}: ${check.value}'),
          if (state == 'confirmed')
            Text(
              t('Record saved', 'Rekod disimpan'),
              style: AppType.supporting,
            ),
          if ((m['teacherNote'] as String? ?? '').isNotEmpty)
            Text(m['teacherNote'] as String),
          for (final file in r.files)
            TextButton.icon(
              onPressed: () => showWorkPhoto(context, widget.store, file),
              icon: const Icon(Icons.image_outlined),
              label: Text(t('View work photo', 'Lihat foto kerja')),
            ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AssessmentMarkingPage(
                  store: widget.store,
                  examId: a.id,
                  pupilId: r.pupilId,
                ),
              ),
            ),
            child: Text(t('Edit marks or photos', 'Sunting markah atau foto')),
          ),
          if (ai != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    t('TP judgement', 'Pertimbangan TP'),
                    style: AppType.section,
                  ),
                ),
                TpDescriptorHelp(
                  skillIds: a.skillIds,
                  language: widget.store.settings.language,
                ),
              ],
            ),
            Text(ai['summary'] as String),
            const SizedBox(height: 8),
            if (ai['readable'] != true)
              Text(
                t(
                  'The photos need replacing before confirmation.',
                  'Gantikan foto sebelum pengesahan.',
                ),
                style: const TextStyle(color: AppColors.dangerInk),
              ),
            if (state == 'confirmed')
              Text(
                '${m['confirmedTp'] == null ? t('TP not yet determined', 'TP belum ditentukan') : 'TP${m['confirmedTp']}'} · ${r.reviewNote}',
              )
            else if (state == 'ready') ...[
              DropdownButtonFormField<int>(
                key: Key('combined-tp-${r.pupilId}'),
                initialValue: _tp ?? 0,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: t('Teacher-confirmed TP', 'TP disahkan guru'),
                ),
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text(t('Not yet determined', 'Belum ditentukan')),
                  ),
                  for (var n = 1; n <= 6; n++)
                    DropdownMenuItem(value: n, child: Text('TP$n')),
                ],
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _tp = v == 0 ? null : v),
              ),
              const SizedBox(height: 12),
              TextField(
                key: Key('combined-reason-${r.pupilId}'),
                controller: _reason,
                enabled: !_busy,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: t(
                    'Reason for your judgement',
                    'Sebab pertimbangan anda',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  'Misconception book · select supported entries',
                  'Buku miskonsepsi · pilih catatan disokong',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              for (var i = 0; i < (ai['needs'] as List).length; i++)
                CheckboxListTile(
                  value: _selected.contains(i),
                  onChanged: _busy
                      ? null
                      : (v) => setState(
                          () => v == true
                              ? _selected.add(i)
                              : _selected.remove(i),
                        ),
                  title: Text((ai['needs'] as List)[i]['note'] as String),
                  subtitle: Text(
                    (ai['needs'] as List)[i]['evidence'] as String,
                  ),
                ),
              if ((ai['needs'] as List).isEmpty)
                Text(
                  t(
                    'No supported entry suggested. This does not establish mastery.',
                    'Tiada catatan disokong dicadangkan. Ini tidak membuktikan penguasaan.',
                  ),
                ),
              CheckboxListTile(
                key: Key('combined-reviewed-${r.pupilId}'),
                value: _checked,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _checked = v ?? false),
                title: Text(
                  t(
                    'I checked the notes, work and TP suggestion.',
                    'Saya menyemak catatan, kerja dan cadangan TP.',
                  ),
                ),
              ),
              FilledButton(
                key: Key('combined-confirm-${r.pupilId}'),
                onPressed:
                    !_checked ||
                        _busy ||
                        ai['readable'] != true ||
                        widget.store.saveError != null
                    ? null
                    : _confirm,
                child: Text(t('Confirm judgement', 'Sahkan pertimbangan')),
              ),
            ],
          ],
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.dangerInk)),
        ],
      );
      return widget.embedded ? panel : TeachingCard(child: panel);
    },
  );
}

Future<void> showWorkPhoto(
  BuildContext context,
  TeachingStore store,
  EvidenceFile file, {
  EvidenceRepository? files,
}) async {
  try {
    final bytes = await (files ?? createEvidenceRepository()).get(
      store.scope,
      file.id,
    );
    if (!context.mounted) return;
    if (bytes == null) throw StateError('Missing photo');
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(file.name),
            ),
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(
                  bytes,
                  errorBuilder: (_, _, _) => Text(
                    store.text(
                      'Photo could not be displayed. Reattach it.',
                      'Foto tidak dapat dipaparkan. Lampirkan semula.',
                    ),
                  ),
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
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            store.text(
              'Photo unavailable. Reattach it.',
              'Foto tidak tersedia. Lampirkan semula.',
            ),
          ),
        ),
      );
    }
  }
}
