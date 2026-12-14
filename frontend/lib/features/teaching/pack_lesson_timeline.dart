import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class PackLessonTimeline extends StatelessWidget {
  const PackLessonTimeline({
    super.key,
    required this.labels,
    required this.minutes,
    required this.stage,
    required this.onSelected,
    required this.language,
    this.compactLabels,
  });
  final List<String> labels;
  final List<String>? compactLabels;
  final List<int> minutes;
  final int stage;
  final String language;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth < 840 || MediaQuery.textScalerOf(context).scale(14) > 20) {
        return PopupMenuButton<int>(
          key: const Key('lesson-stage-menu'),
          tooltip: language == 'ms'
              ? 'Pilih peringkat pelajaran'
              : 'Choose lesson stage',
          onSelected: onSelected,
          itemBuilder: (_) => [
            for (var i = 0; i < labels.length; i++)
              PopupMenuItem<int>(
                key: ValueKey('lesson-stage-$i'),
                value: i,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${labels[i]}', style: AppType.action),
                      Text(
                        '${minutes[i]} ${language == 'ms' ? 'minit' : 'min'}',
                        style: AppType.supporting,
                      ),
                    ],
                  ),
                ),
              ),
          ],
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.selected,
              border: Border.all(color: AppColors.outline),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${stage + 1}/7 · ${labels[stage]}',
                        style: AppType.section,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        language == 'ms'
                            ? 'Lihat jadual dan pilih peringkat'
                            : 'View schedule and choose a stage',
                        style: AppType.supporting,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.expand_more, color: AppColors.brand),
              ],
            ),
          ),
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  selected: stage == i,
                  button: true,
                  child: OutlinedButton(
                    key: ValueKey('lesson-stage-$i'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(10),
                      backgroundColor: stage == i
                          ? AppColors.selected
                          : AppColors.surface,
                      side: BorderSide(
                        color: stage == i ? AppColors.brand : AppColors.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => onSelected(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${i + 1}. ${compactLabels?[i] ?? labels[i]}',
                          textAlign: TextAlign.center,
                          style: AppType.action,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${minutes[i]} ${language == 'ms' ? 'minit' : 'min'}',
                          style: AppType.supporting,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
