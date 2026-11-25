import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'teaching_models.dart';

enum PackDocument { worksheet, answers, followUp }

String teachingDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

// Standard PDF fonts support these lesson texts without a network font download.
String _pdfText(String text) => text
    .replaceAll('’', "'")
    .replaceAll('‘', "'")
    .replaceAll('“', '"')
    .replaceAll('”', '"')
    .replaceAll('–', '-')
    .replaceAll('—', '-')
    .replaceAll('×', 'x')
    .replaceAll('÷', '/')
    .replaceAll('→', '->')
    .replaceAll('…', '...')
    .replaceAll('−', '-');

pw.Widget _text(
  String text, {
  double size = 11,
  bool bold = false,
  PdfColor? color,
}) => pw.Text(
  _pdfText(text),
  style: pw.TextStyle(
    fontSize: size,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    color: color,
  ),
);
final _purple = PdfColor.fromHex('#28546F');

Future<Uint8List> buildTeachingPdf(TeachingPack pack, PackDocument kind) async {
  final document = pw.Document();
  final ms = pack.language == 'Bahasa Melayu';
  final title = switch (kind) {
    PackDocument.worksheet => ms ? 'Latihan murid' : 'Pupil worksheet',
    PackDocument.answers => ms ? 'Panduan jawapan guru' : 'Teacher answer key',
    PackDocument.followUp => ms ? 'Semakan susulan' : 'Follow-up check',
  };
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          _text('TeachVision | $title', size: 8),
          _text('${context.pageNumber}', size: 8),
        ],
      ),
      build: (context) => [
        _text('teachvision', size: 22, bold: true, color: _purple),
        pw.SizedBox(height: 12),
        _text(pack.title, size: 18, bold: true),
        pw.SizedBox(height: 4),
        _text('$title | ${pack.difficulty} | ${pack.language}', size: 10),
        if (pack.sourceNote.isNotEmpty) _text(pack.sourceNote, size: 8),
        pw.Divider(color: _purple),
        pw.SizedBox(height: 8),
        if (kind != PackDocument.answers) ...[
          _text(
            ms
                ? 'Nama: __________________  Kelas: __________  Tarikh: __________'
                : 'Name: __________________  Class: __________  Date: __________',
            size: 10,
          ),
          pw.SizedBox(height: 16),
        ],
        if (kind == PackDocument.worksheet) ...[
          _text(ms ? 'Panduan ringkas' : 'A helpful reminder', bold: true),
          pw.SizedBox(height: 6),
          _text(pack.explanation),
          pw.SizedBox(height: 12),
          _text(ms ? 'Contoh' : 'Worked example', bold: true),
          pw.SizedBox(height: 6),
          _text(pack.example),
          pw.SizedBox(height: 18),
        ],
        if (kind == PackDocument.answers) ...[
          _text(
            ms ? 'Jawapan latihan' : 'Practice answers',
            size: 13,
            bold: true,
          ),
          pw.SizedBox(height: 10),
          for (var i = 0; i < pack.questions.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: _text(
                '${i + 1}. ${pack.questions[i].prompt}\n${ms ? 'Jawapan' : 'Answer'}: ${pack.questions[i].answer}',
              ),
            ),
          pw.SizedBox(height: 10),
          _text(
            ms ? 'Jawapan susulan' : 'Follow-up answers',
            size: 13,
            bold: true,
          ),
          for (var i = 0; i < pack.followUp.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 8),
              child: _text(
                '${i + 1}. ${pack.followUp[i].prompt}\n${ms ? 'Jawapan' : 'Answer'}: ${pack.followUp[i].answer}',
              ),
            ),
          pw.SizedBox(height: 10),
          _text(
            ms
                ? 'Semak jalan kerja dan penaakulan murid. Jawapan salah sahaja tidak mengesahkan salah faham.'
                : 'Review the pupil\'s working and reasoning. A wrong answer alone does not confirm a misconception.',
            size: 10,
          ),
        ] else ...[
          _text(
            kind == PackDocument.followUp
                ? (ms
                      ? 'Cuba sendiri. Tunjukkan jalan kerja.'
                      : 'Try independently. Show your working.')
                : (ms
                      ? 'Latihan - tunjukkan jalan kerja.'
                      : 'Practice - show your working.'),
            bold: true,
          ),
          pw.SizedBox(height: 12),
          for (
            var i = 0;
            i <
                (kind == PackDocument.followUp ? pack.followUp : pack.questions)
                    .length;
            i++
          )
            pw.Inseparable(
              child: pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _text(
                      '${i + 1}. ${(kind == PackDocument.followUp ? pack.followUp : pack.questions)[i].prompt}',
                      bold: true,
                    ),
                    pw.SizedBox(
                      height:
                          pack.templateId.startsWith('year6-skill-6.') ||
                              (pack.templateId == 'year6-skill-8.1.1' &&
                                  kind == PackDocument.followUp)
                          ? 240
                          : pack.questions.length >= 6
                          ? 28
                          : 36,
                    ),
                    pw.Divider(color: PdfColors.grey300),
                  ],
                ),
              ),
            ),
        ],
      ],
    ),
  );
  return document.save();
}

