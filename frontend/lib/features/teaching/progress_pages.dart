import '../assessment/ui_copy.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../theme/app_theme.dart';
import 'pack_detail_page.dart';
import 'teaching_models.dart';
import 'teaching_pdf.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';
import '../mastery/tp_pages.dart';

String interventionStage(TeachingIntervention i) => i.deliveredAt == null
    ? 'Planned'
    : i.checks.isEmpty
    ? 'Ready for follow-up'
    : '${i.checkedCount}/${i.pupils.length} pupils checked';

class TeachingProgressPage extends StatefulWidget {
  const TeachingProgressPage({super.key, required this.store});
  final TeachingStore store;
  @override
  State<TeachingProgressPage> createState() => _TeachingProgressPageState();
}

class _TeachingProgressPageState extends State<TeachingProgressPage> {
  String _filter = 'All';
  @override
  Widget build(BuildContext context) {
    final records = widget.store.interventions
        .where(
          (i) => switch (_filter) {
            'Planned' => i.deliveredAt == null,
            'Follow-up' =>
              i.deliveredAt != null && i.checkedCount < i.pupils.length,
            'Recorded' => i.checks.isNotEmpty,
            _ => true,
          },
        )
        .toList();
    return TeachingPageBody(
      title: teachingCopy(widget.store, 'What happened after teaching?'),
      subtitle: teachingCopy(
        widget.store,
        'Your observations, the materials used, and the follow-up you actually recorded.',
      ),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final value in ['All', 'Planned', 'Follow-up', 'Recorded'])
              ChoiceChip(
                label: Text(teachingCopy(widget.store, value)),
                selected: _filter == value,
                onSelected: (_) => setState(() => _filter = value),
              ),
          ],
        ),
        SizedBox(height: 20),
        if (records.isEmpty)
          TeachingEmpty(
            icon: Icons.insights_outlined,
            title: widget.store.interventions.isEmpty
                ? teachingCopy(widget.store, 'Build the first teaching cycle')
                : teachingCopy(widget.store, 'No records in this view'),
            body: widget.store.interventions.isEmpty
                ? 'Open a pack in Teach, review it, then choose “Use with a teaching group”. Your plan and follow-up will appear here.'
                : teachingCopy(
                    widget.store,
                    'Choose another filter to see your teaching records.',
                  ),
          ),
        for (final intervention in records)
          Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: TeachingCard(
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InterventionDetailPage(
                      store: widget.store,
                      id: intervention.id,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TeachingTag(
                      interventionStage(intervention),
                      color: intervention.checks.isEmpty
                          ? AppColors.brand
                          : AppColors.teal,
                    ),
                    SizedBox(height: 12),
                    Text(
                      intervention.groupName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      '${intervention.className} · ${intervention.pupils.length} pupils',
                      style: TextStyle(color: AppColors.muted),
                    ),
                    SizedBox(height: 10),
                    Text(
                      intervention.pack.title,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 6),
                    Text(
                      intervention.observation,
                      style: TextStyle(color: AppColors.muted),
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          teachingCopy(widget.store, 'Open teaching record'),
                          style: TextStyle(
                            color: AppColors.brand,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Spacer(),
                        Icon(
                          Icons.arrow_forward,
                          color: AppColors.brand,
                          size: 18,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class InterventionDetailPage extends StatefulWidget {
  const InterventionDetailPage({
    super.key,
    required this.store,
    required this.id,
  });
  final TeachingStore store;
  final String id;
  @override
  State<InterventionDetailPage> createState() => _InterventionDetailPageState();
}

class _InterventionDetailPageState extends State<InterventionDetailPage> {
  bool _busy = false;
  Future<void> _report(TeachingIntervention intervention) async {
    setState(() => _busy = true);
    try {
      await Printing.sharePdf(
        bytes: await buildInterventionReport(intervention),
        filename: 'teachvision_progress_${intervention.id}.pdf',
      );
    } catch (_) {
      if (mounted) {
        teachingMessage(
          context,
          'The summary could not be downloaded. Your record is still saved.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _schedule(TeachingIntervention intervention) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate:
          intervention.dueAt != null && !intervention.dueAt!.isBefore(today)
          ? intervention.dueAt!
          : today.add(Duration(days: 2)),
      firstDate: today,
      lastDate: today.add(Duration(days: 730)),
    );
    if (date == null) return;
    final saved = await widget.store.putIntervention(
      intervention.copyWith(dueAt: date),
    );
    if (mounted && !saved) {
      teachingMessage(context, 'This date could not be saved. Please retry.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final intervention = widget.store.interventions.firstWhere(
        (i) => i.id == widget.id,
      );
      return Scaffold(
        appBar: AppBar(
          title: Text(teachingCopy(widget.store, 'Teaching record')),
        ),
        body: TeachingPageBody(
          title: intervention.groupName,
          subtitle:
              '${intervention.className} · ${intervention.pupils.length} pupils',
          children: [
            TeachingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TeachingTag(interventionStage(intervention)),
                  SizedBox(height: 14),
                  Text(
                    teachingCopy(widget.store, 'Your observation'),
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 7),
                  Text(intervention.observation),
                  SizedBox(height: 16),
                  Text(
                    teachingCopy(widget.store, 'Materials selected'),
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 7),
                  Text(intervention.pack.title),
                  SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PackDetailPage(
                          store: widget.store,
                          initialPack: intervention.pack,
                          readOnly: true,
                        ),
                      ),
                    ),
                    icon: Icon(Icons.description_outlined),
                    label: Text(
                      teachingCopy(
                        widget.store,
                        'View / print these materials',
                      ),
                    ),
                  ),
                  SizedBox(height: 14),
                  Text(
                    intervention.deliveredAt == null
                        ? 'Teaching has not been recorded yet.'
                        : 'Taught on ${teachingDate(intervention.deliveredAt!)}',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  if (intervention.dueAt != null)
                    Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Follow-up planned for ${teachingDate(intervention.dueAt!)}',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 16),
            if (intervention.deliveredAt == null)
              FilledButton.icon(
                key: Key('mark-taught'),
                onPressed: () async {
                  final saved = await widget.store.putIntervention(
                    intervention.copyWith(deliveredAt: DateTime.now()),
                  );
                  if (context.mounted && !saved) {
                    teachingMessage(
                      context,
                      'The teaching date could not be saved. Please retry saving.',
                    );
                  }
                },
                icon: Icon(Icons.check),
                label: Text(teachingCopy(widget.store, 'Mark as taught today')),
              )
            else
              FilledButton.icon(
                key: Key('record-followup'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FollowUpResultPage(
                      store: widget.store,
                      intervention: intervention,
                    ),
                  ),
                ),
                icon: Icon(Icons.playlist_add_check),
                label: Text(teachingCopy(widget.store, 'Record a follow-up')),
              ),
            SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _schedule(intervention),
              icon: Icon(Icons.event_outlined),
              label: Text(
                intervention.dueAt == null
                    ? teachingCopy(widget.store, 'Set due date')
                    : 'Change due date',
              ),
            ),
            SizedBox(height: 24),
            teachingSection(
              teachingCopy(widget.store, 'Latest recorded judgements'),
            ),
            Text(
              'Only checked pupils have a result. These are teacher judgements, not automatic mastery levels.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            SizedBox(height: 12),
            TeachingCard(
              padding: EdgeInsets.all(8),
              child: Column(
                children: [
                  for (final pupil in intervention.pupils)
                    ListTile(
                      title: Text(pupil.name),
                      subtitle: intervention.checkedAt(pupil.id) == null
                          ? Text(
                              teachingCopy(
                                widget.store,
                                'No follow-up recorded',
                              ),
                            )
                          : Text(
                              teachingDate(intervention.checkedAt(pupil.id)!),
                            ),
                      trailing: TeachingTag(
                        teachingCopy(
                          widget.store,
                          intervention.outcomeFor(pupil.id).label,
                        ),
                        color: switch (intervention.outcomeFor(pupil.id)) {
                          PupilOutcome.needsSupport => AppColors.amber,
                          PupilOutcome.improving ||
                          PupilOutcome.ready => AppColors.teal,
                          _ => AppColors.muted,
                        },
                      ),
                    ),
                ],
              ),
            ),
            if (intervention.checks.isNotEmpty &&
                intervention.classId != null) ...[
              SizedBox(height: 18),
              Text(
                widget.store.text(
                  'New follow-up evidence may inform a fresh teacher TP judgement. Original marks and earlier TP records remain unchanged.',
                  'Bukti susulan baharu boleh menyokong pertimbangan TP guru yang baharu. Markah asal dan rekod TP terdahulu dikekalkan.',
                ),
              ),
              SizedBox(height: 10),
              TpClassPanel(
                store: widget.store,
                classId: intervention.classId!,
                pupilIds: intervention.pupils.map((p) => p.id).toSet(),
              ),
            ],
            if (intervention.checks.isNotEmpty) ...[
              SizedBox(height: 24),
              teachingSection(teachingCopy(widget.store, 'Follow-up history')),
              for (final check in intervention.checks.reversed)
                Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: TeachingCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          teachingDate(check.at),
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 6),
                        Text(
                          '${check.outcomes.length}/${intervention.pupils.length} pupils checked in this session',
                        ),
                        if (check.note.isNotEmpty) ...[
                          SizedBox(height: 8),
                          Text(
                            check.note,
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
            SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _report(intervention),
              icon: Icon(Icons.download_outlined),
              label: Text(
                _busy
                    ? teachingCopy(widget.store, 'Preparing summary…')
                    : teachingCopy(widget.store, 'Download progress summary'),
              ),
            ),
            if (widget.store.saveError != null)
              Padding(
                padding: EdgeInsets.only(top: 12),
                child: Column(
                  children: [
                    Text(
                      widget.store.saveError!,
                      style: TextStyle(color: AppColors.dangerInk),
                    ),
                    TextButton(
                      onPressed: widget.store.save,
                      child: Text(teachingCopy(widget.store, 'Retry saving')),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}

class FollowUpResultPage extends StatefulWidget {
  const FollowUpResultPage({
    super.key,
    required this.store,
    required this.intervention,
  });
  final TeachingStore store;
  final TeachingIntervention intervention;
  @override
  State<FollowUpResultPage> createState() => _FollowUpResultPageState();
}

class _FollowUpResultPageState extends State<FollowUpResultPage> {
  final _sessionAt = DateTime.now();
  final _results = <String, PupilOutcome>{};
  final _note = TextEditingController();
  bool _saving = false;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final success = await widget.store.addCheck(
      widget.intervention.id,
      FollowUpCheck(
        at: _sessionAt,
        outcomes: Map.of(_results),
        note: _note.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      Navigator.pop(context);
    } else {
      teachingMessage(
        context,
        'This follow-up could not be saved. Please retry saving before closing.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final checked = _results.values
        .where((v) => v != PupilOutcome.notChecked)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: Text(teachingCopy(widget.store, 'Record a follow-up')),
      ),
      body: TeachingPageBody(
        title: teachingCopy(widget.store, 'What did you observe?'),
        subtitle:
            '${widget.intervention.groupName} · Start with pupils you actually checked.',
        children: [
          TeachingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$checked/${widget.intervention.pupils.length} pupils checked',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                SizedBox(height: 8),
                Text(
                  teachingCopy(
                    widget.store,
                    'Everyone starts as “Not checked” for this session. Unchecked pupils keep their previous history.',
                  ),
                  style: TextStyle(color: AppColors.muted),
                ),
                SizedBox(height: 16),
                DropdownButtonFormField<PupilOutcome>(
                  key: Key('set-all-results'),
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Apply one result to every pupil',
                    helperText: 'Only use this after checking every pupil.',
                  ),
                  items: [
                    for (final outcome in PupilOutcome.values)
                      DropdownMenuItem(
                        value: outcome,
                        child: Text(teachingCopy(widget.store, outcome.label)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        for (final pupil in widget.intervention.pupils) {
                          _results[pupil.id] = value;
                        }
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          for (final pupil in widget.intervention.pupils)
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: TeachingCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pupil.name,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 8),
                    DropdownButton<PupilOutcome>(
                      key: ValueKey('result-${pupil.id}'),
                      isExpanded: true,
                      value: _results[pupil.id] ?? PupilOutcome.notChecked,
                      items: [
                        for (final outcome in PupilOutcome.values)
                          DropdownMenuItem(
                            value: outcome,
                            child: Text(
                              teachingCopy(widget.store, outcome.label),
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _results[pupil.id] = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          SizedBox(height: 10),
          TextField(
            controller: _note,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Optional teaching note',
              hintText: 'What helped? What will you try next?',
            ),
          ),
          SizedBox(height: 18),
          FilledButton(
            key: Key('save-followup'),
            onPressed: checked > 0 && !_saving ? _save : null,
            child: Text(
              _saving
                  ? teachingCopy(widget.store, 'Saving…')
                  : teachingCopy(widget.store, 'Save follow-up'),
            ),
          ),
        ],
      ),
    );
  }
}
