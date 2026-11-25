// Render synthetic marked-work examples. No real pupil work is used.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('render bilingual fictional marked-work pages', () async {
    await (FontLoader('DemoPage')..addFont(
          Future.value(
            ByteData.sublistView(
              File('C:/Windows/Fonts/arial.ttf').readAsBytesSync(),
            ),
          ),
        ))
        .load();
    Directory('assets/demo').createSync(recursive: true);
    for (final ms in [false, true]) {
      final language = ms ? 'ms' : 'en';
      for (final kind in ['fraction', 'percentage', 'coordinates', 'clearer']) {
        final recorder = ui.PictureRecorder();
        final draw = Canvas(recorder);
        draw.drawColor(Colors.white, BlendMode.src);
        void text(
          String value,
          double x,
          double y, {
          double size = 24,
          Color color = const Color(0xFF262C30),
          bool bold = false,
        }) {
          final painter = TextPainter(
            text: TextSpan(
              text: value,
              style: TextStyle(
                fontFamily: 'DemoPage',
                fontSize: size,
                color: color,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                height: 1.4,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: 780);
          painter.paint(draw, Offset(x, y));
        }

        final ink = const Color(0xFF82565D);
        text(
          ms
              ? 'CONTOH DEMO — BUKAN KERJA MURID SEBENAR'
              : 'DEMO SAMPLE — NOT REAL PUPIL WORK',
          60,
          45,
          size: 25,
          bold: true,
        );
        text(
          ms
              ? 'Matematik Tahun 6 · Petikan soalan terpilih'
              : 'Year 6 Mathematics · Selected-question extract',
          60,
          105,
          size: 22,
        );
        draw.drawLine(
          const Offset(60, 155),
          const Offset(840, 155),
          Paint()
            ..color = const Color(0xFFDFE3E5)
            ..strokeWidth = 2,
        );
        final (question, work, answer, note) = switch (kind) {
          'percentage' => (
            ms
                ? 'Q2. Cari 150% daripada 1.8 kg. Kenal pasti kuantiti yang mewakili 100%.'
                : 'Q2. Find 150% of 1.8 kg. Identify the quantity representing 100%.',
            '150% = 0.15\n1.8 × 0.15 = 0.27 kg',
            ms ? 'Jawapan disemak: 2.7 kg' : 'Reviewed answer: 2.7 kg',
            ms
                ? '100% = 1.8 kg.\n150% = 1.5; 1.5 × 1.8 = 2.7 kg.'
                : '100% = 1.8 kg.\n150% = 1.5; 1.5 × 1.8 = 2.7 kg.',
          ),
          'coordinates' => (
            ms
                ? 'Q3. A(2,1), B(6,1); 1 unit grid = 50 m. Cari jarak mengufuk.'
                : 'Q3. A(2,1), B(6,1); 1 grid unit = 50 m. Find the horizontal distance.',
            '6 − 2 = 4\nHorizontal distance = 4 m',
            ms ? 'Jawapan disemak: 200 m' : 'Reviewed answer: 200 m',
            ms
                ? '4 langkah grid × 50 m = 200 m.\nSkala mesti digunakan.'
                : '4 grid steps × 50 m = 200 m.\nThe scale must be applied.',
          ),
          _ => (
            ms
                ? 'Q1. Hitung 3/4 ÷ 1/8. Jelaskan dengan bahagian sama besar.'
                : 'Q1. Calculate 3/4 ÷ 1/8. Explain with equal-sized parts.',
            '3/4 ÷ 1/8\n= 3/4 × 1/8\n= 3/32',
            ms ? 'Jawapan disemak: 6' : 'Reviewed answer: 6',
            ms
                ? '3/4 = 6/8. Enam perlapan muat dalam 3/4.\nSemak: 6 × 1/8 = 3/4.'
                : '3/4 = 6/8. Six eighths fit into 3/4.\nCheck: 6 × 1/8 = 3/4.',
          ),
        };
        text(question, 60, 190, size: 28, bold: true);
        text(
          ms
              ? 'Contoh jalan kerja murid (rekaan)'
              : 'Example pupil working (fictional)',
          60,
          330,
          size: 21,
        );
        text(
          work,
          90,
          390,
          size: 37,
          color: kind == 'clearer'
              ? const Color(0xFFE7E7E7)
              : const Color(0xFF28546F),
        );
        if (kind == 'clearer') {
          text(
            ms
                ? 'DEMO: JALAN KERJA TERLALU PUDAR'
                : 'DEMO: WORKING IS TOO PALE TO REVIEW',
            60,
            690,
            size: 24,
            color: ink,
            bold: true,
          );
          text(
            ms
                ? 'Muat naik halaman yang lebih jelas.'
                : 'Upload a clearer page.',
            60,
            745,
            color: ink,
          );
        } else {
          draw.drawLine(
            const Offset(740, 450),
            const Offset(780, 490),
            Paint()
              ..color = ink
              ..strokeWidth = 5,
          );
          draw.drawLine(
            const Offset(780, 450),
            const Offset(740, 490),
            Paint()
              ..color = ink
              ..strokeWidth = 5,
          );
          text(answer, 60, 670, size: 30, color: ink, bold: true);
          text(note, 60, 735, size: 25, color: ink);
        }
        draw.drawLine(
          const Offset(60, 980),
          const Offset(840, 980),
          Paint()
            ..color = const Color(0xFFDFE3E5)
            ..strokeWidth = 2,
        );
        text(
          ms
              ? 'Halaman sintetik untuk menguji paparan dan aliran semakan.'
              : 'Synthetic page for testing the display and review workflow.',
          60,
          1010,
          size: 20,
        );
        text(
          ms
              ? 'Dapatan imbasan demo dipratulis; tiada permintaan AI dibuat.'
              : 'Demo scan findings are prewritten; no AI request was made.',
          60,
          1050,
          size: 20,
        );
        final pic = recorder.endRecording(),
            image = await pic.toImage(900, 1140);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          'assets/demo/$kind-$language.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
        pic.dispose();
      }
    }
  });
}
