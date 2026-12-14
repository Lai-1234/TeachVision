String visualNumber(num value) =>
    value == value.roundToDouble() ? '${value.toInt()}' : '$value';
String visualValueLabel(String label, num value) {
  final parsed = num.tryParse(label.replaceAll(RegExp(r'[\s,]'), ''));
  return parsed == value ? label : '$label: ${visualNumber(value)}';
}

String diagramLegend(Map<String, dynamic> visual, int i) {
  final labels = List<String>.from(visual['labels'] as List);
  final values = (visual['values'] as List).cast<num>();
  final letter = String.fromCharCode(65 + i);
  if (visual['kind'] == 'circle') {
    return '${i == 0 ? 'r' : 'd'} · ${labels[i]}: ${visualNumber(i == 0 ? values.first : values.first * 2)}';
  }
  if (visual['kind'] == 'coordinate') {
    final prefix = RegExp('\\b$letter\\b').hasMatch(labels[i])
        ? ''
        : '$letter · ';
    return '$prefix${labels[i]}: (${visualNumber(values[i * 2])}, ${visualNumber(values[i * 2 + 1])})';
  }
  if (visual['kind'] == 'pie') {
    final percentage = (values[i] / values.fold<num>(0, (a, b) => a + b) * 100)
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '');
    return '${labels[i] == letter ? '' : '$letter · '}${labels[i]}: ${visualNumber(values[i])} ($percentage%)';
  }
  return labels[i];
}
