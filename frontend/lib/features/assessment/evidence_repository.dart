import 'dart:typed_data';
import 'evidence_native.dart'
    if (dart.library.js_interop) 'evidence_web.dart'
    as platform;

abstract interface class EvidenceRepository {
  Future<void> put(String scope, String id, Uint8List bytes);
  Future<Uint8List?> get(String scope, String id);
}

EvidenceRepository createEvidenceRepository() =>
    platform.PlatformEvidenceRepository();
