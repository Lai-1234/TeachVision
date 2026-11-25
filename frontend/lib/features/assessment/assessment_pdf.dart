import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../teaching/teaching_pdf.dart' show teachingDate;
import 'assessment_models.dart';
import 'curriculum_catalog.dart';

Future<Uint8List> buildAssessmentReport(
  ClassAssessment exam, {
  String? pupilId,
}) async {
  final s = exam.settings;
  String t(String en, String ms) => s.text(en, ms);
  String safe(String value) => value
      .replaceAll('→', '->')
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('’', "'");
  pw.Widget text(String value, {bool bold = false, double size = 11}) =>
      pw.Text(
        safe(value),
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      );
  final pupils = exam.pupils
      .where((p) => pupilId == null || p.id == pupilId)
      .toList();
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (c) => text('TeachVision | ${c.pageNumber}', size: 8),
      build: (context) => [
        text(
          t(
            'TeachVision | Assessment support report',
            'TeachVision | Laporan sokongan pentaksiran',
          ),
          bold: true,
          size: 18,
        ),
        pw.SizedBox(height: 8),
        text(exam.name, bold: true, size: 14),
        text(
          '${teachingDate(exam.createdAt)} | ${s.schoolType} | ${s.language.toUpperCase()} | ${t('Maximum', 'Markah penuh')}: ${exam.maximum}',
        ),
        pw.SizedBox(height: 10),
        text(
          t(
            'Original teacher marks are preserved. Internal review bands are not official grades or TP.',
            'Markah asal guru dikekalkan. Jalur semakan dalaman bukan gred rasmi atau TP.',
          ),
          size: 9,
        ),
        text(
          '${t('Valid results', 'Keputusan sah')}: ${exam.scoredCount}/${exam.pupils.length}; ${t('Required reviews completed', 'Semakan wajib selesai')}: ${exam.reviewedRequired}/${exam.requiredReviews.length}',
          size: 10,
        ),
        text(
          '${t('Absent', 'Tidak hadir')}: ${exam.pupils.where((p) => exam.result(p.id).status == ResultStatus.absent).length}; ${t('Unmarked', 'Belum ditanda')}: ${exam.pupils.where((p) => exam.band(p.id) == ScoreBand.notAssessed && exam.result(p.id).status != ResultStatus.absent).length}',
          size: 10,
        ),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          headers: [
            t('Pupil', 'Murid'),
            t('Mark', 'Markah'),
            t('Pathway', 'Laluan'),
            t('Review', 'Semakan'),
          ],
          data: [
            for (final p in pupils)
              [
                safe(p.name),
                exam.result(p.id).marks == null
                    ? (exam.result(p.id).status == ResultStatus.absent
                          ? t('Absent', 'Tidak hadir')
                          : t('Unmarked', 'Belum ditanda'))
                    : '${exam.result(p.id).marks}/${exam.maximum}',
                bandLabel(exam.band(p.id), s),
                exam.result(p.id).files.isEmpty &&
                        exam.band(p.id) != ScoreBand.priority
                    ? t('Optional', 'Pilihan')
                    : stageLabel(exam.result(p.id).stage, s),
              ],
          ],
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellPadding: const pw.EdgeInsets.all(5),
        ),
        pw.SizedBox(height: 16),
        text(
          t(
            'Recorded evidence and learning needs',
            'Bukti dan keperluan pembelajaran direkod',
          ),
          bold: true,
          size: 14,
        ),
        for (final p in pupils) ...[
          pw.SizedBox(height: 12),
          text(p.name, bold: true),
          if (exam.result(p.id).needs.isEmpty)
            text(
              t(
                'No confirmed need recorded. This does not establish mastery.',
                'Tiada keperluan disahkan. Ini bukan bukti penguasaan.',
              ),
              size: 10,
            ),
          for (final n in exam.result(p.id).needs) ...[
            text(
              curriculumSkill(n.skillId)?.label(s.language) ?? n.skillId,
              bold: true,
              size: 10,
            ),
            text(
              '${n.origin == 'scan' ? t('Reviewed scan', 'Imbasan disemak') : t('Teacher observation', 'Pemerhatian guru')}: ${n.note}',
              size: 10,
            ),
            if (n.evidence.isNotEmpty) text(n.evidence, size: 9),
          ],
          if (exam.result(p.id).reviewNote.isNotEmpty)
            text(
              '${t('Review scope / decision', 'Skop / keputusan semakan')}: ${exam.result(p.id).reviewNote}',
              size: 10,
            ),
          if (pupilId != null)
            for (final f in exam.result(p.id).findings) ...[
              pw.SizedBox(height: 8),
              text(
                '${f.question}, ${t('image', 'imej')} ${f.page} - ${f.accepted ? t('accepted', 'diterima') : t('unconfirmed / rejected', 'belum disahkan / ditolak')}',
                bold: true,
                size: 10,
              ),
              text(f.observed, size: 10),
              text(f.interpretation, size: 10),
              if (f.alternative.isNotEmpty)
                text(
                  '${t('Alternative', 'Alternatif')}: ${f.alternative}',
                  size: 9,
                ),
              if (f.check.isNotEmpty)
                text(
                  '${t('Suggested check', 'Cadangan semakan')}: ${f.check}',
                  size: 9,
                ),
            ],
        ],
        pw.SizedBox(height: 18),
        text(
          t(
            'Selected scan findings do not establish whole-class prevalence. Unchecked pupils remain unknown. Group plans and follow-ups require teacher decisions.',
            'Dapatan imbasan terpilih tidak mewakili seluruh kelas. Murid belum disemak kekal belum diketahui. Rancangan kumpulan dan susulan memerlukan keputusan guru.',
          ),
          size: 9,
        ),
      ],
    ),
  );
  return doc.save();
}
