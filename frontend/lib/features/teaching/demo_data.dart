import '../assessment/assessment_models.dart';
import '../assessment/curriculum_catalog.dart';
import '../assessment/year6_materials.dart';
import 'teaching_models.dart';

const teachingDemoPrefix = 'demo-v1-';
const teachingDemoVersion = 1;
final teachingDemoAssets = [
  for (final language in ['en', 'ms'])
    for (final kind in ['fraction', 'percentage', 'coordinates', 'clearer'])
      'assets/demo/$kind-$language.png',
];

class DemoEvidence {
  const DemoEvidence(this.file, this.asset);
  final EvidenceFile file;
  final String asset;
}

class TeachingDemoData {
  TeachingDemoData(this.now, this.sizes);
  final DateTime now;
  final Map<String, int> sizes;
  final classes = <TeachingClass>[];
  final assessments = <ClassAssessment>[];
  final groups = <TeachingGroup>[];
  final packs = <TeachingPack>[];
  final interventions = <TeachingIntervention>[];
  final bookmarks = <MaterialBookmark>[];
  final evidence = <DemoEvidence>[];
  late TeacherProfile profile;
  DateTime at(int offset, [int hour = 9]) =>
      DateTime(now.year, now.month, now.day + offset, hour);
  String id(String value) => '$teachingDemoPrefix$value';
  String skill(String code) =>
      curriculumSkills.firstWhere((s) => s.code == code).id;
  String tr(String lang, String en, String ms) => lang == 'ms' ? ms : en;
  EvidenceFile page(String key, String kind, String language) {
    final asset = 'assets/demo/$kind-$language.png';
    final file = EvidenceFile(
      id: id('work-$key').replaceAll('-', '_'),
      name: 'Demo marked work - $kind.png',
      mime: 'image/png',
      size: sizes[asset]!,
    );
    evidence.add(DemoEvidence(file, asset));
    return file;
  }

  TeachingPack pack(String code, String language) {
    final existing = packs
        .where(
          (p) =>
              p.templateId == 'year6-skill-$code' &&
              p.language == (language == 'ms' ? 'Bahasa Melayu' : 'English'),
        )
        .firstOrNull;
    if (existing != null) return existing;
    final value = TeachingPack.fromJson(
      createYearSixSkillPack(code, language).toJson()
        ..['id'] = id('pack-$code-$language')
        ..['ready'] = true
        ..['updatedAt'] = at(-30).toIso8601String(),
    );
    packs.add(value);
    return value;
  }

  TeachingPack question(TeachingPack value, int index) => TeachingPack.fromJson(
    value.toJson()..['questions'] = [value.questions[index].toJson()],
  );

  ScanFinding finding(String kind, String language, {bool accepted = false}) {
    final (q, code, observed, note, check) = switch (kind) {
      'percentage' => (
        'Q2',
        '2.3.3',
        '1.8 × 0.15 = 0.27 kg',
        tr(
          language,
          'Demo example: 150% was treated as 15%; identify the 100% reference and convert 150% to 1.5.',
          'Contoh demo: 150% dianggap 15%; kenal pasti rujukan 100% dan tukar 150% kepada 1.5.',
        ),
        tr(
          language,
          'Ask the pupil to show 100% and another 50% of 1.8 kg.',
          'Minta murid menunjukkan 100% dan tambahan 50% daripada 1.8 kg.',
        ),
      ),
      'coordinates' => (
        'Q3',
        '7.1.1',
        '6 − 2 = 4 m',
        tr(
          language,
          'Demo example: grid steps were counted but the 50 m scale was not applied.',
          'Contoh demo: langkah grid dikira tetapi skala 50 m tidak digunakan.',
        ),
        tr(
          language,
          'Label one grid step as 50 m, then find four steps.',
          'Label satu langkah grid sebagai 50 m, kemudian cari empat langkah.',
        ),
      ),
      _ => (
        'Q1',
        '2.1.1',
        '3/4 ÷ 1/8 = 3/4 × 1/8 = 3/32',
        tr(
          language,
          'Demo example: the divisor was multiplied without taking its reciprocal; check the meaning of fraction division.',
          'Contoh demo: pembahagi didarab tanpa salingan; semak maksud bahagi pecahan.',
        ),
        tr(
          language,
          'Use equal eighths to show how many fit into three quarters.',
          'Gunakan perlapan sama besar untuk menunjukkan bilangannya dalam tiga perempat.',
        ),
      ),
    };
    return ScanFinding(
      question: q,
      page: 1,
      observed: observed,
      interpretation: note,
      alternative: tr(
        language,
        'A copied symbol or a calculation slip could also explain the response.',
        'Simbol tersalin atau kesilapan pengiraan juga mungkin menerangkan jawapan.',
      ),
      check: check,
      skillId: skill(code),
      accepted: accepted,
    );
  }

