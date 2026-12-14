import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

const diagramKinds = {'circle', 'polygon', 'coordinate', 'pie'};
const diagramColours = ['#176449', '#377653', '#6F9F7E', '#A4C9AD', '#D7EBDD'];

class DiagramLabel {
  const DiagramLabel(this.x, this.y, this.text, {this.light = false});
  final double x, y;
  final String text;
  final bool light;
}

List<DiagramLabel> diagramLabels(Map<String, dynamic> visual) {
  final values = (visual['values'] as List).cast<num>();
  if (visual['kind'] == 'circle') {
    return const [
      DiagramLabel(132, 65, 'r'),
      DiagramLabel(155, 123, 'd'),
      DiagramLabel(109, 123, 'O'),
    ];
  }
  if (visual['kind'] == 'polygon') {
    return [DiagramLabel(120, 110, 'n = ${values.first.toInt()}')];
  }
  if (visual['kind'] == 'coordinate') {
    return [
      for (var i = 0; i <= 10; i++) DiagramLabel(20.0 + i * 18, 210, '$i'),
      for (var i = 1; i <= 10; i++) DiagramLabel(8, 200.0 - i * 18, '$i'),
      const DiagramLabel(221, 200, 'x'),
      const DiagramLabel(20, 9, 'y'),
      for (var i = 0; i < 2; i++)
        DiagramLabel(
          (20 + values[i * 2] * 18 + 9).toDouble(),
          (200 - values[i * 2 + 1] * 18 - 9).toDouble(),
          String.fromCharCode(65 + i),
        ),
    ];
  }
  if (visual['kind'] == 'pie') {
    final result = <DiagramLabel>[];
    final total = values.fold<num>(0, (a, b) => a + b);
    var angle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      final middle = angle + sweep / 2;
      result.add(
        DiagramLabel(
          120 + 55 * math.cos(middle),
          110 + 55 * math.sin(middle),
          String.fromCharCode(65 + i),
          light: i < 2,
        ),
      );
      angle += sweep;
    }
    return result;
  }
  return [];
}

/// Geometry carries no language-baked labels; accessible legends are normal text.
String packDiagramSvg(Map<String, dynamic> visual) {
  final v = (visual['values'] as List).cast<num>();
  final kind = visual['kind'];
  final b = StringBuffer(
    '<svg xmlns="http://www.w3.org/2000/svg" width="240" height="220" viewBox="0 0 240 220">',
  );
  if (kind == 'circle') {
    b.write(
      '<circle cx="120" cy="110" r="75" fill="#D7EBDD" stroke="#176449" stroke-width="3"/><line x1="45" y1="110" x2="195" y2="110" stroke="#176449" stroke-width="3"/><line x1="120" y1="110" x2="120" y2="35" stroke="#8D745B" stroke-width="4"/><circle cx="120" cy="110" r="4" fill="#176449"/>',
    );
  } else if (kind == 'polygon') {
    final n = v.first.toInt();
    final points = [
      for (var i = 0; i < n; i++)
        '${120 + 85 * math.cos(-math.pi / 2 + i * math.pi * 2 / n)},${110 + 85 * math.sin(-math.pi / 2 + i * math.pi * 2 / n)}',
    ].join(' ');
    b.write(
      '<polygon points="$points" fill="#D7EBDD" stroke="#176449" stroke-width="3"/>',
    );
  } else if (kind == 'coordinate') {
    for (var i = 0; i <= 10; i++) {
      final p = 20 + i * 18;
      b.write(
        '<line x1="$p" y1="20" x2="$p" y2="200" stroke="#A4C9AD"/><line x1="20" y1="$p" x2="200" y2="$p" stroke="#A4C9AD"/>',
      );
    }
    b.write(
      '<line x1="20" y1="200" x2="212" y2="200" stroke="#176449" stroke-width="3"/><line x1="20" y1="200" x2="20" y2="12" stroke="#176449" stroke-width="3"/>',
    );
    b.write(
      '<path d="M${20 + v[0] * 18},${200 - v[1] * 18} L${20 + v[2] * 18},${200 - v[1] * 18} L${20 + v[2] * 18},${200 - v[3] * 18}" fill="none" stroke="#6A8172" stroke-width="2" stroke-dasharray="4 3"/>',
    );
    for (var i = 0; i < 2; i++) {
      b.write(
        '<circle cx="${20 + v[i * 2] * 18}" cy="${200 - v[i * 2 + 1] * 18}" r="6" fill="${diagramColours[i]}" stroke="#FFFFFF"/>',
      );
    }
  } else if (kind == 'pie') {
    final total = v.fold<num>(0, (a, b) => a + b);
    var angle = -math.pi / 2;
    for (var i = 0; i < v.length; i++) {
      final sweep = v[i] / total * 2 * math.pi;
      final end = angle + sweep;
      b.write(
        '<path d="M120,110 L${120 + 85 * math.cos(angle)},${110 + 85 * math.sin(angle)} A85,85 0 ${sweep > math.pi ? 1 : 0},1 ${120 + 85 * math.cos(end)},${110 + 85 * math.sin(end)} Z" fill="${diagramColours[i % 5]}" stroke="#FFFFFF" stroke-width="2"/>',
      );
      angle = end;
    }
  }
  b.write('</svg>');
  return b.toString();
}

