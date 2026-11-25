import 'dart:typed_data';
import 'package:idb_shim/idb_browser.dart';
import 'evidence_repository.dart';

class PlatformEvidenceRepository implements EvidenceRepository {
  late final Future<Database> _db = getIdbFactory()!.open(
    'teachvision-evidence-v1',
    version: 1,
    onUpgradeNeeded: (event) {
      event.database.createObjectStore('files');
    },
  );
  @override
  Future<void> put(String scope, String id, Uint8List bytes) async {
    final db = await _db,
        tx = (await _db).transaction('files', idbModeReadWrite);
    await tx.objectStore('files').put(bytes, '$scope:$id');
    await tx.completed;
    // Keep the persistent connection for this workspace's later reads.
    assert(db.name.isNotEmpty);
  }

  @override
  Future<Uint8List?> get(String scope, String id) async {
    final tx = (await _db).transaction('files', idbModeReadOnly);
    final value = await tx.objectStore('files').getObject('$scope:$id');
    await tx.completed;
    return value == null
        ? null
        : Uint8List.fromList(List<int>.from(value as List));
  }
}
