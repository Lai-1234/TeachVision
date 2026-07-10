import 'package:cloud_firestore/cloud_firestore.dart';

enum WorksheetTier { basic, intermediate, advanced }

class WorksheetQuestion {
  const WorksheetQuestion({
    required this.questionLatex,
    required this.answerLatex,
    required this.hint,
  });

  final String questionLatex;
  final String answerLatex;
  final String hint;

  factory WorksheetQuestion.fromMap(Map<String, dynamic> map) =>
      WorksheetQuestion(
        questionLatex: map['questionLatex'] as String? ?? '',
        answerLatex: map['answerLatex'] as String? ?? '',
        hint: map['hint'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'questionLatex': questionLatex,
        'answerLatex': answerLatex,
        'hint': hint,
      };
}

class WorksheetModel {
  const WorksheetModel({
    this.id,
    required this.studentId,
    required this.studentName,
    required this.classId,
    required this.topic,
    required this.tier,
    required this.interestTheme,
    required this.questions,
    this.pdfUrl,
    this.createdAt,
  });

  final String? id;
  final String studentId;
  final String studentName;
  final String classId;
  final String topic;
  final WorksheetTier tier;
  final String interestTheme;
  final List<WorksheetQuestion> questions;
  final String? pdfUrl;
  final DateTime? createdAt;

  factory WorksheetModel.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    final timestamp = data['createdAt'];
    final tierStr = data['tier'] as String? ?? 'basic';
    final rawQuestions = data['questions'] as List? ?? [];
    return WorksheetModel(
      id: snapshot.id,
      studentId: data['studentId'] as String? ?? '',
      studentName: data['studentName'] as String? ?? '',
      classId: data['classId'] as String? ?? '',
      topic: data['topic'] as String? ?? '',
      tier: WorksheetTier.values.firstWhere(
        (e) => e.name == tierStr,
        orElse: () => WorksheetTier.basic,
      ),
      interestTheme: data['interestTheme'] as String? ?? 'general',
      questions: rawQuestions
          .map((q) => WorksheetQuestion.fromMap(Map<String, dynamic>.from(q as Map)))
          .toList(),
      pdfUrl: data['pdfUrl'] as String?,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'studentId': studentId,
        'studentName': studentName,
        'classId': classId,
        'topic': topic,
        'tier': tier.name,
        'interestTheme': interestTheme,
        'questions': questions.map((q) => q.toMap()).toList(),
        'pdfUrl': pdfUrl,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
