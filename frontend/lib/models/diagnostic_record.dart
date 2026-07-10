import 'package:cloud_firestore/cloud_firestore.dart';

class DiagnosticRecord {
  const DiagnosticRecord({
    this.id,
    required this.studentName,
    required this.topic,
    required this.originalEquationLatex,
    required this.isCorrect,
    required this.cognitiveError,
    required this.correctedEquationLatex,
    this.ownerUid,
    this.teacherEmail,
    this.createdAt,
  });

  final String? id;
  final String studentName;
  final String topic;
  final String originalEquationLatex;
  final bool isCorrect;
  final String cognitiveError;
  final String correctedEquationLatex;
  final String? ownerUid;
  final String? teacherEmail;
  final DateTime? createdAt;

  factory DiagnosticRecord.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    final timestamp = data['createdAt'];

    return DiagnosticRecord(
      id: snapshot.id,
      studentName: data['studentName'] as String? ?? 'Unknown student',
      topic: data['topic'] as String? ?? 'Uncategorized',
      originalEquationLatex: data['originalEquationLatex'] as String? ?? '',
      isCorrect: data['isCorrect'] as bool? ?? false,
      cognitiveError: data['cognitiveError'] as String? ?? '',
      correctedEquationLatex: data['correctedEquationLatex'] as String? ?? '',
      ownerUid: data['ownerUid'] as String?,
      teacherEmail: data['teacherEmail'] as String?,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore({String? ownerUid, String? teacherEmail}) {
    return {
      'studentName': studentName,
      'topic': topic,
      'originalEquationLatex': originalEquationLatex,
      'isCorrect': isCorrect,
      'cognitiveError': cognitiveError,
      'correctedEquationLatex': correctedEquationLatex,
      'ownerUid': ownerUid ?? this.ownerUid,
      'teacherEmail': teacherEmail ?? this.teacherEmail,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
