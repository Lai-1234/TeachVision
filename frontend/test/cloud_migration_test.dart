import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teachvision/features/teaching/cloud_transport.dart';
import 'package:teachvision/features/teaching/cloud_workspace.dart';

class RecoveryPreferences implements SharedPreferencesAsync {
  final values = <String, Object>{};
  @override
  Future<String?> getString(String key) async => values[key] as String?;
  @override
  Future<bool?> getBool(String key) async => values[key] as bool?;
  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MigrationTransport extends CloudTransport {
  MigrationTransport() : super('teacher');
  String? raw;
  String? revision;
  String provider = 'supabase';
  bool unavailable = false;
  final archives = <String>[];
  @override
  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    if (unavailable) throw StateError('Storage unavailable');
    if (path == '/workspace/archive/') {
      archives.add(body!['raw'] as String);
      return {'archiveId': 'fictional'};
    }
    if (body != null) {
      raw = body['raw'] as String;
      revision = 'saved-revision';
    }
    return {'raw': raw, 'revision': revision, 'provider': provider};
  }
}

String snapshot(String title) => jsonEncode({
  'version': 1,
  'classes': [
    {'id': 'teacher-class', 'name': title},
  ],
  'groups': [],
  'assessments': [],
  'packs': [],
  'interventions': [],
});

void main() {
  test(
    'Supabase cutover reconsiders recovery copy already migrated to Firebase',
    () async {
      final preferences = RecoveryPreferences();
      final transport = MigrationTransport();
      final original = snapshot('Original teacher class');
      preferences.values.addAll({
        'teachvision.teaching.v1.teacher': original,
        'cloud-migrated-teacher': true,
        'cloud-pending-teacher': false,
      });
      final cloud = CloudWorkspace(
        'teacher',
        transport: transport,
        preferences: preferences,
      );
      cloud.createStore();
      final imported = jsonDecode((await cloud.read())!) as Map;
      expect(
        (imported['classes'] as List).single['name'],
        'Original teacher class',
      );
      expect(transport.archives, [original]);
      expect(preferences.values['cloud-migrated-supabase-teacher'], true);
      await cloud.read();
      expect(transport.archives.length, 1);
    },
  );

  test(
    'unavailable provider keeps recovery and migration flags untouched',
    () async {
      final preferences = RecoveryPreferences();
      final transport = MigrationTransport()..unavailable = true;
      final original = snapshot('Recoverable class');
      preferences.values['teachvision.teaching.v1.teacher'] = original;
      final cloud = CloudWorkspace(
        'teacher',
        transport: transport,
        preferences: preferences,
      );
      cloud.createStore();
      await expectLater(cloud.read(), throwsStateError);
      expect(preferences.values['teachvision.teaching.v1.teacher'], original);
      expect(preferences.values['cloud-migrated-supabase-teacher'], isNull);
    },
  );
}
