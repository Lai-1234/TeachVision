import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class WorkflowHero extends StatelessWidget {
  const WorkflowHero({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.compact = false,
  });
  final IconData icon;
  final String title, message;
  final bool compact;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(compact ? 18 : 22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(
        colors: [Color(0xFFEAF3FA), Color(0xFFF2F0FA)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border.all(color: const Color(0xFFDCE9F3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: AppColors.brand,
                  size: compact ? 23 : 28,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: compact ? 18 : 22,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: const TextStyle(color: AppColors.body, height: 1.5),
              ),
            ],
          ),
        ),
        if (!compact) ...[
          const SizedBox(width: 12),
          const SizedBox(
            width: 78,
            height: 108,
            child: CustomPaint(painter: _AssessmentIllustration()),
          ),
        ],
      ],
    ),
  );
}

class _AssessmentIllustration extends CustomPainter {
  const _AssessmentIllustration();
  @override
  void paint(Canvas canvas, Size size) {
    final paper = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 7, size.width - 8, size.height - 16),
        const Radius.circular(12),
      ),
      paper,
    );
    final pen = Paint()
      ..color = AppColors.brand
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = 28.0 + 19 * i;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(13, y, 8, 8),
          const Radius.circular(2),
        ),
        pen..style = PaintingStyle.stroke,
      );
      canvas.drawLine(Offset(30, y + 4), Offset(size.width - 19, y + 4), pen);
    }
    for (var i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(13 + i * 13, 85, 10, 10),
          const Radius.circular(2),
        ),
        Paint()
          ..color = i < 3 ? const Color(0xFF7DAAC8) : const Color(0xFFE3EAF1),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AssessmentStepTrail extends StatelessWidget {
  const AssessmentStepTrail({
    super.key,
    required this.current,
    required this.labels,
  });
  final int current;
  final List<String> labels;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < labels.length; i++)
        Expanded(
          child: Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: i <= current
                      ? AppColors.brand
                      : const Color(0xFFE6ECF2),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: i < current
                    ? const Icon(Icons.check, color: Colors.white, size: 19)
                    : Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: i <= current ? Colors.white : AppColors.muted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(height: 7),
              Text(
                labels[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: i == current ? AppColors.brand : AppColors.muted,
                  fontWeight: i == current ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
