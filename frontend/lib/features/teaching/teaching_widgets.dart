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
    this.padding = const EdgeInsets.all(AppSpace.md),
    this.accent = AppColors.brand,
    this.backgroundColor = AppColors.surface,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color accent;
  final Color backgroundColor;
  @override
  Widget build(BuildContext context) => Material(
    color: backgroundColor,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpace.radius),
      side: const BorderSide(color: AppColors.border),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class TeachingActionSurface extends StatefulWidget {
  const TeachingActionSurface({
    super.key,
    required this.child,
    required this.onTap,
    this.actionKey,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Key? actionKey;
  @override
  State<TeachingActionSurface> createState() => _TeachingActionSurfaceState();
}

class _TeachingActionSurfaceState extends State<TeachingActionSurface> {
  bool _focused = false;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpace.radius),
      side: BorderSide(
        color: _focused ? AppColors.brand : AppColors.border,
        width: _focused ? 2 : 1,
      ),
    ),
    child: InkWell(
      key: widget.actionKey,
      onTap: widget.onTap,
      onFocusChange: (v) => setState(() => _focused = v),
      child: widget.child,
    ),
  );
}

class TeachingStatus extends StatelessWidget {
  const TeachingStatus(this.text, {super.key, required this.color});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(child: Icon(Icons.circle, size: 9, color: color)),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ),
    ],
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
        fontSize: 12,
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
    this.action,
    this.footer,
  });
  final String title, subtitle;
  final List<Widget> children;
  final Widget? action, footer;
  @override
  Widget build(BuildContext context) {
    final content = <Widget>[
      if (title.isNotEmpty)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Semantics(header: true, child: Text(title, style: AppType.page)),
            ?action,
          ],
        ),
      if (subtitle.isNotEmpty) ...[
        const SizedBox(height: 7),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
      ],
      if (title.isNotEmpty || subtitle.isNotEmpty) const SizedBox(height: 12),
      for (final child in children)
        if (child is ButtonStyleButton)
          Align(alignment: AlignmentDirectional.centerStart, child: child)
        else
          child,
    ];
    final key = ValueKey('teaching-page-$title');
    const padding = EdgeInsets.fromLTRB(AppSpace.page, 8, AppSpace.page, 24);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: footer == null
            ? ListView(key: key, padding: padding, children: content)
            : CustomScrollView(
                key: key,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.page,
                      8,
                      AppSpace.page,
                      0,
                    ),
                    sliver: SliverList.list(children: content),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.page,
                          vertical: 6,
                        ),
                        child: SizedBox(width: double.infinity, child: footer),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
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
        Text(title, style: AppType.section),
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
      Expanded(child: Text(title, style: AppType.section)),
      ?action,
    ],
  ),
);
