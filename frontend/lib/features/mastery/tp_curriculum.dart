import '../assessment/curriculum_catalog.dart';

const pbdGuideUrl =
    'https://moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/Panduan%20Pelaksanaan%20Pentaksiran%20Bilik%20Darjah%20Edisi%202%20-%202019.pdf';
const pbsGuideUrl =
    'https://www.moe.gov.my/storage/files/shares/pekeliling_dan_garis_panduan/Panduan%20Pengurusan%20PBS%20Edisi%201%20Tahun%202025.pdf';
const tpReferenceVersion = 'KSSR2017-Y6-TP-paraphrases-2026-11-15';

/// Concise app paraphrases, checked against the preserved KPM/BPK DSKPs.
/// These are reference aids, never a scoring algorithm or a complete overall rubric.
class TpTopic {
  const TpTopic(
    this.code,
    this.en,
    this.ms,
    this.enPage,
    this.msPage,
    this.basicEn,
    this.basicMs,
  );
  final String code, en, ms;
  final int enPage, msPage;
  final List<String> basicEn, basicMs;
  String label(String language) => '$code.0 ${language == 'ms' ? ms : en}';
  String get reference =>
      'KPM/BPK, DSKP KSSR (Semakan 2017) Mathematics Year 6, EN p.$enPage / BM p.$msPage';
  Iterable<CurriculumSkill> get skills =>
      curriculumSkills.where((s) => s.code.startsWith('$code.'));
  String descriptor(int level, String language) {
    if (level < 1 || level > 6) throw ArgumentError('TP must be 1–6.');
    if (level <= 3) return (language == 'ms' ? basicMs : basicEn)[level - 1];
    final topic = language == 'ms' ? ms.toLowerCase() : en.toLowerCase();
    return switch (level) {
      4 =>
        language == 'ms'
            ? 'Menyelesaikan masalah harian rutin berkaitan $topic.'
            : 'Solve routine everyday problems involving $topic.',
      5 =>
        language == 'ms'
            ? 'Menggunakan pelbagai strategi untuk masalah harian rutin berkaitan $topic.'
            : 'Use different strategies to solve routine everyday problems involving $topic.',
      _ =>
        language == 'ms'
            ? 'Menyelesaikan masalah harian bukan rutin berkaitan $topic secara kreatif dan inovatif.'
            : 'Solve non-routine everyday problems involving $topic creatively and innovatively.',
    };
  }
}

