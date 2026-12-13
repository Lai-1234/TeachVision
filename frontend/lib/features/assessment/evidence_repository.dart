import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../teaching/cloud_transport.dart';
import 'cloud_evidence.dart';
import 'evidence_native.dart'
    if (dart.library.js_interop) 'evidence_web.dart'
    as platform;

abstract interface class EvidenceRepository {
  Future<void> put(String scope, String id, Uint8List bytes);
  Future<Uint8List?> get(String scope, String id);
}

EvidenceRepository createLocalEvidenceRepository() =>
    platform.PlatformEvidenceRepository();
EvidenceRepository createEvidenceRepository() {
  final local = createLocalEvidenceRepository();
  final user = Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
  return user == null
      ? local
      : CloudEvidenceRepository(CloudTransport(user.uid), local);
}
