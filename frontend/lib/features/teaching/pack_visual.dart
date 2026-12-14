import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'pack_diagram.dart';
import 'pack_place_value.dart';
import 'pack_visual_labels.dart';

class PackVisual extends StatelessWidget {
  const PackVisual({super.key, required this.visual, this.language = 'en'});
  final Map<String, dynamic> visual;
  final String language;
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
            PackPlaceValue(labels: labels, values: values, language: language),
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
                    Expanded(child: Text(diagramLegend(visual, i))),
                  ],
                ),
              ),
          ],
          if (kind == 'circle' || kind == 'polygon')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                language == 'ms'
                    ? 'Lakaran tidak mengikut skala. Gunakan alat sebenar untuk membina dan mengukur.'
                    : 'Sketch not to scale. Use real tools to construct and measure.',
                style: AppType.supporting,
              ),
            ),
          if (kind == 'fractionBars')
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                language == 'ms'
                    ? 'Setiap jalur ialah satu keseluruhan, dibahagi kepada ${visual['denominator']} bahagian sama besar.'
                    : 'Each strip is one whole, split into ${visual['denominator']} equal parts.',
                style: AppType.supporting,
              ),
            ),
          if (kind == 'fractionBars')
            for (var i = 0; i < labels.length; i++) ...[
              Text(
                labels[i] == '${number(values[i])}/${visual['denominator']}'
                    ? labels[i]
                    : '${labels[i]} (${number(values[i])}/${visual['denominator']})',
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
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  const Text('0'),
                  const Spacer(),
                  Text(number(values.reduce(math.max))),
                ],
              ),
            ),
          if (kind == 'bars')
            for (var i = 0; i < labels.length; i++) ...[
              Text('${labels[i]} - ${number(values[i])}'),
              const SizedBox(height: 4),
              Container(
                height: 22,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.outline, width: .6),
                ),
                child: FractionallySizedBox(
                  widthFactor: values[i] / values.reduce(math.max),
                  child: Container(color: AppColors.brand),
                ),
              ),
              const SizedBox(height: 12),
            ],
          if (kind == 'numberLine') ...[
            Text(visualValueLabel(labels[2], values[2]), style: AppType.action),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) => SizedBox(
                height: 30,
                child: Stack(
                  children: [
                    Positioned(
                      left: 8,
                      right: 8,
                      top: 13,
                      child: Container(
                        key: const Key('number-line-axis'),
                        height: 2,
                        color: AppColors.outline,
                      ),
                    ),
                    for (final left in [7.0, c.maxWidth - 9])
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
                        key: Key('number-line-marker'),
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
                Expanded(child: Text(visualValueLabel(labels[0], values[0]))),
                Expanded(
                  child: Text(
                    visualValueLabel(labels[1], values[1]),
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