  LearningNeed need(String code, String language, String en, String ms) =>
      LearningNeed(
        skillId: skill(code),
        note: tr(language, 'Demo observation: $en', 'Pemerhatian demo: $ms'),
      );
  Map<String, PupilResult> results(
    TeachingClass c,
    int classIndex,
    bool later,
  ) {
    final lang = c.settings!.language;
    const original = [
      28,
      34,
      39,
      40,
      55,
      62,
      69,
      70,
      78,
      86,
      92,
      100,
      0,
      47,
      58,
      66,
      74,
      82,
    ];
    const recent = [
      18,
      20,
      22,
      24,
      28,
      33,
      35,
      36,
      39,
      42,
      47,
      49,
      12,
      26,
      29,
      34,
      38,
      44,
    ];
    final output = <String, PupilResult>{};
    for (var i = 0; i < c.pupils.length; i++) {
      final p = c.pupils[i];
      if (i == 18 || (i == 19 && !later)) {
        output[p.id] = PupilResult(
          pupilId: p.id,
          status: i == 18 ? ResultStatus.absent : ResultStatus.unmarked,
          origin: 'demo',
        );
        continue;
      }
      final raw = i == 19 ? 31 : (later ? recent[i] : original[i]);
      final maximum = later ? 50 : 100;
      final score =
          (raw == 0 || raw == maximum || (!later && (raw == 40 || raw == 70)))
          ? raw
          : (raw +
                    (classIndex == 1
                        ? -2
                        : classIndex == 2
                        ? 2
                        : 0))
                .clamp(0, maximum);
      final needs = <LearningNeed>[];
      var stage = ScanStage.needed;
      final files = <EvidenceFile>[], findings = <ScanFinding>[];
      DateTime? reviewedAt;
      var note = '';
      // Clear examples of required, pending, completed and optional scan reviews.
      if ((!later && (i == 0 || i == 1)) || (i == 8) || (!later && i == 6)) {
        final kind = i == 8
            ? 'coordinates'
            : i == 6
            ? 'percentage'
            : 'fraction';
        files.add(
          page('${c.id}-${later ? 'recent' : 'baseline'}-$i', kind, lang),
        );
        findings.add(finding(kind, lang, accepted: true));
        stage = ScanStage.reviewed;
        reviewedAt = at((later ? -6 : -27) + classIndex, 14);
        note = tr(
          lang,
          'Demo teacher review: the single uploaded extract was checked. Findings apply only to the cited question, not the entire assessment.',
          'Semakan guru demo: satu petikan dimuat naik telah disemak. Dapatan terhad pada soalan dirujuk, bukan seluruh pentaksiran.',
        );
        for (final f in findings) {
          needs.add(
            LearningNeed(
              skillId: f.skillId,
              note: f.interpretation,
              origin: 'scan',
              evidence: '${f.question}, demo page 1: ${f.observed}',
            ),
          );
        }
      } else if ((!later && i == 2) || (later && i == 0)) {
        files.add(
          page('${c.id}-${later ? 'recent' : 'baseline'}-$i', 'fraction', lang),
        );
        findings.add(finding('fraction', lang));
        stage = ScanStage.awaitingReview;
      } else if (later && i == 12) {
        files.add(page('${c.id}-recent-$i', 'clearer', lang));
        stage = ScanStage.clearer;
      } else if (later && i == 7) {
        files.add(page('${c.id}-recent-$i', 'coordinates', lang));
        stage = ScanStage.uploaded;
      }
      if ([3, 4].contains(i) || (later && [1, 2].contains(i))) {
        needs.add(
          need(
            '2.1.1',
            lang,
            'Use equal-sized parts before dividing fractions.',
            'Gunakan bahagian sama besar sebelum membahagi pecahan.',
          ),
        );
      }
      if ([5, 6, 13, 19].contains(i) && !(i == 6 && !later)) {
        needs.add(
          need(
            '2.3.3',
            lang,
            'Identify the reference quantity before calculating percentages above 100%.',
            'Kenal pasti kuantiti rujukan sebelum mengira peratus melebihi 100%.',
          ),
        );
      }
      if ([7, 9].contains(i)) {
        needs.add(
          need(
            '7.1.1',
            lang,
            'Convert grid steps to metres using the supplied scale.',
            'Tukar langkah grid kepada meter menggunakan skala diberi.',
          ),
        );
      }
      if ([14, 15, 16].contains(i)) {
        needs.add(
          need(
            '3.1.2',
            lang,
            'Separate the discount from the price paid, then compare selling price with cost.',
            'Bezakan diskaun daripada harga dibayar, kemudian bandingkan harga jual dengan kos.',
          ),
        );
      }
      if (!later) {
        if (i == 4) {
          needs.add(
            need(
              '1.1.5',
              lang,
              'Keep placeholder zeros when converting decimal millions.',
              'Kekalkan sifar pemegang tempat semasa menukar perpuluhan juta.',
            ),
          );
        }
        if (i == 14) {
          needs.add(
            need(
              '5.1.1',
              lang,
              'Find the value per unit before scaling a measurement relationship.',
              'Cari nilai seunit sebelum menskalakan hubungan ukuran.',
            ),
          );
        }
        if (i == 10) {
          needs.add(
            need(
              '6.2.1',
              lang,
              'Explain why the radius is half the diameter.',
              'Jelaskan mengapa jejari ialah separuh diameter.',
            ),
          );
        }
        if (i == 17) {
          needs.add(
            need(
              '4.2.1',
              lang,
              'Track the day when a time-zone calculation crosses midnight.',
              'Jejak hari apabila pengiraan zon masa melintasi tengah malam.',
            ),
          );
        }
        if (i == 9) {
          needs.add(
            need(
              '8.1.1',
              lang,
              'Use the stated total when translating a pie-chart sector into a pupil count.',
              'Gunakan jumlah diberi apabila menukar sektor carta pai kepada bilangan murid.',
            ),
          );
        }
      }
      output[p.id] = PupilResult(
        pupilId: p.id,
        marks: '$score',
        status: ResultStatus.marked,
        origin: 'demo',
        needs: needs,
        files: files,
        findings: findings,
        stage: stage,
        reviewedAt: reviewedAt,
        reviewNote: note,
        error: stage == ScanStage.clearer
            ? tr(
                lang,
                'Demo readability example: replace the pale sample with a clearer page before analysis.',
                'Contoh kebolehbacaan demo: gantikan sampel pudar dengan halaman lebih jelas sebelum analisis.',
              )
            : files.isNotEmpty
            ? tr(
                lang,
                'Demo scan findings are prewritten examples, not results of a live AI request.',
                'Dapatan imbasan demo ialah contoh pratulisan, bukan hasil permintaan AI langsung.',
              )
            : '',
      );
    }
    return output;
  }

