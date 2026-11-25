import 'teaching_models.dart';
import '../assessment/research_packs.dart';

class PackTemplate {
  const PackTemplate(
    this.id,
    this.topic,
    this.title,
    this.observation,
    this.explanation,
    this.example,
    this.msTitle,
    this.msExplanation,
    this.msExample,
  );
  final String id, topic, title, observation, explanation, example;
  final String msTitle, msExplanation, msExample;
}

const teachingTemplates = [
  PackTemplate(
    'fraction-add',
    'Fractions',
    'Add unlike fractions',
    'Adds the denominators when adding fractions',
    'The denominator describes the size of each part. Make the parts the same size before adding. Find a common denominator, rename both fractions, then add the numerators. Keep the common denominator and simplify.',
    '1/2 + 1/3\nCommon denominator: 6\n1/2 = 3/6 and 1/3 = 2/6\n3/6 + 2/6 = 5/6\nCheck: the result is greater than 1/2 and less than 1.',
    'Tambah pecahan berlainan penyebut',
    'Penyebut menunjukkan saiz setiap bahagian. Samakan penyebut sebelum menambah. Tukar kepada pecahan setara, tambah pengangka, kekalkan penyebut dan ringkaskan jawapan.',
    '1/2 + 1/3\nPenyebut sepunya: 6\n1/2 = 3/6 dan 1/3 = 2/6\n3/6 + 2/6 = 5/6\nSemak: jawapan lebih daripada 1/2 dan kurang daripada 1.',
  ),
  PackTemplate(
    'fraction-compare',
    'Fractions',
    'Compare fractions',
    'Assumes a larger denominator always means a larger fraction',
    'Compare equal-sized wholes. For unit fractions, more equal parts means smaller pieces. For other fractions, use equivalent fractions with a common denominator to compare their sizes.',
    'Compare 1/3 and 1/5.\n1/3 = 5/15 and 1/5 = 3/15.\n5/15 is greater than 3/15, so 1/3 is greater than 1/5.',
    'Bandingkan pecahan',
    'Bandingkan keseluruhan yang sama saiz. Bagi pecahan unit, lebih banyak bahagian sama besar bermaksud setiap bahagian lebih kecil. Gunakan penyebut sepunya untuk membandingkan pecahan lain.',
    'Bandingkan 1/3 dan 1/5.\n1/3 = 5/15 dan 1/5 = 3/15.\n5/15 lebih besar daripada 3/15. Maka, 1/3 lebih besar daripada 1/5.',
  ),
  PackTemplate(
    'decimal-compare',
    'Decimals',
    'Compare decimal values',
    'Compares decimal digits as whole numbers',
    'Line up the decimal points. Compare from the largest place value first. Adding zeros at the end of a decimal does not change its value. The number with more decimal digits is not necessarily larger.',
    'Compare 0.8 and 0.35.\nWrite 0.8 as 0.80.\n80 hundredths is greater than 35 hundredths.\nTherefore, 0.8 is greater than 0.35.',
    'Bandingkan nilai perpuluhan',
    'Selarikan titik perpuluhan. Bandingkan bermula dengan nilai tempat terbesar. Menambah sifar di hujung perpuluhan tidak mengubah nilainya. Lebih banyak digit perpuluhan tidak semestinya bermaksud nilai lebih besar.',
    'Bandingkan 0.8 dan 0.35.\nTulis 0.8 sebagai 0.80.\n80 perseratus lebih besar daripada 35 perseratus.\nMaka, 0.8 lebih besar daripada 0.35.',
  ),
  PackTemplate(
    'percentage',
    'Percentages',
    'Find a percentage of a quantity',
    'Uses the percentage number as the amount without considering the whole',
    'Percent means out of 100. Identify the whole quantity first. Find 1% by dividing the whole by 100, then multiply by the required percentage. Check that a percentage below 100% gives less than the whole.',
    'Find 25% of 80.\n1% of 80 = 80 / 100 = 0.8.\n25% of 80 = 25 x 0.8 = 20.\nCheck: 25% is one quarter, and 80 / 4 = 20.',
    'Cari peratus daripada kuantiti',
    'Peratus bermaksud daripada 100. Kenal pasti kuantiti keseluruhan. Bahagikan kuantiti dengan 100 untuk mencari 1%, kemudian darab dengan peratus yang diperlukan. Peratus kurang daripada 100% menghasilkan nilai kurang daripada keseluruhan.',
    'Cari 25% daripada 80.\n1% daripada 80 = 80 / 100 = 0.8.\n25% daripada 80 = 25 x 0.8 = 20.\nSemak: 25% ialah satu perempat, dan 80 / 4 = 20.',
  ),
];

