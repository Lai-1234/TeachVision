import 'package:flutter/material.dart';
import 'teaching_store.dart';

/// Short, reopenable help beside the task. Shared by the tutorial and screens.
class WorkflowHelp extends StatelessWidget {
  const WorkflowHelp({
    super.key,
    required this.store,
    required this.title,
    required this.english,
    required this.malay,
  });
  final TeachingStore store;
  final String title, english, malay;
  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    leading: const Icon(Icons.help_outline),
    title: Text(title),
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          store.text(english, malay),
          style: const TextStyle(height: 1.5),
        ),
      ),
    ],
  );
}
