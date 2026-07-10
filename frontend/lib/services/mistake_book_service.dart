import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/mistake_book_entry.dart';

class MistakeBookService {
  final _col = FirebaseFirestore.instance.collection('mistake_book');

  Stream<List<MistakeBookEntry>> watchStudentMistakes(String studentId) => _col
      .where('studentId', isEqualTo: studentId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => MistakeBookEntry.fromSnapshot(d))
            .toList(),
      );

  Stream<List<MistakeBookEntry>> watchClassMistakes(String classId) => _col
      .where('classId', isEqualTo: classId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => MistakeBookEntry.fromSnapshot(d))
            .toList(),
      );

  Stream<List<MistakeBookEntry>> watchAssessmentMistakes(
    String assessmentId,
  ) =>
      _col
          .where('assessmentId', isEqualTo: assessmentId)
          .orderBy('questionNumber')
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((d) => MistakeBookEntry.fromSnapshot(d))
                .toList(),
          );

  Future<void> saveEntry(MistakeBookEntry entry) =>
      _col.add(entry.toFirestore());

  Future<void> saveBatch(List<MistakeBookEntry> entries) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final entry in entries) {
      batch.set(_col.doc(), entry.toFirestore());
    }
    await batch.commit();
  }

  /// Groups mistakes by topic for heatmap rendering.
  /// Returns `Map<studentId, Map<topic, wrongCount>>`
  Map<String, Map<String, int>> groupByStudentTopic(
    List<MistakeBookEntry> entries,
  ) {
    final result = <String, Map<String, int>>{};
    for (final e in entries) {
      result.putIfAbsent(e.studentId, () => {})[e.topic] =
          (result[e.studentId]![e.topic] ?? 0) + 1;
    }
    return result;
  }
}
