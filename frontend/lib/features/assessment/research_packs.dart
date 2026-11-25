import '../teaching/teaching_models.dart';
import 'year6_materials.dart';

String? researchPackForSkill(String? id) => switch (id?.split('SP').last) {
  '2.1.1' => 'year6-fractions',
  '2.3.1' || '2.3.2' || '2.3.3' || '2.5.1' => 'year6-percent',
  '7.2.1' || '7.3.1' || '7.4.1' => 'year6-ratio',
  final code when yearSixLessons.any((l) => l.code == code) =>
    'year6-skill-$code',
  _ => null,
};

TeachingPack createResearchPack(String key, String language) {
  if (key.startsWith('year6-skill-')) {
    return createYearSixSkillPack(
      key.substring('year6-skill-'.length),
      language,
    );
  }
  final ms = language == 'ms' || language == 'Bahasa Melayu';
  String t(String en, String bm) => ms ? bm : en;
  final List<PracticeItem> questions, follow;
  final String title, topic, explanation, example, level, observation, source;
  final List<String> codes;
  switch (key) {
    case 'year6-fractions':
      title = t(
        'Equal parts before fraction division',
        'Bahagian sama besar sebelum bahagi pecahan',
      );
      topic = t(
        'Fractions, decimals and percentages',
        'Pecahan, perpuluhan dan peratus',
      );
      level = 'Basic';
      codes = ['2.1.1'];
      observation = t(
        'Check equal-sized units and the meaning of division.',
        'Semak unit sama besar dan maksud bahagi.',
      );
      explanation = t(
        'Keep the reference whole the same size. Division asks how many groups of the divisor fit into the quantity. Start by shading 3/4 on a four-part strip, then show the same amount as 6/8 on an equal-length strip. If equal parts are not secure, practise this bridge first.',
        'Gunakan keseluruhan yang sama saiz. Pembahagian mencari bilangan kumpulan pembahagi dalam kuantiti itu. Lorek 3/4 pada jalur empat bahagian, kemudian wakilkan sebagai 6/8 pada jalur sama panjang. Kukuhkan bahagian sama besar dahulu jika perlu.',
      );
      example = t(
        'A ribbon is 3/4 m long. Each piece is 1/8 m long. How many pieces?\n3/4 = 6/8. Six groups of 1/8 fit into 6/8.\n3/4 ÷ 1/8 = 6 pieces, not 6 m.\nCheck: 6 × 1/8 m = 3/4 m.\nDraw one equal-length strip split into 8 equal parts and shade 6.',
        'Reben sepanjang 3/4 m dipotong kepada kepingan sepanjang 1/8 m. Berapa keping?\n3/4 = 6/8. Enam kumpulan 1/8 terdapat dalam 6/8.\n3/4 ÷ 1/8 = 6 keping, bukan 6 m.\nSemak: 6 × 1/8 m = 3/4 m.\nLukis jalur dibahagi kepada 8 bahagian sama besar dan lorek 6.',
      );
      questions = const [
        PracticeItem('1/2 ÷ 1/8 = ____', '4'),
        PracticeItem('3/5 ÷ 1/10 = ____', '6'),
        PracticeItem('1 1/2 ÷ 1/4 = ____', '6'),
        PracticeItem('2 ÷ 2/5 = ____', '5'),
        PracticeItem('2/3 ÷ 1/6 = ____', '4'),
      ];
      follow = [
        const PracticeItem('5/8 ÷ 1/8 = ____', '5'),
        const PracticeItem('1 1/4 ÷ 1/4 = ____', '5'),
        PracticeItem(
          t(
            'Draw why 1/2 ÷ 1/4 = 2. Keep the whole the same size.',
            'Lukis sebab 1/2 ÷ 1/4 = 2. Kekalkan saiz keseluruhan.',
          ),
          t(
            'Two quarters fit inside one half of the same whole.',
            'Dua perempat terdapat dalam satu perdua keseluruhan yang sama.',
          ),
        ),
      ];
      source =
          'Adapted from supplied research F01-v1; KSSR Year 6 SP 2.1.1; BM DSKP p.36 / EN p.32. Original prototype; teacher review required.';
    case 'year6-percent':
      title = t(
        'Identify 100% before calculating',
        'Kenal pasti 100% sebelum mengira',
      );
      topic = t(
        'Fractions, decimals and percentages',
        'Pecahan, perpuluhan dan peratus',
      );
      level = 'Standard';
      codes = ['2.3.1', '2.3.2', '2.3.3', '2.5.1'];
      observation = t(
        'Check the reference quantity rather than only the calculation.',
        'Semak kuantiti rujukan, bukan pengiraan sahaja.',
      );
      explanation = t(
        'First identify the quantity representing 100%. Percent means per hundred. 125% = 100% + 25% = 1.25, so 125% of a positive quantity is greater than that quantity. Model 2.4 L as four equal parts of 0.6 L, then add one equal part.',
        'Tentukan kuantiti yang mewakili 100% dahulu. Peratus bermaksud bagi setiap seratus. 125% = 100% + 25% = 1.25. Maka, 125% daripada kuantiti positif lebih besar daripada kuantiti asal. Wakilkan 2.4 L sebagai empat bahagian 0.6 L, kemudian tambah satu bahagian sama besar.',
      );
      example = t(
        'One batch uses 2.4 L of water. A new batch needs 125% of that amount.\n100% = 2.4 L; 25% = 2.4 ÷ 4 = 0.6 L.\n125% = 2.4 + 0.6 = 3.0 L.\nAnother method: 1.25 × 2.4 = 3.0 L.\nReverse check: 3.0 ÷ 2.4 × 100% = 125%. The reference stays 2.4 L.',
        'Satu bancuhan menggunakan 2.4 L air. Bancuhan baharu memerlukan 125% daripada jumlah itu.\n100% = 2.4 L; 25% = 2.4 ÷ 4 = 0.6 L.\n125% = 2.4 + 0.6 = 3.0 L.\nCara lain: 1.25 × 2.4 = 3.0 L.\nSemak: 3.0 ÷ 2.4 × 100% = 125%. Rujukan kekal 2.4 L.',
      );
      questions = [
        PracticeItem(
          t('Convert 1.4 to a percentage.', 'Tukar 1.4 kepada peratus.'),
          '140%',
        ),
        PracticeItem(
          t('Convert 175% to a decimal.', 'Tukar 175% kepada perpuluhan.'),
          '1.75',
        ),
        PracticeItem(
          t('Find 150% of 1.6 kg.', 'Cari 150% daripada 1.6 kg.'),
          '2.4 kg',
        ),
        PracticeItem(
          t(
            'What percentage of 2.4 L is 3.0 L?',
            '3.0 L ialah berapa peratus daripada 2.4 L?',
          ),
          '125%',
        ),
        const PracticeItem('135% - 25% = ____', '110%'),
        PracticeItem(
          t('Find 125% of 3.2 L.', 'Cari 125% daripada 3.2 L.'),
          '4.0 L',
        ),
      ];
      follow = [
        PracticeItem(
          t('Find 175% of 1.2 L.', 'Cari 175% daripada 1.2 L.'),
          '2.1 L',
        ),
        PracticeItem(
          t(
            'What percentage of 2.0 L is 2.6 L? Identify 100%.',
            '2.6 L ialah berapa peratus daripada 2.0 L? Nyatakan 100%.',
          ),
          t('130%; 2.0 L is 100%.', '130%; 2.0 L ialah 100%.'),
        ),
        PracticeItem(
          t(
            'Convert 1.35 to percent. Explain why it exceeds 100%.',
            'Tukar 1.35 kepada peratus. Jelaskan sebab melebihi 100%.',
          ),
          t(
            '135%; 1.35 is more than one whole.',
            '135%; 1.35 melebihi satu keseluruhan.',
          ),
        ),
      ];
      source =
          'Adapted from supplied research C01-v1; KSSR Year 6 SP 2.3.1-2.3.3, 2.5.1; BM pp.36-37 / EN pp.32-33. Teacher review required.';
    case 'year6-ratio':
      title = t(
        'Ratio, constraints and two methods',
        'Nisbah, kekangan dan dua kaedah',
      );
      topic = t(
        'Coordinates, ratio and proportion',
        'Koordinat, nisbah dan kadaran',
      );
      level = 'Challenge';
      codes = ['7.2.1', '7.3.1', '7.4.1'];
      observation = t(
        'Check equal scaling and both supply constraints.',
        'Semak faktor skala sama dan kedua-dua kekangan bekalan.',
      );
      explanation = t(
        'Preserve a ratio by multiplying or dividing both quantities by the same factor. A red:blue ratio of 2:3 has five equal parts altogether. For complete packs, check both colour supplies; do not round up to an impossible pack.',
        'Kekalkan nisbah dengan mendarab atau membahagi kedua-dua kuantiti dengan faktor sama. Nisbah merah:biru 2:3 mempunyai lima bahagian sama besar. Bagi pek lengkap, semak bekalan kedua-dua warna; jangan bundar ke atas kepada pek yang mustahil.',
      );
      example = t(
        '40 counters have red:blue ratio 2:3.\nOne part = 40 ÷ 5 = 8. Red = 16; blue = 24. Check the total and ratio.\nChallenge: each pack needs 3 red and 5 blue. With 23 red and 37 blue, how many complete packs?\n7 packs use 21 red and 35 blue; 2 of each remain. Eight packs need 24 red and 40 blue, so are impossible. Show a table as a second method.',
        '40 kaunter mempunyai nisbah merah:biru 2:3.\nSatu bahagian = 40 ÷ 5 = 8. Merah = 16; biru = 24. Semak jumlah dan nisbah.\nCabaran: setiap pek memerlukan 3 merah dan 5 biru. Dengan 23 merah dan 37 biru, berapa pek lengkap?\n7 pek menggunakan 21 merah dan 35 biru; baki 2 setiap warna. Lapan pek memerlukan 24 merah dan 40 biru, maka mustahil. Tunjukkan jadual sebagai kaedah kedua.',
      );
      questions = [
        PracticeItem(t('Simplify 12:20.', 'Ringkaskan 12:20.'), '3:5'),
        PracticeItem(
          t(
            'Total 64, red:blue = 3:5. Find both quantities.',
            'Jumlah 64, merah:biru = 3:5. Cari kedua-dua kuantiti.',
          ),
          t('24 red, 40 blue.', '24 merah, 40 biru.'),
        ),
        PracticeItem(
          t(
            'Red:blue = 3:5. Blue is 30. Find red.',
            'Merah:biru = 3:5. Biru ialah 30. Cari merah.',
          ),
          '18',
        ),
        PracticeItem(
          t(
            '23 red and 37 blue. Each pack needs 3 red and 5 blue. Find the fewest additions to use every counter.',
            '23 merah dan 37 biru. Setiap pek memerlukan 3 merah dan 5 biru. Cari tambahan minimum supaya semua kaunter digunakan.',
          ),
          t(
            'Add 1 red and 3 blue: 8 packs, 4 additions.',
            'Tambah 1 merah dan 3 biru: 8 pek, 4 tambahan.',
          ),
        ),
      ];
      follow = [
        PracticeItem(
          t(
            'Each pack needs 4 red and 3 blue. There are 31 red and 24 blue. Find maximum packs, leftovers and justify.',
            'Setiap pek memerlukan 4 merah dan 3 biru. Ada 31 merah dan 24 biru. Cari pek maksimum, baki dan alasan.',
          ),
          t(
            '7 packs; 3 red and 3 blue remain. Eight packs need 32 red.',
            '7 pek; baki 3 merah dan 3 biru. Lapan pek memerlukan 32 merah.',
          ),
        ),
        PracticeItem(
          t(
            'Split 42 counters in red:blue ratio 4:3.',
            'Bahagi 42 kaunter dalam nisbah merah:biru 4:3.',
          ),
          t('24 red, 18 blue.', '24 merah, 18 biru.'),
        ),
      ];
      source =
          'Adapted from supplied research E01-v1; KSSR Year 6 SP 7.2.1, 7.3.1, 7.4.1; BM p.56 / EN p.52. Original prototype; teacher review required.';
    default:
      throw ArgumentError('Unknown research pack.');
  }
  return TeachingPack(
    id: teachingId('pack'),
    templateId: key,
    title: title,
    topic: topic,
    difficulty: level,
    language: ms ? 'Bahasa Melayu' : 'English',
    observation: observation,
    explanation: explanation,
    example: example,
    questions: questions,
    followUp: follow,
    updatedAt: DateTime.now(),
    skillIds: codes.map((c) => 'MY-MATH-Y6-KSSR2017-SP$c').toList(),
    sourceNote: source,
  );
}