const tpTopics = [
  TpTopic(
    '1',
    'Whole numbers and basic operations',
    'Nombor bulat dan operasi asas',
    30,
    34,
    [
      'State and represent numbers up to 10 million, including fractional and decimal millions.',
      'Explain basic and mixed-operation steps; convert whole numbers and fractional or decimal millions.',
      'Classify primes and composites within 100, identify patterns, and justify basic/mixed operations including unknowns.',
    ],
    [
      'Menyatakan dan mewakilkan nombor hingga 10 juta, termasuk pecahan dan perpuluhan juta.',
      'Menerangkan langkah operasi asas dan bergabung; menukar nombor bulat, pecahan juta dan perpuluhan juta.',
      'Mengelaskan nombor perdana dan gubahan hingga 100, menentukan pola serta mewajarkan operasi termasuk anu.',
    ],
  ),
  TpTopic(
    '2',
    'Fractions, decimals and percentages',
    'Pecahan, perpuluhan dan peratus',
    34,
    38,
    [
      'Read basic and mixed-operation number sentences involving whole numbers, fractions, decimals and percentages.',
      'Convert decimals and percentages above 100%; explain operation steps with or without brackets.',
      'Solve and justify basic/mixed operations; find percentage quantities above 100% and reverse decimal/percentage calculations.',
    ],
    [
      'Membaca ayat matematik operasi asas dan bergabung melibatkan nombor bulat, pecahan, perpuluhan dan peratus.',
      'Menukar perpuluhan dan peratus melebihi 100%; menerangkan langkah operasi dengan atau tanpa kurungan.',
      'Menyelesaikan dan mewajarkan operasi; menentukan kuantiti peratus melebihi 100% dan pengiraan songsang perpuluhan/peratus.',
    ],
  ),
  TpTopic(
    '3',
    'Money',
    'Wang',
    37,
    41,
    [
      'Recognise financial terms and documents, including prices, profit/loss, discounts, assets, liabilities, interest and tax.',
      'Explain financial terms and documents, and why insurance and takaful matter.',
      'Calculate and justify profit, loss, discounts, rebates, interest, dividends and service tax.',
    ],
    [
      'Mengenal istilah dan dokumen kewangan termasuk harga, untung/rugi, diskaun, aset, liabiliti, faedah dan cukai.',
      'Menerangkan istilah dan dokumen kewangan serta kepentingan insurans dan takaful.',
      'Mengira dan mewajarkan untung, rugi, diskaun, rebat, faedah, dividen dan cukai perkhidmatan.',
    ],
  ),
  TpTopic(
    '4',
    'Time',
    'Masa dan waktu',
    41,
    45,
    [
      'Recognise time zones.',
      'Explain the time difference between cities in different time zones.',
      'Determine the time between cities in different time zones.',
    ],
    [
      'Mengenal zon masa.',
      'Menerangkan perbezaan waktu antara bandar dalam zon masa berlainan.',
      'Menentukan waktu antara bandar dalam zon masa berlainan.',
    ],
  ),
  TpTopic(
    '5',
    'Measurement',
    'Ukuran dan sukatan',
    45,
    49,
    [
      'State quantities of measurements.',
      'Explain relationships between two measurement quantities.',
      'Construct and justify number sentences from measurement word problems.',
    ],
    [
      'Menyatakan kuantiti ukuran dan sukatan.',
      'Menerangkan hubungan antara dua kuantiti ukuran dan sukatan.',
      'Membina dan mewajarkan ayat matematik daripada masalah berayat ukuran dan sukatan.',
    ],
  ),
  TpTopic(
    '6',
    'Space',
    'Ruang',
    49,
    53,
    [
      'Identify and label centre, diameter, radius and interior angles.',
      'Explain centre, diameter, radius and interior angles.',
      'Draw regular polygons up to eight sides, measure interior angles, construct angles and draw circles.',
    ],
    [
      'Mengenal dan melabel pusat, diameter, jejari dan sudut pedalaman.',
      'Menerangkan pusat, diameter, jejari dan sudut pedalaman.',
      'Melukis poligon sekata hingga lapan sisi, mengukur sudut pedalaman, membina sudut dan melukis bulatan.',
    ],
  ),
  TpTopic(
    '7',
    'Coordinates, ratio and proportion',
    'Koordinat, nisbah dan kadaran',
    53,
    57,
    [
      'Read scales and state the ratio between two quantities.',
      'Explain representing ratios, finding quantities from ratios, and horizontal/vertical distances.',
      'Simplify ratios, find proportionate quantities and calculate horizontal/vertical distances using a scale.',
    ],
    [
      'Membaca skala dan menyatakan nisbah dua kuantiti.',
      'Menerangkan perwakilan nisbah, kuantiti berdasarkan nisbah dan jarak mengufuk/menegak.',
      'Memudahkan nisbah, menentukan kuantiti berkadaran dan mengira jarak mengufuk/menegak menggunakan skala.',
    ],
  ),
  TpTopic(
    '8',
    'Data handling and likelihood',
    'Pengurusan data dan kebolehjadian',
    57,
    61,
    [
      'State whether an event can or cannot occur.',
      'Describe and justify likelihood from impossible to certain.',
      'Complete pie charts with degrees from quantities and interpret the data.',
    ],
    [
      'Menyatakan sama ada sesuatu peristiwa boleh atau tidak boleh berlaku.',
      'Menerangkan dan mewajarkan kebolehjadian daripada mustahil hingga pasti.',
      'Melengkapkan carta pai dalam darjah berdasarkan kuantiti dan mentafsir data.',
    ],
  ),
];

TpTopic? tpTopic(String? code) =>
    tpTopics.where((t) => t.code == code).firstOrNull;
String contentStandardCode(CurriculumSkill s) =>
    s.code.split('.').take(2).join('.');

const overallTpReference =
    'KPM PBD Guide 2019, sections 3.4 and 4; KPM PBS Guide 2025, pp.40–42; DSKP Mathematics Year 6 EN pp.21–25 / BM pp.23–28';
