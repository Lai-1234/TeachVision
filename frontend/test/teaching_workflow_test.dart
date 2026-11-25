import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/teaching/teaching_catalog.dart';
import 'package:teachvision/features/teaching/teaching_models.dart';
import 'package:teachvision/features/teaching/teaching_pdf.dart';
import 'package:teachvision/features/teaching/teaching_store.dart';

class MemoryTeachingStorage {
  String? raw;
  bool fail = false;
  Future<String?> read() async => raw;
  Future<void> write(String value) async {
    if (fail) throw const FileSystemException('Simulated storage failure');
    raw = value;
  }

  TeachingStore create() => TeachingStore(read: read, write: write);
}

Future<TeachingStore> teachingFixture(MemoryTeachingStorage storage) async {
  final store = storage.create();
  await store.load();
  await store.putClass(
    const TeachingClass(
      id: 'class',
      name: '6 Amanah',
      pupils: [
        ClassPupil(id: 'a', name: 'Aina'),
        ClassPupil(id: 'b', name: 'Ben'),
        ClassPupil(id: 'c', name: 'Chong'),
      ],
    ),
  );
  await store.putGroup(
    const TeachingGroup(
      id: 'group',
      classId: 'class',
      name: 'Fraction support',
      pupilIds: ['a', 'b', 'c'],
      observation: 'Adds denominators',
    ),
  );
  return store;
}

