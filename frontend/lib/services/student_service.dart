import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/student_model.dart';

class StudentService {
  final _col = FirebaseFirestore.instance.collection('students');

  Stream<List<StudentModel>> watchStudents(String classId) => _col
      .where('classId', isEqualTo: classId)
      .orderBy('name')
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => StudentModel.fromSnapshot(d))
            .toList(),
      );

  Future<StudentModel> createStudent({
    required String name,
    required String classId,
    required String ownerUid,
    String interestTheme = 'general',
  }) async {
    final ref = await _col.add(
      StudentModel(
        name: name,
        classId: classId,
        ownerUid: ownerUid,
        interestTheme: interestTheme,
      ).toFirestore(),
    );
    final snap = await ref.get();
    return StudentModel.fromSnapshot(snap);
  }

  Future<void> bulkCreateStudents({
    required List<String> names,
    required String classId,
    required String ownerUid,
  }) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final name in names) {
      final ref = _col.doc();
      batch.set(
        ref,
        StudentModel(
          name: name.trim(),
          classId: classId,
          ownerUid: ownerUid,
        ).toFirestore(),
      );
    }
    await batch.commit();
  }

  Future<void> updateInterestTheme(String studentId, String theme) =>
      _col.doc(studentId).update({'interestTheme': theme});

  Future<void> updateName(String studentId, String name) =>
      _col.doc(studentId).update({'name': name});

  Future<void> deleteStudent(String studentId) =>
      _col.doc(studentId).delete();
}
