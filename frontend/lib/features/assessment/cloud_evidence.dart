import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../teaching/cloud_transport.dart';
import 'evidence_repository.dart';

class CloudEvidenceRepository implements EvidenceRepository {
  CloudEvidenceRepository(this.transport, this.local);
  final CloudTransport transport;
  final EvidenceRepository local;
  void _owner(String scope) {
    if (scope != transport.uid) {
      throw StateError('Evidence belongs to another account.');
    }
  }

  @override
  Future<void> put(String scope, String id, Uint8List bytes) async {
    _owner(scope);
    await local.put(scope, id, bytes);
    final request = http.MultipartRequest(
      'POST',
      transport.uri('/workspace/evidence/${Uri.encodeComponent(id)}'),
    );
    final headers = await transport.headers();
    headers.remove('Content-Type');
    request.headers.addAll(headers);
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: 'evidence.bin'),
    );
    final response = await transport.client
        .send(request)
        .timeout(const Duration(seconds: 90));
    await response.stream.drain<void>();
    CloudTransport.check(response.statusCode);
  }

  @override
  Future<Uint8List?> get(String scope, String id) async {
    _owner(scope);
    final response = await transport.client
        .get(
          transport.uri('/workspace/evidence/${Uri.encodeComponent(id)}'),
          headers: await transport.headers(),
        )
        .timeout(const Duration(seconds: 60));
    if (response.statusCode == 404) return null;
    CloudTransport.check(response.statusCode);
    await local.put(scope, id, response.bodyBytes);
    return response.bodyBytes;
  }
}