String fractionAnswer(int n, int d) {
  final divisor = n.gcd(d);
  n ~/= divisor;
  d ~/= divisor;
  return d == 1 ? '$n' : '$n/$d';
}

TeachingPack createTeachingPack(
  PackTemplate template, {
  String difficulty = 'Standard',
  String language = 'English',
  int count = 5,
}) {
  if (template.id.startsWith('year6-')) {
    return createResearchPack(template.id, language);
  }
  if (![3, 5, 8].contains(count)) {
    throw ArgumentError('Choose 3, 5, or 8 questions.');
  }
  if (!['Basic', 'Standard', 'Challenge'].contains(difficulty)) {
    throw ArgumentError('Unknown difficulty.');
  }
  if (!['English', 'Bahasa Melayu'].contains(language)) {
    throw ArgumentError('Unknown language.');
  }
  final ms = language == 'Bahasa Melayu';
  final level = ['Basic', 'Standard', 'Challenge'].indexOf(difficulty);
  final questions = <PracticeItem>[];
  for (var i = 0; i < count + 2; i++) {
    if (template.id == 'fraction-add') {
      const denominators = [
        [
          (2, 4),
          (3, 6),
          (2, 6),
          (4, 8),
          (3, 9),
          (5, 10),
          (2, 8),
          (4, 12),
          (3, 12),
          (5, 15),
        ],
        [
          (2, 3),
          (3, 4),
          (4, 6),
          (5, 10),
          (3, 8),
          (4, 5),
          (6, 8),
          (2, 5),
          (3, 5),
          (4, 10),
        ],
        [
          (6, 8),
          (4, 9),
          (5, 12),
          (8, 10),
          (6, 9),
          (8, 12),
          (5, 8),
          (9, 12),
          (6, 10),
          (7, 14),
        ],
      ];
      final (a, b) = denominators[level][i];
      final n = level == 2 ? 2 + (i % 3) : 1;
      final m = level == 0 ? 1 : 1 + (i % 2);
      questions.add(
        PracticeItem(
          '$n/$a + $m/$b = ____',
          fractionAnswer(n * b + m * a, a * b),
        ),
      );
    } else if (template.id == 'fraction-compare') {
      const denominators = [
        (3, 5),
        (4, 6),
        (5, 8),
        (2, 7),
        (6, 9),
        (3, 8),
        (4, 7),
        (5, 9),
        (3, 7),
        (4, 9),
      ];
      final (a, b) = denominators[i];
      final n = level == 0 ? 1 : 1 + (i % 2);
      final m = level == 2 ? 2 + (i % 3) : n;
      final first = '$n/$a', second = '$m/$b';
      final comparison = (n * b).compareTo(m * a);
      final answer = comparison == 0
          ? (ms ? 'Sama nilai' : 'Equal values')
          : comparison > 0
          ? first
          : second;
      final reverse = i.isOdd;
      final pair = reverse ? '$second, $first' : '$first, $second';
      questions.add(
        PracticeItem(
          ms
              ? 'Yang manakah lebih besar: $pair? Terangkan.'
              : 'Which is greater: $pair? Explain.',
          answer,
        ),
      );
    } else if (template.id == 'decimal-compare') {
      const pairs = [
        [
          ('0.8', '0.35'),
          ('0.6', '0.45'),
          ('0.4', '0.38'),
          ('0.9', '0.75'),
          ('0.5', '0.42'),
          ('0.7', '0.65'),
          ('0.2', '0.18'),
          ('0.3', '0.25'),
          ('0.6', '0.52'),
          ('0.9', '0.85'),
        ],
        [
          ('1.4', '1.35'),
          ('2.08', '2.8'),
          ('0.65', '0.7'),
          ('3.5', '3.45'),
          ('4.09', '4.9'),
          ('1.2', '1.18'),
          ('5.6', '5.58'),
          ('0.42', '0.5'),
          ('2.7', '2.65'),
          ('6.05', '6.5'),
        ],
        [
          ('2.305', '2.35'),
          ('0.8', '0.799'),
          ('1.09', '1.099'),
          ('4.5', '4.499'),
          ('0.605', '0.65'),
          ('3.04', '3.004'),
          ('5.7', '5.699'),
          ('2.08', '2.008'),
          ('1.009', '1.09'),
          ('0.909', '0.99'),
        ],
      ];
      var (a, b) = pairs[level][i];
      if (i.isOdd) (a, b) = (b, a);
      int scaled(String s) =>
          int.parse(s.replaceAll('.', '').padRight(s.indexOf('.') + 3, '0'));
      final answer = scaled(a) > scaled(b) ? a : b;
      questions.add(
        PracticeItem(
          ms
              ? 'Yang manakah lebih besar: $a atau $b? Terangkan.'
              : 'Which is greater: $a or $b? Explain.',
          answer,
        ),
      );
    } else if (template.id == 'percentage') {
      const percentages = [
        [50, 25, 10, 20, 50, 25, 10, 20, 50, 25],
        [25, 15, 20, 30, 75, 40, 60, 35, 15, 45],
        [12, 18, 35, 65, 28, 42, 16, 32, 24, 48],
      ];
      final percent = percentages[level][i];
      final whole = level == 0
          ? [40, 80, 90, 60, 120, 200, 150, 100, 180, 160][i]
          : (i + 2) * 100;
      final result = percent * whole ~/ 100;
      questions.add(
        PracticeItem(
          ms ? 'Cari $percent% daripada $whole.' : 'Find $percent% of $whole.',
          '$result',
        ),
      );
    } else {
      throw ArgumentError('Unknown pack template.');
    }
  }
  return TeachingPack(
    id: teachingId('pack'),
    templateId: template.id,
    title: ms ? template.msTitle : template.title,
    topic: template.topic,
    difficulty: difficulty,
    language: language,
    observation: template.observation,
    explanation: ms ? template.msExplanation : template.explanation,
    example: ms ? template.msExample : template.example,
    questions: questions.take(count).toList(),
    followUp: questions.skip(count).toList(),
    updatedAt: DateTime.now(),
    prerequisite: true,
    sourceNote:
        'Prerequisite practice; teacher review required. This is not complete Year 6 curriculum coverage.',
  );
}

