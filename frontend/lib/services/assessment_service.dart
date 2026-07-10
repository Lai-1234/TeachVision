import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/assessment_model.dart';

class AssessmentService {
  final _col = FirebaseFirestore.instance.collection('assessments');

  Stream<List<AssessmentModel>> watchAssessments(String ownerUid) => _col
      .where('ownerUid', isEqualTo: ownerUid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => AssessmentModel.fromSnapshot(d))
            .toList(),
      );

  Stream<List<AssessmentModel>> watchAssessmentsByClass(String classId) => _col
      .where('classId', isEqualTo: classId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => AssessmentModel.fromSnapshot(d))
            .toList(),
      );

  Future<AssessmentModel> createAssessment({
    required String title,
    required String classId,
    required String ownerUid,
  }) async {
    final ref = await _col.add(
      AssessmentModel(
        title: title,
        classId: classId,
        ownerUid: ownerUid,
      ).toFirestore(),
    );
    final snap = await ref.get();
    return AssessmentModel.fromSnapshot(snap);
  }

  Future<void> updateStatus(String assessmentId, AssessmentStatus status) =>
      _col.doc(assessmentId).update({'status': status.name});

  Future<void> updateAnswerSchemeUrl(String assessmentId, String url) =>
      _col.doc(assessmentId).update({'answerSchemePdfUrl': url});

  Future<void> updateGeminiInsight(String assessmentId, String insight) =>
      _col.doc(assessmentId).update({'geminiInsight': insight});

  Future<void> deleteAssessment(String assessmentId) =>
      _col.doc(assessmentId).delete();
}