  String paper(String language, bool later) {
    final codes = later
        ? ['2.1.1', '2.3.3', '7.1.1', '3.1.2', '8.1.1']
        : [
            '2.1.1',
            '2.3.3',
            '7.1.1',
            '1.1.5',
            '3.1.2',
            '4.2.1',
            '5.1.1',
            '6.2.1',
            '8.1.1',
            '1.2.1',
          ];
    final first = tr(
      language,
      'Q1. Calculate 3/4 ÷ 1/8. Explain with equal-sized parts.\nQ2. Find 150% of 1.8 kg. Identify the quantity representing 100%.\nQ3. A(2,1), B(6,1); 1 grid unit = 50 m. Find the horizontal distance.',
      'Q1. Hitung 3/4 ÷ 1/8. Jelaskan dengan bahagian sama besar.\nQ2. Cari 150% daripada 1.8 kg. Kenal pasti kuantiti yang mewakili 100%.\nQ3. A(2,1), B(6,1); 1 unit grid = 50 m. Cari jarak mengufuk.',
    );
    return '${tr(language, 'DEMO ASSESSMENT — fictional work. Each question: 10 marks. Show working.', 'PENTAKSIRAN DEMO — kerja rekaan. Setiap soalan: 10 markah. Tunjukkan jalan kerja.')}\n\n$first\n${[for (var i = 3; i < codes.length; i++) 'Q${i + 1}. ${createYearSixSkillPack(codes[i], language).questions[2].prompt}'].join('\n')}';
  }