/// Accept a name column pasted from a spreadsheet or a CSV with a Name header.
List<String> parsePupilNames(String input) {
  final rows = input
      .replaceAll('\r', '')
      .split('\n')
      .where((s) => s.trim().isNotEmpty)
      .toList();
  if (rows.isEmpty) return [];
  List<String> fields(String row) {
    if (row.contains('\t')) {
      return row.split('\t').map((s) => s.trim()).toList();
    }
    final result = <String>[];
    var buffer = StringBuffer(), quoted = false;
    for (var i = 0; i < row.length; i++) {
      final c = row[i];
      if (c == '"') {
        if (quoted && i + 1 < row.length && row[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (c == ',' && !quoted) {
        result.add(buffer.toString().trim());
        buffer = StringBuffer();
      } else {
        buffer.write(c);
      }
    }
    if (quoted) throw const FormatException('A quoted name is incomplete.');
    result.add(buffer.toString().trim());
    return result;
  }

  final header = fields(rows.first);
  final nameColumn = header.indexWhere(
    (s) => [
      'name',
      'pupil name',
      'student name',
      'nama',
    ].contains(s.toLowerCase()),
  );
  if (nameColumn < 0 && header.length > 1) {
    throw const FormatException(
      'Paste one name column, or use a CSV with a Name header.',
    );
  }
  final names = <String>[];
  for (final row in rows.skip(nameColumn >= 0 ? 1 : 0)) {
    final cells = fields(row);
    final index = nameColumn < 0 ? 0 : nameColumn;
    if (index >= cells.length || (nameColumn < 0 && cells.length != 1)) {
      throw const FormatException(
        'Each row needs a pupil name. Check the selected column.',
      );
    }
    if (cells[index].isNotEmpty) names.add(cells[index]);
  }
  if (names.length > 300) {
    throw const FormatException('Import up to 300 pupils at a time.');
  }
  return names;
}
