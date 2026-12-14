import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class PackPlaceValue extends StatelessWidget {
  const PackPlaceValue({
    super.key,
    required this.labels,
    required this.values,
    required this.language,
  });
  final List<String> labels;
  final List<num> values;
  final String language;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide =
          c.maxWidth >=
          labels.length * 90 * MediaQuery.textScalerOf(context).scale(1);
      Widget cell(String value, {bool heading = false, bool number = false}) =>
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Text(
              value,
              textAlign: number || wide ? TextAlign.center : TextAlign.start,
              style: number
                  ? AppType.page
                  : heading
                  ? AppType.action
                  : const TextStyle(height: 1.4),
            ),
          );
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Table(
          key: ValueKey(wide ? 'place-value-wide' : 'place-value-list'),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          columnWidths: wide
              ? null
              : const {0: FlexColumnWidth(3), 1: FlexColumnWidth()},
          border: TableBorder.all(color: AppColors.outline, width: .7),
          children: wide
              ? [
                  TableRow(
                    decoration: const BoxDecoration(color: AppColors.section),
                    children: [
                      for (final label in labels) cell(label, heading: true),
                    ],
                  ),
                  TableRow(
                    decoration: const BoxDecoration(color: AppColors.surface),
                    children: [
                      for (final value in values)
                        cell('${value.toInt()}', number: true),
                    ],
                  ),
                ]
              : [
                  TableRow(
                    decoration: const BoxDecoration(color: AppColors.section),
                    children: [
                      cell(
                        language == 'ms' ? 'Nilai tempat' : 'Place value',
                        heading: true,
                      ),
                      cell('Digit', heading: true),
                    ],
                  ),
                  for (var i = 0; i < labels.length; i++)
                    TableRow(
                      decoration: BoxDecoration(
                        color: i.isEven ? AppColors.surface : AppColors.mint,
                      ),
                      children: [
                        cell(labels[i]),
                        cell('${values[i].toInt()}', number: true),
                      ],
                    ),
                ],
        ),
      );
    },
  );
}
