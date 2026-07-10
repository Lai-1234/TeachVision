import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/diagnostic_record.dart';

class DiagnosticDatabase {
  DiagnosticDatabase({FirebaseFirestore? firestore, FirebaseAuth? firebaseAuth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _diagnosticResults =>
      _firestore.collection('diagnostic_results');

  Stream<List<DiagnosticRecord>> watchRecentResults({int limit = 20}) {
    return _diagnosticResults
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(DiagnosticRecord.fromSnapshot)
              .toList(growable: false),
        );
  }

  Future<void> saveDiagnosticResult(DiagnosticRecord record) {
    final user = _firebaseAuth.currentUser;
    if (user == null || user.email == null) {
      throw StateError('A signed-in email account is required.');
    }

    return _diagnosticResults.add(
      record.toFirestore(ownerUid: user.uid, teacherEmail: user.email),
    );
  }
}
