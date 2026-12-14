import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'pack_diagram.dart';

class PackVisual extends StatelessWidget {
  const PackVisual({super.key, required this.visual});
  final Map<String, dynamic> visual;
  String number(num value) =>
      value == value.roundToDouble() ? '${value.toInt()}' : '$value';
  @override
  Widget build(BuildContext context) {
    final labels = List<String>.from(visual['labels'] as List);
    final values = (visual['values'] as List).cast<num>();
    final kind = visual['kind'];
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(visual['title'] as String, style: AppType.section),
          const SizedBox(height: 12),
          if (kind == 'placeValue')
            Wrap(
              spacing: 6,
              runSpacing: 8,
              children: [
                for (var i = 0; i < labels.length; i++)
                  Container(
                    width: 105,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: i.isEven ? AppColors.section : AppColors.surface,
                      border: Border.all(color: AppColors.outline),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text(labels[i], textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(number(values[i]), style: AppType.page),
                      ],
                    ),
                  ),
              ],
            ),
          if (diagramKinds.contains(kind)) ...[
            Semantics(
              label: '${visual['title']}. ${visual['caption']}',
              image: true,
              child: PackDiagram(visual: visual),
            ),
            for (var i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 14,
                      color: kind == 'circle'
                          ? (i == 0 ? AppColors.amberInk : AppColors.brand)
                          : Color(
                              int.parse(
                                diagramColours[i % 5].replaceFirst('#', 'FF'),
                                radix: 16,
                              ),
                            ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        kind == 'circle'
                            ? '${labels[i]}: ${number(i == 0 ? values.first : values.first * 2)}'
                            : kind == 'coordinate'
                            ? '${labels[i]}: (${number(values[i * 2])}, ${number(values[i * 2 + 1])})'
                            : kind == 'pie'
                            ? '${labels[i]}: ${number(values[i])}'
                            : labels[i],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (kind == 'fractionBars')
            for (var i = 0; i < labels.length; i++) ...[
              Text(
                '${labels[i]} (${number(values[i])}/${visual['denominator']})',
              ),
              const SizedBox(height: 4),
              for (
                var whole = 0;
                whole <
                    (values[i] / (visual['denominator'] as int)).ceil().clamp(
                      1,
                      3,
                    );
                whole++
              )
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      for (
                        var part = 0;
                        part < (visual['denominator'] as int);
                        part++
                      )
                        Expanded(
                          child: Container(
                            height: 22,
                            margin: const EdgeInsets.only(right: 2),
                            decoration: BoxDecoration(
                              color:
                                  whole * (visual['denominator'] as int) +
                                          part <
                                      values[i]
                                  ? AppColors.brand
                                  : AppColors.surface,
                              border: Border.all(color: AppColors.outline),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
            ],
          if (kind == 'bars')
            for (var i = 0; i < labels.length; i++) ...[
              Text('${labels[i]} - ${number(values[i])}'),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: values[i] / values.reduce(math.max),
                minHeight: 12,
                color: i.isEven ? AppColors.brand : AppColors.teal,
                backgroundColor: AppColors.section,
              ),
              const SizedBox(height: 12),
            ],
          if (kind == 'numberLine') ...[
            Text('${labels[2]}: ${number(values[2])}', style: AppType.action),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) => SizedBox(
                height: 30,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 13,
                      child: Container(height: 2, color: AppColors.outline),
                    ),
                    for (final left in [0.0, c.maxWidth - 2])
                      Positioned(
                        left: left,
                        top: 6,
                        child: Container(
                          width: 2,
                          height: 16,
                          color: AppColors.outline,
                        ),
                      ),
                    Positioned(
                      left:
                          ((values[2] - values[0]) /
                                  (values[1] - values[0]) *
                                  (c.maxWidth - 16))
                              .toDouble(),
                      top: 6,
                      child: const Icon(
                        Icons.circle,
                        size: 16,
                        color: AppColors.brand,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                Expanded(child: Text('${labels[0]}: ${number(values[0])}')),
                Expanded(
                  child: Text(
                    '${labels[1]}: ${number(values[1])}',
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ],
          if (kind == 'steps')
            for (var i = 0; i < labels.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.brand,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(labels[i])),
                ],
              ),
              if (i < labels.length - 1)
                const Padding(
                  padding: EdgeInsets.only(left: 4, top: 4, bottom: 4),
                  child: Icon(
                    Icons.arrow_downward,
                    size: 18,
                    color: AppColors.brand,
                  ),
                ),
            ],
          const SizedBox(height: 8),
          Text(
            visual['caption'] as String,
            style: const TextStyle(color: AppColors.body),
          ),
        ],
      ),
    );
  }
}
