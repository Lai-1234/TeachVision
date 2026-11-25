import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'evidence_repository.dart';

class PlatformEvidenceRepository implements EvidenceRepository {
  Future<File> _file(String scope, String id) async {
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(id)) {
      throw ArgumentError('Invalid evidence ID.');
    }
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(
      '${root.path}/teachvision_evidence/${base64Url.encode(utf8.encode(scope))}',
    );
    await dir.create(recursive: true);
    return File('${dir.path}/$id');
  }

  @override
  Future<void> put(String scope, String id, Uint8List bytes) async =>
      (await _file(scope, id)).writeAsBytes(bytes, flush: true);
  @override
  Future<Uint8List?> get(String scope, String id) async {
    final f = await _file(scope, id);
    return await f.exists() ? f.readAsBytes() : null;
  }
}