Future<Uint8List> buildInterventionReport(
  TeachingIntervention intervention,
) async {
  final document = pw.Document();
  final ms = intervention.pack.language == 'Bahasa Melayu';
  String t(String en, String bm) => ms ? bm : en;
  String outcome(PupilOutcome value) => switch (value) {
    PupilOutcome.notChecked => t('Not checked', 'Belum disemak'),
    PupilOutcome.needsSupport => t('Needs support', 'Perlu sokongan'),
    PupilOutcome.improving => t('Improving', 'Semakin baik'),
    PupilOutcome.ready => t(
      'Ready for next step',
      'Sedia ke langkah seterusnya',
    ),
  };
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (context) => [
        _text(
          t(
            'TeachVision | Teacher progress summary',
            'TeachVision | Ringkasan perkembangan murid',
          ),
          size: 19,
          bold: true,
          color: _purple,
        ),
        pw.SizedBox(height: 8),
        _text(
          t(
            'Draft for teacher reference - based only on recorded observations.',
            'Draf rujukan guru - berdasarkan pemerhatian yang direkod sahaja.',
          ),
          size: 10,
        ),
        pw.Divider(),
        _text(
          '${intervention.className} | ${intervention.groupName}',
          size: 14,
          bold: true,
        ),
        pw.SizedBox(height: 8),
        _text(
          '${t('Observed difficulty', 'Kesukaran diperhatikan')}: ${intervention.observation}',
        ),
        pw.SizedBox(height: 8),
        _text('${t('Pack used', 'Pek digunakan')}: ${intervention.pack.title}'),
        _text(
          '${t('Teaching date', 'Tarikh pengajaran')}: ${intervention.deliveredAt == null ? t('Not recorded', 'Belum direkod') : teachingDate(intervention.deliveredAt!)}',
        ),
        _text(
          '${t('Follow-up checks recorded', 'Semakan susulan direkod')}: ${intervention.checks.length}',
        ),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: [
            t('Pupil', 'Murid'),
            t('Latest recorded judgement', 'Pertimbangan terkini'),
            t('Checked on', 'Tarikh semakan'),
          ],
          data: intervention.pupils
              .map(
                (p) => [
                  _pdfText(p.name),
                  outcome(intervention.outcomeFor(p.id)),
                  intervention.checkedAt(p.id) == null
                      ? t('Not checked', 'Belum disemak')
                      : teachingDate(intervention.checkedAt(p.id)!),
                ],
              )
              .toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 10),
          cellPadding: const pw.EdgeInsets.all(6),
        ),
        if (intervention.checks.isNotEmpty) ...[
          pw.SizedBox(height: 16),
          _text(t('Follow-up notes', 'Catatan susulan'), bold: true),
          for (final check in intervention.checks)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: _text(
                '${teachingDate(check.at)} | ${check.outcomes.length}/${intervention.pupils.length} pupils checked\n${check.note.isEmpty ? 'No note recorded.' : check.note}',
              ),
            ),
        ],
        pw.SizedBox(height: 16),
        _text(
          t(
            'These are teacher judgements, not automatically assigned official mastery levels.',
            'Ini pertimbangan guru, bukan tahap penguasaan rasmi yang ditetapkan secara automatik.',
          ),
          size: 10,
        ),
      ],
    ),
  );
  return document.save();
}
