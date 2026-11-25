/// Original question-analysis grid: missing and conflicting answers are unknown.
/// Only an explicit boolean result establishes a correct/incorrect cell.
Map<String, Map<int, bool?>> recordedQuestionGrid(
  Iterable<Map<String, dynamic>> questions,
) {
  final rows = <String, Map<int, bool?>>{};
  for (final question in questions) {
    final pupil = question['studentId'];
    final number = question['questionNumber'];
    final correct = question['isCorrect'];
    if (pupil is! String ||
        pupil.isEmpty ||
        number is! num ||
        !number.isFinite ||
        number < 1 ||
        number != number.toInt() ||
        correct is! bool) {
      continue;
    }
    final row = rows.putIfAbsent(pupil, () => {});
    final index = number.toInt();
    if (row.containsKey(index) && row[index] != correct) {
      row[index] = null;
    } else if (!row.containsKey(index)) {
      row[index] = correct;
    }
  }
  return rows;
}
