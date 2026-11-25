import 'package:teachvision/features/teaching/teaching_models.dart';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/scoped_analysis.dart';
import 'package:teachvision/features/assessment/worksheet_page.dart';
import 'package:teachvision/features/assessment/year6_materials.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

void main() {
  test(
    'scoped means normalise maxima, count latest available score once and exclude missing results',
    () async {
      final store = await teachingFixture(MemoryTeachingStorage());
      final old = ClassAssessment(
        id: 'old',
        classId: 'class',
        name: 'Old',
        maximum: '50',
        pupils: store.classes.single.pupils,
        settings: store.settings,
        createdAt: DateTime(2026, 10, 1),
        results: {
          'a': const PupilResult(
            pupilId: 'a',
            status: ResultStatus.marked,
            marks: '10',
          ),
          'b': const PupilResult(
            pupilId: 'b',
            status: ResultStatus.marked,
            marks: '25',
          ),
        },
      );
      final newer = ClassAssessment(
        id: 'new',
        classId: 'class',
        name: 'New',
        maximum: '100',
        pupils: old.pupils,
        settings: store.settings,
        createdAt: DateTime(2026, 10, 2),
        results: {
          'a': const PupilResult(
            pupilId: 'a',
            status: ResultStatus.marked,
            marks: '80',
          ),
          'b': const PupilResult(pupilId: 'b', status: ResultStatus.absent),
        },
      );
      final draft = ClassAssessment(
        id: 'draft',
        classId: 'class',
        name: 'Draft',
        maximum: '100',
        pupils: old.pupils,
        settings: store.settings,
        createdAt: DateTime(2026, 10, 3),
        setupComplete: false,
        results: newer.results,
      );
      final view = ScopedAnalysis([newer, draft, old], classId: 'class');
      expect(view.latest.length, 2);
      expect(view.roster.length, 3);
      expect(view.mean, 65);
      expect(view.count(ScoreBand.priority), 0);
      expect(view.count(ScoreBand.extension), 1);
      expect(view.trend.map((v) => v.$2), [35, 80]);
      expect(ScopedAnalysis([old, newer], pupilIds: {'b'}).mean, 50);
      expect(ScopedAnalysis([old, newer], classId: 'other').latest, isEmpty);
      expect(ScopedAnalysis([old, newer], assessmentId: 'old').mean, 35);
    },
  );
  test(
    'bookmarks preserve questions, edited snapshots and teaching notes across reload',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      final p = createYearSixSkillPack('7.1.1', 'ms');
      await store.toggleBookmark(p);
      await store.toggleBookmark(p, 2);
      expect(store.bookmarks.length, 2);
      await store.putPack(p.copyWith(title: 'Edited lesson'));
      final loaded = memory.create();
      await loaded.load();
      expect(loaded.bookmarks.length, 2);
      expect(
        loaded.bookmarks.every((b) => b.pack.title == 'Edited lesson'),
        isTrue,
      );
      expect(loaded.bookmarks.first.pack.teachingNotes, isNotEmpty);
      expect(loaded.bookmarks.first.questionIndex, 2);
      await loaded.toggleBookmark(p, 2);
      expect(loaded.bookmarks.length, 1);
      expect(() => loaded.toggleBookmark(p, 99), throwsArgumentError);
    },
  );
  test(
    'worksheet compilation selects distinct questions only from selected bilingual standards',
    () {
      for (final lang in ['en', 'ms']) {
        final pack = compileYearSixWorksheet(
          ['2.1.1', '2.2.1', '2.3.1'],
          lang,
          8,
          random: Random(7),
        );
        expect(pack.valid, isTrue);
        expect(pack.ready, isFalse);
        expect(pack.skillIds.length, 3);
        expect(pack.questions.length, 8);
        expect(
          pack.questions.map((q) => q.skillId).toSet(),
          pack.skillIds.toSet(),
        );
        expect(pack.questions.map((q) => q.prompt).toSet().length, 8);
        final bank = [
          for (final c in ['2.1.1', '2.2.1', '2.3.1'])
            ...createYearSixSkillPack(c, lang).questions.map((q) => q.prompt),
        ];
        expect(pack.questions.every((q) => bank.contains(q.prompt)), isTrue);
      }
      expect(
        () => compileYearSixWorksheet(['2.1.1'], 'en', 8),
        throwsArgumentError,
      );
    },
  );
  test(
    'one mixed-worksheet question retains only its own skill and follow-up',
    () async {
      final store = await teachingFixture(MemoryTeachingStorage());
      final p = compileYearSixWorksheet(
        ['2.1.1', '2.2.1', '2.3.1'],
        'en',
        8,
        random: Random(2),
      ).copyWith(ready: true);
      final plan = store.assignTo(
        p,
        const TeachingTarget(classId: 'class'),
        questionIndex: 2,
      );
      expect(plan.pack.skillIds, [p.questions[2].skillId]);
      expect(
        plan.pack.followUp.every((q) => q.skillId == p.questions[2].skillId),
        isTrue,
      );
    },
  );
}
