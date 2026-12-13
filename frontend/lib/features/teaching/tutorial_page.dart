import '../assessment/assessment_marking_page.dart';
import 'package:flutter/material.dart';
import '../assessment/assessment_pages.dart';
import '../assessment/assessment_models.dart';
import 'class_pages.dart';
import 'progress_pages.dart';
import 'teaching_store.dart';
import 'teaching_widgets.dart';

const teachingTutorialVersion = 2;

class TeachingTutorialPage extends StatefulWidget {
  const TeachingTutorialPage({
    super.key,
    required this.store,
    required this.onOpenTab,
  });
  final TeachingStore store;
  final ValueChanged<int> onOpenTab;
  @override
  State<TeachingTutorialPage> createState() => _TeachingTutorialPageState();
}

class _TeachingTutorialPageState extends State<TeachingTutorialPage> {
  int _step = 0;
  String t(String en, String ms) => widget.store.text(en, ms);

  void _openTask() {
    final s = widget.store;
    final exams = s.assessments.where((a) => a.setupComplete).toList();
    Widget? page;
    if (_step == 0) page = ClassRosterForm(store: s);
    if (_step == 1) {
      startAssessment(context, s);
      return;
    }
    if (_step == 2 && exams.isNotEmpty) {
      page = ResultsMethodPage(store: s, id: exams.first.id);
    }
    if (_step == 3 && exams.isNotEmpty && exams.first.pupils.isNotEmpty) {
      final a = exams.first;
      final p =
          a.pupils
              .where(
                (p) =>
                    a.band(p.id) == ScoreBand.priority &&
                    a.result(p.id).stage != ScanStage.reviewed,
              )
              .firstOrNull ??
          a.pupils.first;
      page = AssessmentMarkingPage(store: s, examId: a.id, pupilId: p.id);
    }
    if (_step == 5 && s.interventions.isNotEmpty) {
      page = InterventionDetailPage(store: s, id: s.interventions.first.id);
    }
    if (page != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
    } else {
      widget.onOpenTab(
        _step == 0
            ? 2
            : _step == 4
            ? 1
            : _step == 5
            ? 3
            : 0,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        t('Set up your class', 'Sediakan kelas'),
        t(
          'Add your roster once. A study group contains selected pupils from the same class. Use fictional pupil data for this evaluation.',
          'Tambah senarai murid sekali. Kumpulan belajar mengandungi murid terpilih dalam kelas yang sama. Gunakan data murid rekaan untuk penilaian ini.',
        ),
      ),
      (
        t('Prepare an assessment', 'Sediakan pentaksiran'),
        t(
          'Choose a class or study group. Add questions and answers on one page, or generate an AI draft. Review AI questions and answers before applying. Final confirmation locks the setup.',
          'Pilih kelas atau kumpulan. Tambah soalan dan jawapan pada satu halaman, atau jana draf AI. Semak soalan dan jawapan AI sebelum guna. Pengesahan akhir mengunci persediaan.',
        ),
      ),
      (
        t('Record marked results', 'Rekod keputusan bertanda'),
        t(
          'Enter marks manually or paste/import results. Check the import preview before applying it. Missing or absent results are not zero.',
          'Masukkan markah secara manual atau tampal/import keputusan. Semak pratonton import sebelum menyimpan. Tiada markah atau tidak hadir bukan sifar.',
        ),
      ),
      (
        t('Review pupil work', 'Semak kerja murid'),
        t(
          'Below 40%, marked-work scans are required; at 40% or above they are optional. Run AI review, check its evidence and uncertainty, then confirm supported learning needs yourself. Unreadable or unreviewed required work stays pending.',
          'Bawah 40%, imbasan kerja bertanda wajib; pada 40% atau lebih, imbasan pilihan. Jalankan semakan AI, semak bukti dan ketidakpastiannya, kemudian sahkan keperluan yang disokong. Kerja wajib yang kabur atau belum disemak kekal tertunda.',
        ),
      ),
      (
        t(
          'Use Analysis and record TP separately',
          'Gunakan Analisis dan rekod TP berasingan',
        ),
        t(
          'Check the selected roster, review coverage and recorded needs. Approve suggested group members yourself. Use Review and record TP on a pupil record: choose topic/SP or overall scope, descriptors and evidence. Marks and AI suggestions do not determine TP. No record does not mean mastery.',
          'Semak senarai murid, liputan semakan dan keperluan direkod. Sahkan sendiri ahli kumpulan cadangan. Gunakan Semak dan rekod TP pada rekod murid: pilih skop topik/SP atau keseluruhan, deskriptor dan bukti. Markah dan cadangan AI tidak menentukan TP. Tiada rekod bukan bermaksud penguasaan.',
        ),
      ),
      (
        t(
          'Choose materials, teach and follow up',
          'Pilih bahan, ajar dan buat susulan',
        ),
        t(
          'In Discover, choose materials or compile a worksheet from the existing question bank; this is not new AI question generation. Review before assigning. Open the teaching record, mark it taught and record outcomes only for pupils checked. New evidence may inform a fresh TP judgement; original marks and earlier history remain.',
          'Dalam Teroka, pilih bahan atau susun lembaran kerja daripada bank soalan sedia ada; ini bukan penjanaan soalan AI baharu. Semak sebelum menugaskan. Buka rekod pengajaran, tandakan diajar dan rekod hasil hanya bagi murid yang disemak. Bukti baharu boleh menyokong pertimbangan TP baharu; markah asal dan sejarah kekal.',
        ),
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          t('How to use TeachVision', 'Cara menggunakan TeachVision'),
        ),
        actions: [
          TextButton(
            key: const Key('tutorial-skip'),
            onPressed: () => Navigator.pop(context),
            child: Text(t('Skip', 'Langkau')),
          ),
        ],
      ),
      body: TeachingPageBody(
        key: ValueKey('tutorial-step-$_step'),
        title: t('Your teaching workflow', 'Aliran kerja pengajaran'),
        subtitle:
            '${_step + 1} / ${steps.length} · ${t('Guide version', 'Versi panduan')} $teachingTutorialVersion',
        children: [
          LinearProgressIndicator(value: (_step + 1) / steps.length),
          const SizedBox(height: 20),
          TeachingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  steps[_step].$1,
                  key: const Key('tutorial-step-title'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(steps[_step].$2, style: const TextStyle(height: 1.6)),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  key: const Key('tutorial-open-task'),
                  onPressed: _openTask,
                  child: Text(switch (_step) {
                    0 => t('Add a class', 'Tambah kelas'),
                    1 => t('Create assessment', 'Cipta pentaksiran'),
                    2 => t('Open results entry', 'Buka kemasukan keputusan'),
                    3 => t('Open pupil work', 'Buka kerja murid'),
                    4 => t('Open Analysis', 'Buka Analisis'),
                    _ =>
                      widget.store.interventions.isEmpty
                          ? t(
                              'Choose materials in Discover',
                              'Pilih bahan dalam Teroka',
                            )
                          : t('Open teaching record', 'Buka rekod pengajaran'),
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (_step > 0)
                OutlinedButton(
                  onPressed: () => setState(() => _step--),
                  child: Text(t('Back', 'Kembali')),
                ),
              FilledButton(
                key: const Key('tutorial-next'),
                onPressed: () {
                  if (_step == steps.length - 1) {
                    Navigator.pop(context);
                  } else {
                    setState(() => _step++);
                  }
                },
                child: Text(
                  _step == steps.length - 1
                      ? t('Done', 'Selesai')
                      : t('Next', 'Seterusnya'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            t(
              'Reopen anytime in Profile → How to use TeachVision. English/Malay follows your interface setting; school type does not select a translation. Saved demo reviews are examples, not live AI results.',
              'Buka semula dalam Profil → Cara menggunakan TeachVision. Bahasa Inggeris/Melayu mengikut tetapan paparan; jenis sekolah tidak memilih terjemahan. Semakan demo tersimpan ialah contoh, bukan hasil AI langsung.',
            ),
          ),
        ],
      ),
    );
  }
}
