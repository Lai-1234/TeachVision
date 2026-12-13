import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../assessment/cloud_evidence.dart';
import '../assessment/evidence_repository.dart';
import 'cloud_transport.dart';
import 'teaching_store.dart';

/// Removes example records from the working copy; the full source is archived.
Map<String, dynamic> teacherRecordsOnly(Map<String, dynamic> source) {
  bool example(dynamic id) => id is String && id.startsWith('demo-v1-');
  final result = Map<String, dynamic>.from(source);
  for (final key in [
    'classes',
    'groups',
    'assessments',
    'interventions',
    'tpJudgements',
    'packs',
    'bookmarks',
  ]) {
    result[key] = (source[key] as List? ?? []).where((row) {
      final r = Map<String, dynamic>.from(row as Map);
      if (example(r['id']) || example(r['classId']) || example(r['groupId'])) {
        return false;
      }
      if (key == 'tpJudgements' && r['scope'] == 'overall') return false;
      if (key == 'bookmarks' &&
          r['pack'] is Map &&
          example((r['pack'] as Map)['id'])) {
        return false;
      }
      return true;
    }).toList();
  }
  if ((result['teacherProfile'] as Map?)?['demo'] == true) {
    result['teacherProfile'] = null;
  }
  result['demoDataVersion'] = 0;
  return result;
}

Map<String, dynamic> mergeTeacherRecords(
  Map<String, dynamic> local,
  Map<String, dynamic> cloud,
) {
  final result = {...local, ...cloud};
  for (final key in [
    'classes',
    'groups',
    'assessments',
    'interventions',
    'tpJudgements',
    'packs',
    'bookmarks',
  ]) {
    final entries = <String, dynamic>{};
    for (final row in [
      ...(local[key] as List? ?? []),
      ...(cloud[key] as List? ?? []),
    ]) {
      final r = row as Map;
      entries[(r['id'] ?? r['key']).toString()] = row;
    }
    result[key] = entries.values.toList();
  }
  return result;
}

class CloudWorkspace {
  CloudWorkspace(
    this.uid, {
    CloudTransport? transport,
    SharedPreferencesAsync? preferences,
  }) : transport = transport ?? CloudTransport(uid),
       preferences = preferences ?? SharedPreferencesAsync();
  final String uid;
  final CloudTransport transport;
  final SharedPreferencesAsync preferences;
  String? _revision;
  String _provider = 'firestore';
  late TeachingStore store;
  String get cacheKey => 'teachvision.teaching.v1.$uid';
  TeachingStore createStore() => store = TeachingStore(
    scope: uid,
    read: read,
    write: write,
    cloudBacked: true,
  );

  Future<void> _copyFiles(String raw, String oldScope) async {
    final local = createLocalEvidenceRepository();
    final cloud = CloudEvidenceRepository(transport, local);
    final refs = <String>{};
    void collect(dynamic item) {
      if (item is Map) {
        if (item['id'] is String &&
            item['mime'] is String &&
            item['size'] is num) {
          refs.add(item['id'] as String);
        }
        for (final value in item.values) {
          collect(value);
        }
      } else if (item is List) {
        for (final value in item) {
          collect(value);
        }
      }
    }

    collect(jsonDecode(raw));
    for (final id in refs) {
      final bytes = await local.get(oldScope, id);
      if (bytes == null) {
        store.syncNotice =
            'Some older attachments are missing on this device. Reattach them when opening the assessment.';
        continue;
      }
      await cloud.put(uid, id, bytes);
    }
  }

  Future<String?> read() async {
    final remote = await transport.request('/workspace/');
    _provider = remote['provider'] as String? ?? 'firestore';
    _revision = remote['revision'] as String?;
    var raw = remote['raw'] as String?;
    var data = raw == null
        ? null
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    final sources = <String, String>{};
    final own = await preferences.getString(cacheKey);
    final pending = await preferences.getBool('cloud-pending-$uid') ?? false;
    final migrated =
        await preferences.getBool('cloud-migrated-$_provider-$uid') ??
        (_provider == 'firestore'
            ? await preferences.getBool('cloud-migrated-$uid') ?? false
            : false);
    if (own != null && (!migrated || pending)) sources[uid] = own;
    final claim = await preferences.getString('teachvision-guest-owner');
    if (!migrated && (claim == null || claim == uid)) {
      final guest = await preferences.getString(
        'teachvision.teaching.v1.guest',
      );
      if (guest != null) sources['guest'] = guest;
    }
    for (final entry in sources.entries) {
      await transport.request(
        '/workspace/archive/',
        body: {'raw': entry.value},
      );
      await _copyFiles(entry.value, entry.key);
      final clean = teacherRecordsOnly(
        Map<String, dynamic>.from(jsonDecode(entry.value) as Map),
      );
      if (pending && entry.key == uid && migrated) {
        final base = await preferences.getString('cloud-revision-$uid');
        if (base != _revision) {
          store.syncNotice =
              'Another device has newer records. Your conflicting local copy was preserved in the private archive.';
          continue;
        }
        data = clean;
        continue;
      }
      data = data == null ? clean : mergeTeacherRecords(clean, data);
    }
    if (data != null && sources.isNotEmpty) {
      raw = jsonEncode(data);
      final saved = await transport.request(
        '/workspace/',
        body: {'raw': raw, 'revision': _revision},
      );
      _revision = saved['revision'] as String;
    }
    if (raw != null) await preferences.setString(cacheKey, raw);
    if (_revision != null) {
      await preferences.setString('cloud-revision-$uid', _revision!);
    }
    await preferences.setBool('cloud-pending-$uid', false);
    await preferences.setBool('cloud-migrated-$_provider-$uid', true);
    if (sources.containsKey('guest')) {
      await preferences.setString('teachvision-guest-owner', uid);
    }
    return raw;
  }

  Future<void> write(String raw) async {
    await preferences.setString(cacheKey, raw);
    await preferences.setBool('cloud-pending-$uid', true);
    final saved = await transport.request(
      '/workspace/',
      body: {'raw': raw, 'revision': _revision},
    );
    _revision = saved['revision'] as String;
    await preferences.setString('cloud-revision-$uid', _revision!);
    await preferences.setBool('cloud-pending-$uid', false);
  }
}
