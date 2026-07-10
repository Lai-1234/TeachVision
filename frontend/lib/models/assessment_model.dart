import 'package:cloud_firestore/cloud_firestore.dart';

enum AssessmentStatus { pending, processing, done, needsReview }

class AssessmentModel {
  const AssessmentModel({
    this.id,
    required this.title,
    required this.classId,
    required this.ownerUid,
    this.answerSchemePdfUrl,
    this.questionPaperPhotoUrls = const [],
    this.status = AssessmentStatus.pending,
    this.geminiInsight,
    this.createdAt,
  });

  final String? id;
  final String title;
  final String classId;
  final String ownerUid;
  final String? answerSchemePdfUrl;
  final List<String> questionPaperPhotoUrls;
  final AssessmentStatus status;
  final String? geminiInsight;
  final DateTime? createdAt;

  factory AssessmentModel.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    final timestamp = data['createdAt'];
    final statusStr = data['status'] as String? ?? 'pending';
    return AssessmentModel(
      id: snapshot.id,
      title: data['title'] as String? ?? '',
      classId: data['classId'] as String? ?? '',
      ownerUid: data['ownerUid'] as String? ?? '',
      answerSchemePdfUrl: data['answerSchemePdfUrl'] as String?,
      questionPaperPhotoUrls:
          List<String>.from(data['questionPaperPhotoUrls'] as List? ?? []),
      status: AssessmentStatus.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => AssessmentStatus.pending,
      ),
      geminiInsight: data['geminiInsight'] as String?,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'classId': classId,
        'ownerUid': ownerUid,
        'answerSchemePdfUrl': answerSchemePdfUrl,
        'questionPaperPhotoUrls': questionPaperPhotoUrls,
        'status': status.name,
        'geminiInsight': geminiInsight,
        'createdAt': FieldValue.serverTimestamp(),
      };

  AssessmentModel copyWith({
    AssessmentStatus? status,
    String? answerSchemePdfUrl,
    List<String>? questionPaperPhotoUrls,
    String? geminiInsight,
  }) =>
      AssessmentModel(
        id: id,
        title: title,
        classId: classId,
        ownerUid: ownerUid,
        answerSchemePdfUrl: answerSchemePdfUrl ?? this.answerSchemePdfUrl,
        questionPaperPhotoUrls:
            questionPaperPhotoUrls ?? this.questionPaperPhotoUrls,
        status: status ?? this.status,
        geminiInsight: geminiInsight ?? this.geminiInsight,
        createdAt: createdAt,
      );
}
