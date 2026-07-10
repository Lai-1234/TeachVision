import 'package:cloud_firestore/cloud_firestore.dart';

class StudentModel {
  const StudentModel({
    this.id,
    required this.name,
    required this.classId,
    required this.ownerUid,
    this.interestTheme = 'general',
    this.createdAt,
  });

  final String? id;
  final String name;
  final String classId;
  final String ownerUid;
  final String interestTheme;
  final DateTime? createdAt;

  static const interestThemes = [
    'general',
    'cars',
    'football',
    'dinosaurs',
    'racing',
    'food',
    'space',
  ];

  factory StudentModel.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    final timestamp = data['createdAt'];
    return StudentModel(
      id: snapshot.id,
      name: data['name'] as String? ?? '',
      classId: data['classId'] as String? ?? '',
      ownerUid: data['ownerUid'] as String? ?? '',
      interestTheme: data['interestTheme'] as String? ?? 'general',
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'classId': classId,
        'ownerUid': ownerUid,
        'interestTheme': interestTheme,
        'createdAt': FieldValue.serverTimestamp(),
      };

  StudentModel copyWith({String? name, String? classId, String? interestTheme}) =>
      StudentModel(
        id: id,
        name: name ?? this.name,
        classId: classId ?? this.classId,
        ownerUid: ownerUid,
        interestTheme: interestTheme ?? this.interestTheme,
        createdAt: createdAt,
      );
}