class PackDiagram extends StatelessWidget {
  const PackDiagram({super.key, required this.visual});
  final Map<String, dynamic> visual;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AspectRatio(
        aspectRatio: 240 / 220,
        child: CustomPaint(painter: _DiagramPainter(visual)),
      ),
    ),
  );
}

class _DiagramPainter extends CustomPainter {
  _DiagramPainter(this.visual);
  final Map<String, dynamic> visual;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 240, size.height / 220);
    final stroke = Paint()
      ..color = AppColors.brand
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = AppColors.section;
    final v = (visual['values'] as List).cast<num>();
    final kind = visual['kind'];
    if (kind == 'circle') {
      canvas.drawCircle(const Offset(120, 110), 75, fill);
      canvas.drawCircle(const Offset(120, 110), 75, stroke);
      canvas.drawLine(const Offset(45, 110), const Offset(195, 110), stroke);
      canvas.drawLine(
        const Offset(120, 110),
        const Offset(120, 35),
        Paint()
          ..color = AppColors.amberInk
          ..strokeWidth = 4,
      );
      canvas.drawCircle(
        const Offset(120, 110),
        4,
        Paint()..color = AppColors.brand,
      );
    } else if (kind == 'polygon') {
      final n = v.first.toInt();
      final path = Path();
      for (var i = 0; i < n; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / n;
        final x = 120 + 85 * math.cos(angle), y = 110 + 85 * math.sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    } else if (kind == 'coordinate') {
      for (var i = 0; i <= 10; i++) {
        final p = 20.0 + i * 18;
        canvas.drawLine(
          Offset(p, 20),
          Offset(p, 200),
          Paint()..color = AppColors.selected,
        );
        canvas.drawLine(
          Offset(20, p),
          Offset(200, p),
          Paint()..color = AppColors.selected,
        );
      }
      canvas.drawLine(const Offset(20, 200), const Offset(212, 200), stroke);
      canvas.drawLine(const Offset(20, 200), const Offset(20, 12), stroke);
      final route = Path()
        ..moveTo((20 + v[0] * 18).toDouble(), (200 - v[1] * 18).toDouble())
        ..lineTo((20 + v[2] * 18).toDouble(), (200 - v[1] * 18).toDouble())
        ..lineTo((20 + v[2] * 18).toDouble(), (200 - v[3] * 18).toDouble());
      canvas.drawPath(
        route,
        Paint()
          ..color = AppColors.outline
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
      for (var i = 0; i < 2; i++) {
        canvas.drawCircle(
          Offset(
            (20 + v[i * 2] * 18).toDouble(),
            (200 - v[i * 2 + 1] * 18).toDouble(),
          ),
          6,
          Paint()..color = i == 0 ? AppColors.brand : AppColors.teal,
        );
      }
    } else if (kind == 'pie') {
      final total = v.fold<num>(0, (a, b) => a + b);
      var angle = -math.pi / 2;
      for (var i = 0; i < v.length; i++) {
        final sweep = v[i] / total * 2 * math.pi;
        final colour = Color(
          int.parse(diagramColours[i % 5].replaceFirst('#', 'FF'), radix: 16),
        );
        canvas.drawArc(
          const Rect.fromLTWH(35, 25, 170, 170),
          angle,
          sweep,
          true,
          Paint()..color = colour,
        );
        canvas.drawArc(
          const Rect.fromLTWH(35, 25, 170, 170),
          angle,
          sweep,
          true,
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
        angle += sweep;
      }
    }
    for (final label in diagramLabels(visual)) {
      final text = TextPainter(
        text: TextSpan(
          text: label.text,
          style: TextStyle(
            fontSize: 11,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w600,
            color: label.light ? Colors.white : AppColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        Offset(label.x - text.width / 2, label.y - text.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DiagramPainter oldDelegate) =>
      oldDelegate.visual != visual;
}
