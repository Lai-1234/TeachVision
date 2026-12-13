import 'package:flutter/material.dart';
import 'teaching_store.dart';

/// A view filter only. Switching never deletes, migrates or modifies records.
class RecordViewSelector extends StatelessWidget {
  const RecordViewSelector({super.key, required this.store});
  final TeachingStore store;
  @override
  Widget build(BuildContext context) {
    if (!store.hasDemoData) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final demo in [false, true])
            ChoiceChip(
              key: ValueKey('record-view-$demo'),
              label: Text(
                demo
                    ? store.text('Demo examples', 'Contoh demo')
                    : store.text('My records', 'Rekod saya'),
              ),
              selected: store.showDemoRecords == demo,
              onSelected: (_) => store.setDemoView(demo),
            ),
        ],
      ),
    );
  }
}