  String scheme(String language, bool later) {
    final codes = later
        ? ['2.1.1', '2.3.3', '7.1.1', '3.1.2', '8.1.1']
        : [
            '2.1.1',
            '2.3.3',
            '7.1.1',
            '1.1.5',
            '3.1.2',
            '4.2.1',
            '5.1.1',
            '6.2.1',
            '8.1.1',
            '1.2.1',
          ];
    final first = tr(
      language,
      'Q1. 6; six eighths fit into three quarters.\nQ2. 2.7 kg; 100% = 1.8 kg.',
      'Q1. 6; enam perlapan muat dalam tiga perempat.\nQ2. 2.7 kg; 100% = 1.8 kg.',
    );
    return '${tr(language, 'DEMO ANSWER SCHEME. For each question, allocate up to 6 marks for a valid method and 4 for the correct answer, units and explanation. Accept equivalent valid methods.', 'SKEMA JAWAPAN DEMO. Bagi setiap soalan, beri sehingga 6 markah untuk kaedah sah dan 4 untuk jawapan, unit serta penerangan betul. Terima kaedah setara yang sah.')}\n$first\nQ3. (6 − 2) × 50 = 200 m.\n${[for (var i = 3; i < codes.length; i++) 'Q${i + 1}. ${createYearSixSkillPack(codes[i], language).questions[2].answer}'].join('\n')}';
  }

