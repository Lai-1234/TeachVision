@TestOn('browser')
library;

import 'dart:typed_data';
import 'package:test/test.dart';
import 'package:teachvision/features/assessment/evidence_web.dart';

void main() {
  test(
    'scan bytes survive a fresh repository and are scoped by teacher',
    () async {
      final first = PlatformEvidenceRepository(),
          id = 'test_${DateTime.now().microsecondsSinceEpoch}';
      await first.put(
        'teacher-a',
        id,
        Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]),
      );
      final fresh = PlatformEvidenceRepository();
      expect(await fresh.get('teacher-a', id), [137, 80, 78, 71, 1, 2, 3]);
      expect(await fresh.get('teacher-b', id), isNull);
    },
  );
}
