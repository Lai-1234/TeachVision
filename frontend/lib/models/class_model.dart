import 'package:cloud_firestore/cloud_firestore.dart';

class ClassModel {
  const ClassModel({
    this.id,
    required this.name,
    required this.ownerUid,
    required this.teacherEmail,
    this.createdAt,
  });

  final String? id;
  final String name;
  final String ownerUid;
  final String teacherEmail;
  final DateTime? createdAt;

  factory ClassModel.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    final timestamp = data['createdAt'];
    return ClassModel(
      id: snapshot.id,
      name: data['name'] as String? ?? '',
      ownerUid: data['ownerUid'] as String? ?? '',
      teacherEmail: data['teacherEmail'] as String? ?? '',
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'ownerUid': ownerUid,
        'teacherEmail': teacherEmail,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
