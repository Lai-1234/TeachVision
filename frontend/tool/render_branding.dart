// Run with: flutter test tool/render_branding.dart
// Renders the code-native wordmark used by the app to platform branding assets.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('render flat TeachVision wordmark', () async {
    await (FontLoader('Brand')..addFont(
          Future.value(
            ByteData.sublistView(
              File('C:/Windows/Fonts/arialbd.ttf').readAsBytesSync(),
            ),
          ),
        ))
        .load();
    Future<void> render(String path, int size) async {
      final recorder = ui.PictureRecorder();
      // Use a separate canvas for this recording; no existing bitmap is edited.
      final draw = Canvas(recorder);
      draw.drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      final text = TextPainter(
        text: TextSpan(
          style: TextStyle(
            fontFamily: 'Brand',
            fontSize: size * .16,
            fontWeight: FontWeight.w900,
            letterSpacing: -size * .008,
          ),
          children: const [
            TextSpan(
              text: 'teach',
              style: TextStyle(color: Color(0xFF262C30)),
            ),
            TextSpan(
              text: 'vision',
              style: TextStyle(color: Color(0xFF28546F)),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        draw,
        Offset((size - text.width) / 2, (size - text.height) / 2),
      );
      final picture = recorder.endRecording(),
          image = await picture.toImage(size, size);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }

    await render('assets/applogo.png', 1024);
    for (final n in [192, 512]) {
      await render('web/icons/Icon-$n.png', n);
      await render('web/icons/Icon-maskable-$n.png', n);
    }
    await render('web/favicon.png', 64);
  });
}
