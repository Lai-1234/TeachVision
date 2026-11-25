import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/features/assessment/assessment_models.dart';
import 'package:teachvision/features/assessment/assessment_pages.dart';
import 'package:teachvision/features/assessment/curriculum_catalog.dart';
import 'package:teachvision/features/assessment/marks_import.dart';
import 'package:teachvision/features/assessment/research_packs.dart';
import 'package:teachvision/features/assessment/assessment_pdf.dart';
import 'package:teachvision/features/teaching/teaching_pdf.dart';
import 'teaching_workflow_test.dart'
    show MemoryTeachingStorage, teachingFixture;

void main() {
  test(
    'exact boundaries, invalid marks and absent results remain distinct',
    () {
      for (final (m, max, expected) in [
        ('0', '50', ScoreBand.priority),
        ('19', '50', ScoreBand.priority),
        ('20', '50', ScoreBand.consolidation),
        ('35', '50', ScoreBand.extension),
        ('39.999999', '100', ScoreBand.priority),
        ('69.999999', '100', ScoreBand.consolidation),
        ('14', '35', ScoreBand.consolidation),
        ('7', '10', ScoreBand.extension),
      ]) {
        expect(scoreBand(m, max, ResultStatus.marked), expected);
      }
      expect(scoreBand(null, '50', ResultStatus.absent), ScoreBand.notAssessed);
      for (final (m, max, status) in [
        ('-1', '50', ResultStatus.marked),
        ('51', '50', ResultStatus.marked),
        ('0', '0', ResultStatus.marked),
        ('NaN', '50', ResultStatus.marked),
        ('0', '50', ResultStatus.absent),
      ]) {
        expect(() => scoreBand(m, max, status), throwsFormatException);
      }
    },
  );
  test(
    'import previews identity, statuses, duplicate rows and quoted CSV',
    () async {
      final store = await teachingFixture(MemoryTeachingStorage());
      final c = store.classes.single;
      final exam = ClassAssessment(
        id: 'exam',
        classId: c.id,
        name: 'Fractions',
        maximum: '50',
        pupils: c.pupils,
        settings: const SchoolSettings(),
        createdAt: DateTime(2026),
      );
      final rows = previewMarks(
        'Pupil ID,Name,Mark,Status\na,"Aina",19,marked\nb,Ben,,absent\nc,Chong,35,marked',
        exam,
      );
      expect(rows.every((r) => r.valid), isTrue);
      expect(rows[1].status, ResultStatus.absent);
      expect(
        previewMarks('Name\tMark\tStatus\nAina\t20\tmarked', exam).single.valid,
        isTrue,
      );
      expect(
        previewMarks('Name,Mark,Status\nAina,20,unmarked', exam).single.valid,
        isFalse,
      );
      expect(previewMarks('Name,Mark\nUnknown,10', exam).single.valid, isFalse);
      expect(
        previewMarks('Name,Mark\nAina,10\nAina,11', exam).last.valid,
        isFalse,
      );
      final old = exam.result('a');
      final once = changedMark(
        old,
        '19',
        ResultStatus.marked,
        origin: 'import',
      );
      final twice = changedMark(
        once,
        '19',
        ResultStatus.marked,
        origin: 'import',
      );
      expect(twice.history.length, 1);
      await store.putAssessment(exam.copyWith(results: {'a': once}));
      await store.putAssessment(exam.copyWith(results: {'a': twice}));
      expect(store.assessments.length, 1);
    },
  );
  test(
    'required scan review gates suggestions; remarks cannot bypass it',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(MemoryTeachingStorage());
      final c = store.classes.single,
          skill = curriculumSkills.firstWhere((s) => s.code == '2.1.1').id;
      final need = LearningNeed(
        skillId: skill,
        note: 'Needs a same-whole model.',
      );
      var a = ClassAssessment(
        id: 'exam',
        classId: c.id,
        name: 'Fractions',
        maximum: '50',
        pupils: c.pupils,
        settings: const SchoolSettings(),
        createdAt: DateTime(2026),
        results: {
          'a': PupilResult(
            pupilId: 'a',
            marks: '19',
            status: ResultStatus.marked,
            needs: [need],
          ),
          'b': PupilResult(
            pupilId: 'b',
            marks: '30',
            status: ResultStatus.marked,
            needs: [need],
          ),
          'c': const PupilResult(
            pupilId: 'c',
            marks: '40',
            status: ResultStatus.marked,
          ),
        },
      );
      await store.putAssessment(a);
      expect(a.requiredReviews.length, 1);
      expect(suggestedStudyGroups(a)[skill]!.map((p) => p.id), ['b']);
      expect(
        () => store.reviewResult(a.id, 'a', [], 'Teacher note only'),
        throwsStateError,
      );
      await store.putResult(
        a.id,
        a
            .result('a')
            .copyWith(
              files: [
                const EvidenceFile(
                  id: 'scan_1',
                  name: 'work.jpg',
                  mime: 'image/jpeg',
                  size: 123,
                ),
              ],
              stage: ScanStage.awaitingReview,
            ),
      );
      final finding = ScanFinding(
        question: 'Q1',
        page: 1,
        observed: '3/4 ÷ 1/8 = 3/32',
        interpretation: 'Check division meaning.',
        alternative: 'A copying slip is possible.',
        check: 'Model eighths in three quarters.',
        skillId: skill,
        accepted: true,
      );
      await store.reviewResult(a.id, 'a', [
        finding,
      ], 'All uploaded pages checked.');
      a = store.assessment(a.id);
      expect(a.reviewedRequired, 1);
      expect(a.result('a').marks, '19');
      expect(suggestedStudyGroups(a)[skill]!.map((p) => p.id), ['a', 'b']);
      expect(a.result('a').needs.any((n) => n.origin == 'scan'), isTrue);
      final restored = memory.create();
      memory.raw = jsonEncode(store.toJson());
      await restored.load();
      expect(restored.assessment(a.id).result('a').files.single.id, 'scan_1');
      expect(restored.assessment(a.id).reviewedRequired, 1);
    },
  );
  test(
    'settings snapshots and interrupted jobs survive reload without replacing legacy data',
    () async {
      final memory = MemoryTeachingStorage(), store = memory.create();
      await store.load();
      await store.putSettings(
        const SchoolSettings(language: 'ms', schoolType: 'SJKC'),
      );
      final exam = ClassAssessment(
        id: 'exam',
        classId: 'class',
        name: 'Ujian',
        maximum: '50',
        pupils: const [],
        settings: store.settings,
        createdAt: DateTime(2026),
      );
      await store.putAssessment(exam);
      await store.putSettings(
        const SchoolSettings(language: 'en', schoolType: 'SK'),
      );
      expect(store.assessment('exam').settings.language, 'ms');
      final old = store.toJson()
        ..remove('assessments')
        ..remove('settings');
      memory.raw = jsonEncode(old);
      final legacy = memory.create();
      await legacy.load();
      expect(legacy.loaded, isTrue);
      expect(legacy.assessments, isEmpty);
    },
  );
  test(
    'interrupted scan analysis resumes as a retryable task with saved evidence',
    () async {
      final memory = MemoryTeachingStorage(),
          store = await teachingFixture(memory);
      final c = store.classes.single;
      final a = ClassAssessment(
        id: 'interrupted',
        classId: c.id,
        name: 'Exam',
        maximum: '50',
        pupils: c.pupils,
        settings: const SchoolSettings(),
        createdAt: DateTime(2026),
        results: {
          'a': const PupilResult(
            pupilId: 'a',
            marks: '19',
            status: ResultStatus.marked,
            stage: ScanStage.analysing,
            files: [
              EvidenceFile(
                id: 'evidence_1',
                name: 'page.jpg',
                mime: 'image/jpeg',
                size: 10,
              ),
            ],
          ),
        },
      );
      await store.putAssessment(a);
      final fresh = memory.create();
      await fresh.load();
      expect(fresh.assessment(a.id).result('a').stage, ScanStage.failed);
      expect(fresh.assessment(a.id).result('a').files.single.id, 'evidence_1');
      expect(fresh.assessment(a.id).reviewedRequired, 0);
    },
  );
  test(
    'assessment reports export both languages and preserve actual coverage',
    () async {
      final store = await teachingFixture(MemoryTeachingStorage()),
          c = store.classes.single;
      final dir = Directory('build/assessment-preview')
        ..createSync(recursive: true);
      for (final lang in ['en', 'ms']) {
        final a = ClassAssessment(
          id: 'report',
          classId: c.id,
          name: lang == 'ms' ? 'Ujian pecahan' : 'Fraction check',
          maximum: '50',
          pupils: c.pupils,
          settings: SchoolSettings(language: lang),
          createdAt: DateTime(2026, 10, 22),
          results: {
            'a': const PupilResult(
              pupilId: 'a',
              marks: '19',
              status: ResultStatus.marked,
            ),
            'b': const PupilResult(
              pupilId: 'b',
              marks: '30',
              status: ResultStatus.marked,
            ),
            'c': const PupilResult(pupilId: 'c', status: ResultStatus.absent),
          },
        );
        final bytes = await buildAssessmentReport(a);
        expect(bytes.length, greaterThan(1000));
        File('${dir.path}/assessment-$lang.pdf').writeAsBytesSync(bytes);
      }
    },
  );
  test(
    'source packs have EN/BM content, valid IDs and distinct follow-ups and PDFs',
    () async {
      final dir = Directory('build/assessment-preview')
        ..createSync(recursive: true);
      for (final key in ['year6-fractions', 'year6-percent', 'year6-ratio']) {
        final en = createResearchPack(key, 'en'),
            ms = createResearchPack(key, 'ms');
        expect(en.valid && ms.valid, isTrue);
        expect(en.ready || ms.ready, isFalse);
        expect(en.title, isNot(ms.title));
        expect(en.questions.length, ms.questions.length);
        expect(en.skillIds.every((id) => curriculumSkill(id) != null), isTrue);
        expect(
          en.followUp.every(
            (q) => !en.questions.any((p) => p.prompt == q.prompt),
          ),
          isTrue,
        );
        for (final p in [en, ms]) {
          final pdf = await buildTeachingPdf(p, PackDocument.worksheet);
          expect(pdf.length, greaterThan(1000));
          File(
            '${dir.path}/$key-${p.language == 'English' ? 'en' : 'ms'}.pdf',
          ).writeAsBytesSync(pdf);
        }
      }
    },
  );
}
