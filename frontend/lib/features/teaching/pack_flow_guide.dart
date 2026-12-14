import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class PackFlowGuide extends StatelessWidget {
  const PackFlowGuide({
    super.key,
    required this.language,
    required this.assigned,
    required this.onStep,
  });
  final String language;
  final bool assigned;
  final void Function(int) onStep;
  @override
  Widget build(BuildContext context) {
    final labels = language == 'ms'
        ? ['Pilih kelas', 'Ajar', 'Semak kerja', 'Bantu murid']
        : ['Choose class', 'Teach', 'Check work', 'Give support'];
    final icons = [
      Icons.groups_outlined,
      Icons.auto_stories_outlined,
      Icons.fact_check_outlined,
      Icons.volunteer_activism_outlined,
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 600 ? 4 : 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < 4; i++)
              SizedBox(
                width: (c.maxWidth - (columns - 1) * 8) / columns,
                child: Material(
                  color: i == (assigned ? 1 : 0)
                      ? AppColors.selected
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onStep(i),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            assigned && i == 0 ? Icons.check_circle : icons[i],
                            color: AppColors.brand,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${i + 1}. ${labels[i]}',
                              style: AppType.action,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