void main() {
  test(
    'all starter variants have correct answers and separate follow-up prompts',
    () {
      for (final template in teachingTemplates) {
        for (final level in ['Basic', 'Standard', 'Challenge']) {
          for (final language in ['English', 'Bahasa Melayu']) {
            for (final count in [3, 5, 8]) {
              final pack = createTeachingPack(
                template,
                difficulty: level,
                language: language,
                count: count,
              );
              expect(pack.questions.length, count);
              expect(pack.followUp.length, 2);
              expect(pack.valid, isTrue);
              expect(pack.ready, isFalse);
              final practice = pack.questions.map((q) => q.prompt).toSet();
              expect(
                pack.followUp.any((q) => practice.contains(q.prompt)),
                isFalse,
              );
              for (final item in [...pack.questions, ...pack.followUp]) {
                if (template.id == 'fraction-add') {
                  final numbers = RegExp(r'\d+')
                      .allMatches(item.prompt)
                      .map((m) => int.parse(m[0]!))
                      .toList();
                  final parts = item.answer.split('/').map(int.parse).toList();
                  final expectedNumerator =
                      numbers[0] * numbers[3] + numbers[2] * numbers[1];
                  final expectedDenominator = numbers[1] * numbers[3];
                  expect(
                    parts[0] * expectedDenominator,
                    expectedNumerator * (parts.length == 1 ? 1 : parts[1]),
                  );
                } else if (template.id == 'fraction-compare') {
                  final values = RegExp(
                    r'(\d+)/(\d+)',
                  ).allMatches(item.prompt).toList();
                  final a = int.parse(values[0][1]!) / int.parse(values[0][2]!);
                  final b = int.parse(values[1][1]!) / int.parse(values[1][2]!);
                  expect(
                    item.answer,
                    a == b
                        ? (language == 'English'
                              ? 'Equal values'
                              : 'Sama nilai')
                        : a > b
                        ? values[0][0]
                        : values[1][0],
                  );
                } else if (template.id == 'decimal-compare') {
                  final values = RegExp(
                    r'\d+\.\d+',
                  ).allMatches(item.prompt).map((m) => m[0]!).toList();
                  expect(
                    item.answer,
                    double.parse(values[0]) > double.parse(values[1])
                        ? values[0]
                        : values[1],
                  );
                } else {
                  final numbers = RegExp(r'\d+')
                      .allMatches(item.prompt)
                      .map((m) => int.parse(m[0]!))
                      .toList();
                  expect(int.parse(item.answer), numbers[0] * numbers[1] / 100);
                }
              }
            }
          }
        }
      }
    },
  );

  test(
    'roster imports preserve separate pupils and reject ambiguous columns',
    () {
      expect(parsePupilNames('Name\nAina\nBen\nAina'), ['Aina', 'Ben', 'Aina']);
      expect(parsePupilNames('ID,Name\n1,"Aina, Nur"\n2,Ben'), [
        'Aina, Nur',
        'Ben',
      ]);
      expect(parsePupilNames('ID\tName\n1\tAina\n2\tBen'), ['Aina', 'Ben']);
      expect(() => parsePupilNames('Aina,6A\nBen,6B'), throwsFormatException);
    },
  );

  test('content edits revoke approval and assignment rejects drafts', () async {
    final store = await teachingFixture(MemoryTeachingStorage());
    final ready = createTeachingPack(
      teachingTemplates.first,
    ).copyWith(ready: true);
    final edited = ready.copyWith(title: 'My edited pack');
    expect(edited.ready, isFalse);
    expect(() => store.assign(edited, store.groups.first), throwsArgumentError);
    expect(
      () => store.putPack(ready.copyWith(title: '', ready: true)),
      throwsArgumentError,
    );
  });

  test(
    'teaching snapshots and unchecked pupils survive edits, retries, and reloads',
    () async {
      final storage = MemoryTeachingStorage();
      final store = await teachingFixture(storage);
      final pack = createTeachingPack(
        teachingTemplates.first,
      ).copyWith(ready: true);
      await store.putPack(pack);
      final plan = store.assign(pack, store.groups.first);
      await store.save();
      await store.putPack(pack.copyWith(title: 'Changed after assignment'));
      await store.putGroup(
        const TeachingGroup(
          id: 'group',
          classId: 'class',
          name: 'Changed group',
          pupilIds: ['a'],
          observation: 'Another observation',
        ),
      );
      expect(plan.pack.title, 'Add unlike fractions');
      expect(plan.pupils.length, 3);
      expect(plan.groupName, 'Fraction support');
      expect(
        () => store.addCheck(
          plan.id,
          FollowUpCheck(
            at: DateTime(2026, 10, 19),
            outcomes: {'a': PupilOutcome.ready},
            note: '',
          ),
        ),
        throwsArgumentError,
      );
      await store.putIntervention(
        plan.copyWith(deliveredAt: DateTime(2026, 10, 19)),
      );
      final check = FollowUpCheck(
        at: DateTime(2026, 10, 20),
        outcomes: {'a': PupilOutcome.improving, 'b': PupilOutcome.notChecked},
        note: 'Aina explained common denominators.',
      );
      storage.fail = true;
      expect(await store.addCheck(plan.id, check), isFalse);
      expect(store.saveError, isNotNull);
      storage.fail = false;
      expect(await store.addCheck(plan.id, check), isTrue);
      final reloaded = storage.create();
      await reloaded.load();
      final history = reloaded.interventions.single;
      expect(history.checks.length, 1);
      expect(history.checkedCount, 1);
      expect(history.outcomeFor('a'), PupilOutcome.improving);
      expect(history.outcomeFor('b'), PupilOutcome.notChecked);
      expect(history.outcomeFor('c'), PupilOutcome.notChecked);
      expect(history.checkedAt('b'), isNull);
      expect(history.pack.ready, isTrue);
      expect(reloaded.packs.single.ready, isFalse);
    },
  );

  test(
    'autosaves finish in edit order and corrupt data is never overwritten',
    () async {
      String? persisted;
      final writes = <String>[];
      final store = TeachingStore(
        read: () async => null,
        write: (data) async {
          await Future<void>.delayed(const Duration(milliseconds: 1));
          persisted = data;
          writes.add(data);
        },
      );
      await store.load();
      final pack = createTeachingPack(teachingTemplates.first);
      await Future.wait([
        store.putPack(pack.copyWith(title: 'First')),
        store.putPack(pack.copyWith(title: 'Second')),
        store.putPack(pack.copyWith(title: 'Last')),
      ]);
      expect(writes.length, 3);
      expect((jsonDecode(persisted!)['packs'] as List).single['title'], 'Last');
      var wrote = false;
      final broken = TeachingStore(
        read: () async => 'invalid JSON',
        write: (_) async {
          wrote = true;
        },
      );
      await broken.load();
      expect(broken.loaded, isFalse);
      expect(broken.loadError, isNotNull);
      expect(await broken.save(), isFalse);
      expect(wrote, isFalse);
    },
  );

  test(
    'worksheet, teacher key, follow-up and report export real PDF documents',
    () async {
      final directory = Directory('build/teaching-preview');
      await directory.create(recursive: true);
      final pack = createTeachingPack(
        teachingTemplates.first,
      ).copyWith(ready: true);
      for (final kind in PackDocument.values) {
        final bytes = await buildTeachingPdf(pack, kind);
        expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
        await File('${directory.path}/${kind.name}.pdf').writeAsBytes(bytes);
      }
      final store = await teachingFixture(MemoryTeachingStorage());
      final plan = store.assign(pack, store.groups.first);
      await store.putIntervention(
        plan.copyWith(deliveredAt: DateTime(2026, 10, 19)),
      );
      await store.addCheck(
        plan.id,
        FollowUpCheck(
          at: DateTime(2026, 10, 21),
          outcomes: {'a': PupilOutcome.improving},
          note: 'Used a fraction strip example.',
        ),
      );
      final bytes = await buildInterventionReport(store.interventions.single);
      expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
      await File('${directory.path}/progress.pdf').writeAsBytes(bytes);
    },
  );
}