  void build() {
    const names = [
      [
        'Alya Nabila',
        'Aiman Hakimi',
        'Siti Hana',
        'Daniel Lim',
        'Nur Iman',
        'Arif Danish',
        'Mei Ling',
        'Kavin Raj',
        'Sofia Amira',
        'Adam Firdaus',
        'Chloe Tan',
        'Irfan Azlan',
        'Puteri Aina',
        'Ryan Lee',
        'Haziq Amir',
        'Dhiya Safiya',
        'Pravin Kumar',
        'Zara Maisara',
        'Hannah Wong',
        'Luqman Faris',
      ],
      [
        'Nur Balqis',
        'Amir Izzat',
        'Sarah Irdina',
        'Hakim Rayyan',
        'Nadia Farhana',
        'Muhammad Harith',
        'Aqil Danish',
        'Aisyah Humaira',
        'Danish Iman',
        'Fatin Sofea',
        'Imran Haikal',
        'Maryam Hana',
        'Rafiq Azim',
        'Qistina Alia',
        'Syafiq Aiman',
        'Nurin Aleesya',
        'Faiz Irfan',
        'Yasmin Aqilah',
        'Anis Sabrina',
        'Zafran Adam',
      ],
      [
        'Amelia Ng',
        'Benjamin Tan',
        'Kavitha Devi',
        'Ethan Lim',
        'Nisha Priya',
        'Adrian Lee',
        'Mira Yasmin',
        'Darren Chong',
        'Shalini Raj',
        'Lucas Wong',
        'Farah Nadia',
        'Jason Teoh',
        'Harini Kumar',
        'Aaron Goh',
        'Leena Sofia',
        'Marcus Low',
        'Divya Nair',
        'Isaac Chan',
        'Nora Imani',
        'Rohan Dev',
      ],
    ];
    for (var ci = 0; ci < 3; ci++) {
      final language = ci == 1 ? 'ms' : 'en';
      final c = TeachingClass(
        id: id('class-$ci'),
        name: 'Demo · ${['6 Amanah', '6 Bestari', '6 Cemerlang'][ci]}',
        sample: true,
        settings: SchoolSettings(language: language),
        pupils: [
          for (var i = 0; i < 20; i++)
            ClassPupil(id: id('pupil-$ci-$i'), name: names[ci][i]),
        ],
      );
      classes.add(c);
      final base = ClassAssessment(
        id: id('exam-$ci-baseline'),
        classId: c.id,
        name: tr(
          language,
          'Demo · Year 6 mathematics checkpoint',
          'Demo · Semakan Matematik Tahun 6',
        ),
        maximum: '100',
        pupils: c.pupils,
        settings: c.settings!,
        createdAt: at(-28 + ci),
        completedAt: at(-28 + ci, 10),
        dueAt: at(-2 + ci, 16),
        setupComplete: true,
        setupStep: 3,
        paperText: paper(language, false),
        schemeText: scheme(language, false),
        results: results(c, ci, false),
      );
      final recent = ClassAssessment(
        id: id('exam-$ci-recent'),
        classId: c.id,
        name: tr(
          language,
          'Demo · Fractions, percentages and reasoning',
          'Demo · Pecahan, peratus dan penaakulan',
        ),
        maximum: '50',
        pupils: c.pupils,
        settings: c.settings!,
        createdAt: at(-7 + ci),
        completedAt: at(-7 + ci, 10),
        dueAt: at(2 + ci, 16),
        setupComplete: true,
        setupStep: 3,
        paperText: paper(language, true),
        schemeText: scheme(language, true),
        results: results(c, ci, true),
      );
      assessments.addAll([recent, base]);
      final members = [
        [0, 1, 3, 4],
        [5, 6, 13],
        [7, 8, 9],
        [14, 15, 16],
      ];
      final codes = ['2.1.1', '2.3.3', '7.1.1', '3.1.2'];
      final titles = language == 'ms'
          ? [
              'Bina makna bahagi pecahan',
              'Kenal pasti rujukan 100%',
              'Gunakan skala koordinat',
              'Harga, diskaun dan untung',
            ]
          : [
              'Model fraction division',
              'Identify the 100% reference',
              'Apply coordinate scales',
              'Prices, discounts and profit',
            ];
      for (var gi = 0; gi < 4; gi++) {
        final g = TeachingGroup(
          id: id('group-$ci-$gi'),
          classId: c.id,
          name: 'Demo · ${titles[gi]}',
          pupilIds: [for (final pi in members[gi]) c.pupils[pi].id],
          observation: tr(
            language,
            'Fictional temporary group based on recorded needs, not the overall score alone. Review membership after the next check.',
            'Kumpulan sementara rekaan berdasarkan keperluan direkod, bukan markah keseluruhan sahaja. Semak keahlian selepas semakan seterusnya.',
          ),
          assessmentId: base.id,
          skillId: skill(codes[gi]),
        );
        groups.add(g);
        final originalPack = pack(codes[gi], language);
        final selected = gi == 2 ? question(originalPack, 2) : originalPack;
        final recipients = [
          for (final p in c.pupils)
            if (g.pupilIds.contains(p.id)) p,
        ];
        final checks = <FollowUpCheck>[];
        if (gi == 0) {
          checks.add(
            FollowUpCheck(
              at: at(-19 + ci, 11),
              outcomes: {
                for (var i = 0; i < recipients.length; i++)
                  recipients[i].id: [
                    PupilOutcome.needsSupport,
                    PupilOutcome.improving,
                    PupilOutcome.ready,
                    PupilOutcome.improving,
                  ][i],
              },
              note: tr(
                language,
                'Demo check: use fraction strips without prompting, then explain the division sentence.',
                'Semakan demo: gunakan jalur pecahan tanpa bimbingan, kemudian jelaskan ayat bahagi.',
              ),
            ),
          );
          checks.add(
            FollowUpCheck(
              at: at(-13 + ci, 11),
              outcomes: {
                recipients[0].id: PupilOutcome.improving,
                recipients[1].id: PupilOutcome.ready,
              },
              note: tr(
                language,
                'Demo second check: two pupils were checked again; other pupils retain their previous records.',
                'Semakan demo kedua: dua murid disemak semula; murid lain mengekalkan rekod terdahulu.',
              ),
            ),
          );
        } else if (gi == 1) {
          checks.add(
            FollowUpCheck(
              at: at(-1, 11),
              outcomes: {
                recipients[0].id: PupilOutcome.improving,
                recipients[1].id: PupilOutcome.needsSupport,
              },
              note: tr(
                language,
                'Demo partial check: two pupils checked; one pupil still needs a follow-up.',
                'Semakan separa demo: dua murid disemak; seorang masih memerlukan susulan.',
              ),
            ),
          );
        }
        interventions.add(
          TeachingIntervention(
            id: id('plan-$ci-$gi'),
            groupId: g.id,
            classId: c.id,
            groupName: g.name,
            className: c.name,
            observation: g.observation,
            pupils: recipients,
            pack: TeachingPack.fromJson(selected.toJson()),
            createdAt: at(
              gi == 0
                  ? -25
                  : gi == 2
                  ? -2
                  : -6,
              16,
            ),
            deliveredAt: gi == 2
                ? null
                : at(
                    gi == 0
                        ? -24
                        : gi == 1
                        ? -5
                        : -3,
                  ),
            dueAt: at(
              gi == 0
                  ? -12
                  : gi == 1
                  ? ci - 1
                  : gi == 2
                  ? 3
                  : 2,
              15,
            ),
            checks: checks,
            assessmentId: base.id,
            skillId: g.skillId,
            assignmentKind: gi == 2 ? 'question' : 'pack',
          ),
        );
      }
      for (var wi = 0; wi < 2; wi++) {
        final p = pack(wi == 0 ? '5.1.1' : '8.1.1', language);
        final selected = wi == 1 ? question(p, 2) : p;
        interventions.add(
          TeachingIntervention(
            id: id('class-plan-$ci-$wi'),
            groupId: '',
            classId: c.id,
            groupName: c.name,
            className: c.name,
            observation: tr(
              language,
              'Demo whole-class assignment: measurement reasoning and reading data.',
              'Tugasan seluruh kelas demo: penaakulan ukuran dan pembacaan data.',
            ),
            pupils: List.of(c.pupils),
            pack: TeachingPack.fromJson(selected.toJson()),
            createdAt: at(wi == 0 ? -17 : -1),
            deliveredAt: wi == 0 ? at(-16) : null,
            dueAt: at(wi == 0 ? 1 : 5, 15),
            assignmentKind: wi == 1 ? 'question' : 'pack',
            checks: wi == 0
                ? [
                    FollowUpCheck(
                      at: at(-12, 11),
                      outcomes: {
                        for (var i = 0; i < 10; i++)
                          c.pupils[i].id: i % 3 == 0
                              ? PupilOutcome.needsSupport
                              : i % 3 == 1
                              ? PupilOutcome.improving
                              : PupilOutcome.ready,
                      },
                      note: tr(
                        language,
                        'Demo whole-class check: only ten pupils checked so far.',
                        'Semakan seluruh kelas demo: hanya sepuluh murid telah disemak.',
                      ),
                    ),
                  ]
                : [],
          ),
        );
      }
    }
    // Put a populated result first so opening Analysis immediately shows examples.
    assessments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final readyClass = classes[1];
    assessments.add(
      ClassAssessment(
        id: id('exam-ready'),
        classId: readyClass.id,
        name: 'Demo · Ulang kaji Matematik Tahun 6 — sedia untuk markah',
        maximum: '100',
        pupils: readyClass.pupils,
        settings: readyClass.settings!,
        createdAt: at(-1, 8),
        completedAt: at(-1, 9),
        dueAt: at(6, 16),
        setupComplete: true,
        setupStep: 3,
        paperText: paper('ms', false),
        schemeText: scheme('ms', false),
      ),
    );
    for (var i = 0; i < 2; i++) {
      final c = classes[i];
      assessments.add(
        ClassAssessment(
          id: id('draft-$i'),
          classId: c.id,
          name: i == 0
              ? 'Demo · Space and coordinates draft'
              : 'Demo · Draf wang dan peratus',
          maximum: '50',
          pupils: c.pupils,
          settings: c.settings!,
          createdAt: at(-2, i + 9),
          dueAt: at(7 + i, 16),
          setupComplete: false,
          setupStep: i + 1,
          paperText: i == 0
              ? 'Q1. Draw and label a circle with radius 3 cm.'
              : 'Q1. Harga beg RM120. Diskaun 15%. Cari bayaran.',
          schemeText: i == 0 ? '' : 'Q1. Diskaun RM18; bayaran RM102.',
        ),
      );
    }
    for (final (i, code) in ['2.1.1', '3.1.2', '7.1.1'].indexed) {
      final p = pack(code, i == 1 ? 'ms' : 'en');
      bookmarks.add(
        MaterialBookmark(
          key: materialBookmarkKey(p),
          pack: TeachingPack.fromJson(p.toJson()),
        ),
      );
      bookmarks.add(
        MaterialBookmark(
          key: materialBookmarkKey(p, 2),
          pack: TeachingPack.fromJson(p.toJson()),
          questionIndex: 2,
        ),
      );
    }
    profile = const TeacherProfile(
      name: 'Cikgu Nur Aina',
      email: 'aina.demo@example.com',
      school: 'SK Seri Murni (Demo)',
      phone: 'Not shared · demo profile',
      subject: 'Mathematics / Matematik',
      year: 'Year 6 / Tahun 6',
      experience: '8 years / 8 tahun',
      qualification: 'Bachelor of Education (Mathematics)',
      bio:
          'Fictional teacher profile for exploring TeachVision. All demo pupils, marks, scan findings and follow-up outcomes are examples.',
      demo: true,
    );
  }
}

TeachingDemoData createTeachingDemo(DateTime now, Map<String, int> sizes) =>
    TeachingDemoData(now, sizes)..build();
