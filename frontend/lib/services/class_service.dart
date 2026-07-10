import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/class_model.dart';

class ClassService {
  final _col = FirebaseFirestore.instance.collection('classes');

  Stream<List<ClassModel>> watchClasses(String ownerUid) => _col
      .where('ownerUid', isEqualTo: ownerUid)
      .orderBy('createdAt', descending: false)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => ClassModel.fromSnapshot(d))
            .toList(),
      );

  Future<ClassModel> createClass({
    required String name,
    required String ownerUid,
    required String teacherEmail,
  }) async {
    final ref = await _col.add(
      ClassModel(
        name: name,
        ownerUid: ownerUid,
        teacherEmail: teacherEmail,
      ).toFirestore(),
    );
    final snap = await ref.get();
    return ClassModel.fromSnapshot(snap);
  }

  Future<void> deleteClass(String classId) =>
      _col.doc(classId).delete();
}
