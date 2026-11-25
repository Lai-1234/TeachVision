import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

Future<bool> teachingConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            key: const Key('dialog-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

String teachingDateTime(DateTime at) {
  final d = at.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${months[d.month - 1]} ${d.year}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

Future<DateTime?> pickTeachingDueDate(
  BuildContext context,
  DateTime? current, {
  String label = 'Due date',
}) async {
  final now = DateTime.now(),
      initial = current ?? DateTime.now().add(const Duration(days: 7));
  final day = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(now.year - 5),
    lastDate: DateTime(now.year + 5),
    helpText: label,
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    helpText: label,
  );
  return time == null
      ? null
      : DateTime(day.year, day.month, day.day, time.hour, time.minute);
}

class TeachingCard extends StatelessWidget {
  const TeachingCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.accent = AppColors.brand,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color accent;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: accent.withValues(alpha: .18)),
    ),
    child: Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      padding: padding,
      child: child,
    ),
  );
}

class TeachingTag extends StatelessWidget {
  const TeachingTag(
    this.text, {
    super.key,
    this.color = AppColors.brand,
    this.onDark = false,
  });
  final String text;
  final Color color;
  final bool onDark;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: onDark ? color : AppColors.foreground(color),
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class TeachingPageBody extends StatelessWidget {
  const TeachingPageBody({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title, subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.muted, height: 1.4),
            ),
          ],
          const SizedBox(height: 22),
          ...children,
        ],
      ),
    ),
  );
}

class TeachingEmpty extends StatelessWidget {
  const TeachingEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });
  final IconData icon;
  final String title, body;
  final Widget? action;
  @override
  Widget build(BuildContext context) => TeachingCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.brand, size: 30),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        Text(body, style: const TextStyle(color: AppColors.muted, height: 1.4)),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}

void teachingMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));

Widget teachingSection(String title, {Widget? action}) => Padding(
  padding: const EdgeInsets.only(top: 4, bottom: 12),
  child: Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      ?action,
    ],
  ),
);
