import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'teaching_models.dart';
import 'pack_diagram.dart';
import 'pack_visual_labels.dart';

String _plain(String value) => value
    .replaceAll('\u00d7', ' x ')
    .replaceAll('\u00f7', ' / ')
    .replaceAll('\u2212', '-')
    .replaceAll('\u2013', '-')
    .replaceAll('\u2014', '-')
    .replaceAll('\u2019', "'")
    .replaceAll('\u2022', '-');
Future<Uint8List> buildPackComponentPdf(
  TeachingPack pack,
  Map<String, dynamic> component, {
  bool answers = false,
}) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
  );
  final pdf = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final green = PdfColor.fromHex('#176449');
  final blocks = <pw.Widget>[];
  String t(String en, String ms) => pack.language == 'Bahasa Melayu' ? ms : en;
  void text(String value, {bool bold = false}) {
    for (final line in _plain(value).split('\n')) {
      // Short text blocks can flow onto subsequent pages without clipping.
      final words = line.split(' ');
      var chunk = '';
      for (final word in words) {
        if (chunk.length + word.length > 450) {
          blocks.add(
            pw.Paragraph(
              text: chunk,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          );
          chunk = '';
        }
        chunk += '$word ';
      }
      if (chunk.trim().isNotEmpty) {
        blocks.add(
          pw.Paragraph(
            text: chunk.trim(),
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );
      }
    }
  }

  blocks.add(
    pw.Text(
      _plain(pack.title),
      style: pw.TextStyle(
        fontSize: 18,
        color: green,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );
  text(component['title'] as String, bold: true);
  text(t('Year 6 Mathematics', 'Matematik Tahun 6'));
  if ((component['questions'] as List).isNotEmpty && !answers) {
    text(
      t(
        'Name: __________________  Class: __________  Date: __________',
        'Nama: __________________  Kelas: __________  Tarikh: __________',
      ),
    );
  }
  text(component['body'] as String);
  if (component['visualSketch'] is String) {
    text(component['visualSketch'] as String);
  }
  for (final image in component['illustrations'] as List? ?? []) {
    final data = await rootBundle.load(image['asset'] as String);
    blocks.add(
      pw.Image(
        pw.MemoryImage(data.buffer.asUint8List()),
        height: 240,
        fit: pw.BoxFit.contain,
      ),
    );
    text(image['caption'] as String);
  }
  for (final activity in component['activities'] as List) {
    text("${activity['minutes']} min - ${activity['title']}", bold: true);
    text(activity['description'] as String);
  }
  for (final raw in component['visuals'] as List? ?? []) {
    final v = Map<String, dynamic>.from(raw as Map);
    final labels = List<String>.from(v['labels'] as List);
    final values = (v['values'] as List).cast<num>();
    text(v['title'] as String, bold: true);
    if (v['kind'] == 'placeValue') {
      blocks.add(
        pw.Table(
          defaultColumnWidth: const pw.FlexColumnWidth(),
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
          border: pw.TableBorder.all(color: green, width: .7),
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColor.fromHex('#D7EBDD')),
              children: [
                for (final label in labels)
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(
                      label,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
              ],
            ),
            pw.TableRow(
              children: [
                for (final value in values)
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(10),
                    child: pw.Text(
                      '${value.toInt()}',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(fontSize: 20, color: green),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }
    if (diagramKinds.contains(v['kind'])) {
      blocks.add(
        pw.SizedBox(
          width: 240,
          height: 220,
          child: pw.Stack(
            children: [
              pw.Positioned(
                left: 0,
                top: 0,
                child: pw.SvgImage(
                  svg: packDiagramSvg(v),
                  width: 240,
                  height: 220,
                ),
              ),
              for (final label in diagramLabels(v))
                pw.Positioned(
                  left: label.x - 17,
                  top: label.y - 8,
                  child: pw.SizedBox(
                    width: 34,
                    height: 16,
                    child: pw.Text(
                      label.text,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: label.light ? PdfColors.white : green,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
      for (var i = 0; i < labels.length; i++) {
        text(diagramLegend(v, i));
      }
      if (v['kind'] == 'circle' || v['kind'] == 'polygon') {
        text(
          t(
            'Sketch not to scale. Use real tools to construct and measure.',
            'Lakaran tidak mengikut skala. Gunakan alat sebenar untuk membina dan mengukur.',
          ),
        );
      }
    }
    if (v['kind'] == 'fractionBars') {
      final denominator = v['denominator'] as int;
      text(
        t(
          'Each strip is one whole, split into $denominator equal parts.',
          'Setiap jalur ialah satu keseluruhan, dibahagi kepada $denominator bahagian sama besar.',
        ),
      );
      for (var i = 0; i < labels.length; i++) {
        final fraction = '${values[i].toInt()}/$denominator';
        text(labels[i] == fraction ? labels[i] : '${labels[i]} ($fraction)');
        for (
          var whole = 0;
          whole < (values[i] / denominator).ceil().clamp(1, 3);
          whole++
        ) {
          blocks.add(
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Row(
                children: [
                  for (var part = 0; part < denominator; part++)
                    pw.Expanded(
                      child: pw.Container(
                        height: 16,
                        margin: const pw.EdgeInsets.only(right: 2),
                        decoration: pw.BoxDecoration(
                          color: whole * denominator + part < values[i]
                              ? green
                              : PdfColors.white,
                          border: pw.Border.all(color: green, width: .5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
      }
    }
    if (v['kind'] == 'bars') {
      final maximum = values.reduce(math.max);
      blocks.add(
        pw.Row(
          children: [pw.Text('0'), pw.Spacer(), pw.Text(visualNumber(maximum))],
        ),
      );
      for (var i = 0; i < labels.length; i++) {
        text('${labels[i]} - ${values[i]}');
        blocks.add(
          pw.Container(
            width: (PdfPageFormat.a4.width - 64) * values[i] / maximum,
            height: 12,
            color: green,
            margin: const pw.EdgeInsets.only(bottom: 8),
          ),
        );
      }
    }
    if (v['kind'] == 'numberLine') {
      text(visualValueLabel(labels[2], values[2]));
      final width = PdfPageFormat.a4.width - 64;
      blocks.add(
        pw.SizedBox(
          height: 26,
          child: pw.Stack(
            children: [
              pw.Positioned(
                left: 0,
                right: 0,
                top: 14,
                child: pw.Container(height: 1, color: green),
              ),
              pw.Positioned(
                left:
                    ((values[2] - values[0]) /
                            (values[1] - values[0]) *
                            (width - 8))
                        .toDouble(),
                top: 10,
                child: pw.Container(
                  width: 8,
                  height: 8,
                  decoration: pw.BoxDecoration(
                    color: green,
                    shape: pw.BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      blocks.add(
        pw.Row(
          children: [
            pw.Expanded(child: pw.Text(visualValueLabel(labels[0], values[0]))),
            pw.Expanded(
              child: pw.Text(
                visualValueLabel(labels[1], values[1]),
                textAlign: pw.TextAlign.end,
              ),
            ),
          ],
        ),
      );
    }
    if (v['kind'] == 'steps') {
      for (var i = 0; i < labels.length; i++) {
        text('${i + 1}. ${labels[i]}', bold: true);
        if (i < labels.length - 1) text('   |');
      }
    }
    text(v['caption'] as String);
    blocks.add(pw.SizedBox(height: 8));
  }
  final questions = component['questions'] as List;
  for (var i = 0; i < questions.length; i++) {
    text(
      '${i + 1}. ${questions[i]['prompt']}${(questions[i]['marks'] as num? ?? 0) > 0 ? ' [${questions[i]['marks']} ${t('marks', 'markah')}]' : ''}',
      bold: true,
    );
    if (answers) {
      text(questions[i]['answer'] as String);
    } else {
      blocks.add(pw.SizedBox(height: 32));
    }
  }
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      maxPages: 40,
      footer: (c) => pw.Text(
        'TeachVision | ${c.pageNumber}',
        style: const pw.TextStyle(fontSize: 9),
      ),
      build: (_) => blocks,
    ),
  );
  return pdf.save();
}
