import 'package:cloud_firestore/cloud_firestore.dart';

class MistakeBookEntry {
  const MistakeBookEntry({
    this.id,
    required this.studentId,
    required this.studentName,
    required this.classId,
    required this.assessmentId,
    required this.questionNumber,
    required this.topic,
    required this.originalQuestionLatex,
    required this.studentAnswerLatex,
    required this.correctAnswerLatex,
    required this.misconceptionType,
    required this.cognitiveError,
    required this.teacherFeedback,
    required this.confidence,
    required this.needsTeacherReview,
    this.createdAt,
  });

  final String? id;
  final String studentId;
  final String studentName;
  final String classId;
  final String assessmentId;
  final int questionNumber;
  final String topic;
  final String originalQuestionLatex;
  final String studentAnswerLatex;
  final String correctAnswerLatex;
  final String misconceptionType;
  final String cognitiveError;
  final String teacherFeedback;
  final double confidence;
  final bool needsTeacherReview;
  final DateTime? createdAt;

  factory MistakeBookEntry.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    final timestamp = data['createdAt'];
    return MistakeBookEntry(
      id: snapshot.id,
      studentId: data['studentId'] as String? ?? '',
      studentName: data['studentName'] as String? ?? '',
      classId: data['classId'] as String? ?? '',
      assessmentId: data['assessmentId'] as String? ?? '',
      questionNumber: data['questionNumber'] as int? ?? 0,
      topic: data['topic'] as String? ?? '',
      originalQuestionLatex: data['originalQuestionLatex'] as String? ?? '',
      studentAnswerLatex: data['studentAnswerLatex'] as String? ?? '',
      correctAnswerLatex: data['correctAnswerLatex'] as String? ?? '',
      misconceptionType: data['misconceptionType'] as String? ?? '',
      cognitiveError: data['cognitiveError'] as String? ?? '',
      teacherFeedback: data['teacherFeedback'] as String? ?? '',
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.0,
      needsTeacherReview: data['needsTeacherReview'] as bool? ?? false,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'studentId': studentId,
        'studentName': studentName,
        'classId': classId,
        'assessmentId': assessmentId,
        'questionNumber': questionNumber,
        'topic': topic,
        'originalQuestionLatex': originalQuestionLatex,
        'studentAnswerLatex': studentAnswerLatex,
        'correctAnswerLatex': correctAnswerLatex,
        'misconceptionType': misconceptionType,
        'cognitiveError': cognitiveError,
        'teacherFeedback': teacherFeedback,
        'confidence': confidence,
        'needsTeacherReview': needsTeacherReview,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
