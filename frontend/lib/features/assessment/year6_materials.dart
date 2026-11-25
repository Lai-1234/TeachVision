import '../teaching/teaching_models.dart';
import 'curriculum_catalog.dart';
import 'year6_additional_materials.dart';

/// Original bilingual teaching activities aligned to the archived DSKP map.
/// These are not reproduced textbook questions or ministry-approved packs.
class YearSixLesson {
  const YearSixLesson(
    this.code,
    this.error,
    this.explanation,
    this.example,
    this.practice,
    this.followUp,
  );
  final String code;
  // Each pair contains English then Bahasa Melayu. Answers are bilingual too.
  final (String, String) error, explanation, example;
  final List<((String, String), (String, String))> practice, followUp;
}

const yearSixLessons = <YearSixLesson>[
  YearSixLesson(
    '1.1.1',
    (
      'A zero may be omitted from an empty place.',
      'Sifar mungkin ditinggalkan pada nilai tempat kosong.',
    ),
    (
      'Use a place-value chart from millions to ones. Read each group of three digits, retaining placeholder zeros when writing numerals.',
      'Gunakan carta nilai tempat dari juta hingga sa. Baca kumpulan tiga digit dan kekalkan sifar sebagai pemegang tempat.',
    ),
    (
      '6 040 205 = six million forty thousand two hundred and five. The zero in the hundred-thousands place preserves the value.',
      '6 040 205 = enam juta empat puluh ribu dua ratus lima. Sifar pada tempat ratus ribu mengekalkan nilai nombor.',
    ),
    [
      (
        (
          'Write seven million five thousand and nine in numerals.',
          'Tulis tujuh juta lima ribu sembilan dalam angka.',
        ),
        ('7 005 009', '7 005 009'),
      ),
      (
        ('Write 3 020 400 in words.', 'Tulis 3 020 400 dalam perkataan.'),
        (
          'Three million twenty thousand four hundred.',
          'Tiga juta dua puluh ribu empat ratus.',
        ),
      ),
    ],
    [
      (
        (
          'Write eight million sixty thousand and two.',
          'Tulis lapan juta enam puluh ribu dua.',
        ),
        ('8 060 002', '8 060 002'),
      ),
    ],
  ),
  YearSixLesson(
    '1.1.2',
    (
      'A pattern may be guessed from only one gap.',
      'Pola mungkin diteka berdasarkan satu beza sahaja.',
    ),
    (
      'Represent a number by place value. For a sequence, compare every adjacent pair and state a rule that fits all the terms.',
      'Wakilkan nombor mengikut nilai tempat. Bandingkan setiap pasangan nombor bersebelahan dan nyatakan peraturan yang sesuai untuk semua sebutan.',
    ),
    (
      '2 100 000, 2 350 000, 2 600 000: each term increases by 250 000. Next: 2 850 000.',
      '2 100 000, 2 350 000, 2 600 000: setiap sebutan bertambah 250 000. Seterusnya: 2 850 000.',
    ),
    [
      (
        (
          'Expand 4 306 020 by place value.',
          'Cerakinkan 4 306 020 mengikut nilai tempat.',
        ),
        (
          '4 000 000 + 300 000 + 6 000 + 20',
          '4 000 000 + 300 000 + 6 000 + 20',
        ),
      ),
      (
        (
          'Continue: 8 000 000, 7 500 000, 7 000 000, ____. State the rule.',
          'Teruskan: 8 000 000, 7 500 000, 7 000 000, ____. Nyatakan pola.',
        ),
        ('6 500 000; subtract 500 000.', '6 500 000; tolak 500 000.'),
      ),
    ],
    [
      (
        (
          'Continue: 1 250 000, 1 500 000, 1 750 000, ____.',
          'Teruskan: 1 250 000, 1 500 000, 1 750 000, ____.',
        ),
        ('2 000 000', '2 000 000'),
      ),
    ],
  ),
  YearSixLesson(
    '1.1.3',
    (
      'The fraction may be treated as a fraction of one item rather than one million.',
      'Pecahan mungkin dianggap sebahagian daripada satu objek, bukan satu juta.',
    ),
    (
      'The unit is one million. Divide 1 000 000 into equal parts using the denominator, then take the numerator number of parts.',
      'Unitnya ialah satu juta. Bahagikan 1 000 000 kepada bahagian sama besar mengikut penyebut, kemudian ambil bilangan bahagian mengikut pengangka.',
    ),
    (
      '3/8 million = (1 000 000 ÷ 8) × 3 = 375 000. In a printing context this means 375 000 copies.',
      '3/8 juta = (1 000 000 ÷ 8) × 3 = 375 000. Dalam konteks percetakan, ini bermaksud 375 000 naskhah.',
    ),
    [
      (
        (
          'A factory makes 3/4 million pencils. How many pencils?',
          'Kilang menghasilkan 3/4 juta pensel. Berapakah bilangan pensel?',
        ),
        ('750 000', '750 000'),
      ),
      (
        (
          'A library network has 2 1/5 million books. Write the number of books.',
          'Rangkaian perpustakaan mempunyai 2 1/5 juta buku. Tulis bilangan buku.',
        ),
        ('2 200 000', '2 200 000'),
      ),
    ],
    [
      (
        (
          'Write 1 3/8 million as a whole number.',
          'Tulis 1 3/8 juta sebagai nombor bulat.',
        ),
        ('1 375 000', '1 375 000'),
      ),
    ],
  ),
  YearSixLesson(
    '1.1.4',
    (
      'Decimal places may be read without the million unit.',
      'Tempat perpuluhan mungkin dibaca tanpa unit juta.',
    ),
    (
      'In decimal millions, tenths are 100 000, hundredths are 10 000 and thousandths are 1 000. Keep the unit million visible.',
      'Dalam perpuluhan juta, persepuluh bernilai 100 000, perseratus 10 000 dan perseribu 1 000. Tulis unit juta dengan jelas.',
    ),
    (
      '4.025 million = 4 000 000 + 20 000 + 5 000 = 4 025 000.',
      '4.025 juta = 4 000 000 + 20 000 + 5 000 = 4 025 000.',
    ),
    [
      (
        (
          'Write 7.006 million as a whole number.',
          'Tulis 7.006 juta sebagai nombor bulat.',
        ),
        ('7 006 000', '7 006 000'),
      ),
      (
        (
          'Which is greater: 2.09 million or 2.009 million? Explain.',
          'Yang manakah lebih besar: 2.09 juta atau 2.009 juta? Jelaskan.',
        ),
        (
          '2.09 million: 2 090 000 > 2 009 000.',
          '2.09 juta: 2 090 000 > 2 009 000.',
        ),
      ),
    ],
    [
      (
        (
          'Write 0.875 million as a whole number.',
          'Tulis 0.875 juta sebagai nombor bulat.',
        ),
        ('875 000', '875 000'),
      ),
    ],
  ),
  YearSixLesson(
    '1.1.5',
    (
      'Zeros may be appended or removed without tracking the unit.',
      'Sifar mungkin ditambah atau dibuang tanpa mengambil kira unit.',
    ),
    (
      'Multiply a quantity in millions by 1 000 000 to obtain a whole number. Divide a whole number by 1 000 000 to express it in millions.',
      'Darab kuantiti dalam juta dengan 1 000 000 untuk mendapat nombor bulat. Bahagi nombor bulat dengan 1 000 000 untuk menulisnya dalam juta.',
    ),
    (
      '1 250 000 ÷ 1 000 000 = 1.25 million = 1 1/4 million. Check by multiplying back.',
      '1 250 000 ÷ 1 000 000 = 1.25 juta = 1 1/4 juta. Semak dengan pendaraban semula.',
    ),
    [
      (
        (
          'Express 2 500 000 in decimal and fractional millions.',
          'Nyatakan 2 500 000 dalam perpuluhan dan pecahan juta.',
        ),
        ('2.5 million; 2 1/2 million.', '2.5 juta; 2 1/2 juta.'),
      ),
      (
        (
          'Convert 3 3/5 million to a whole number.',
          'Tukar 3 3/5 juta kepada nombor bulat.',
        ),
        ('3 600 000', '3 600 000'),
      ),
    ],
    [
      (
        (
          'Convert 625 000 to decimal and fractional millions.',
          'Tukar 625 000 kepada perpuluhan dan pecahan juta.',
        ),
        ('0.625 million; 5/8 million.', '0.625 juta; 5/8 juta.'),
      ),
    ],
  ),
  YearSixLesson(
    '1.2.1',
    (
      'Operations may be completed in reading order, ignoring brackets.',
      'Operasi mungkin dibuat mengikut urutan bacaan tanpa mengutamakan kurungan.',
    ),
    (
      'Use the same unit throughout. Work inside brackets first, then multiplication/division, then addition/subtraction. Check an unknown by substitution.',
      'Gunakan unit yang sama. Selesaikan kurungan dahulu, diikuti darab/bahagi, kemudian tambah/tolak. Semak anu melalui penggantian.',
    ),
    (
      '(1.5 + 0.75) million ÷ 3 = 2.25 million ÷ 3 = 0.75 million = 750 000.',
      '(1.5 + 0.75) juta ÷ 3 = 2.25 juta ÷ 3 = 0.75 juta = 750 000.',
    ),
    [
      (
        (
          '(2 000 000 + 1 000 000) ÷ 6 = ____',
          '(2 000 000 + 1 000 000) ÷ 6 = ____',
        ),
        ('500 000', '500 000'),
      ),
      (
        (
          'x + 3/4 million = 2 million. Find x.',
          'x + 3/4 juta = 2 juta. Cari x.',
        ),
        ('1 250 000', '1 250 000'),
      ),
    ],
    [
      (
        (
          '2.4 million - 0.3 million × 4 = ____',
          '2.4 juta - 0.3 juta × 4 = ____',
        ),
        ('1.2 million = 1 200 000', '1.2 juta = 1 200 000'),
      ),
    ],
  ),
  YearSixLesson(
    '1.3.1',
    (
      'One may be called prime, or every odd number may be called prime.',
      'Satu mungkin dianggap perdana, atau semua nombor ganjil dianggap perdana.',
    ),
    (
      'A prime number has exactly two positive factors: 1 and itself. A composite number has more than two. Neither 0 nor 1 is prime or composite.',
      'Nombor perdana mempunyai tepat dua faktor positif: 1 dan dirinya. Nombor gubahan mempunyai lebih daripada dua faktor. Sifar dan satu bukan perdana atau gubahan.',
    ),
    (
      'Factors of 13: 1, 13, so 13 is prime. Factors of 15: 1, 3, 5, 15, so 15 is composite although it is odd.',
      'Faktor 13: 1, 13, maka 13 ialah nombor perdana. Faktor 15: 1, 3, 5, 15, maka 15 ialah nombor gubahan walaupun ganjil.',
    ),
    [
      (
        ('Classify 1, 2, 9 and 17.', 'Kelaskan 1, 2, 9 dan 17.'),
        (
          '1 neither; 2 and 17 prime; 9 composite.',
          '1 bukan kedua-duanya; 2 dan 17 perdana; 9 gubahan.',
        ),
      ),
      (
        (
          'Is 49 prime? Give factors to justify.',
          'Adakah 49 nombor perdana? Berikan faktor sebagai alasan.',
        ),
        ('No: 1, 7, 49. It is composite.', 'Tidak: 1, 7, 49. Nombor gubahan.'),
      ),
    ],
    [
      (
        (
          'Explain why 29 is prime but 27 is not.',
          'Jelaskan mengapa 29 perdana tetapi 27 bukan.',
        ),
        (
          '29 has factors 1, 29. 27 has factors 1, 3, 9, 27.',
          'Faktor 29 ialah 1, 29. Faktor 27 ialah 1, 3, 9, 27.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '1.4.1',
    (
      'The operation may be selected from a keyword without considering the situation.',
      'Operasi mungkin dipilih daripada kata kunci tanpa memahami situasi.',
    ),
    (
      'List known quantities and the required quantity. Draw a bar model, write a number sentence with units, solve and check against the context.',
      'Senaraikan maklumat diberi dan kuantiti dicari. Lukis model bar, tulis ayat matematik dengan unit, selesaikan dan semak konteks.',
    ),
    (
      'A printer makes 1.2 million leaflets, sends 450 000, then shares the rest among 3 centres. (1 200 000 - 450 000) ÷ 3 = 250 000 per centre.',
      'Pencetak menghasilkan 1.2 juta risalah, menghantar 450 000 dan membahagikan baki kepada 3 pusat. (1 200 000 - 450 000) ÷ 3 = 250 000 setiap pusat.',
    ),
    [
      (
        (
          'Two factories make 1/2 million and 0.75 million bottles. Find the total.',
          'Dua kilang menghasilkan 1/2 juta dan 0.75 juta botol. Cari jumlah.',
        ),
        ('1 250 000 bottles', '1 250 000 botol'),
      ),
      (
        (
          'A store divides 2.4 million beads equally into 8 deliveries. How many in each?',
          'Kedai membahagikan 2.4 juta manik sama rata kepada 8 penghantaran. Berapa setiap penghantaran?',
        ),
        ('300 000', '300 000'),
      ),
    ],
    [
      (
        (
          'From 3/4 million tickets, 150 000 remain unsold. How many were sold?',
          'Daripada 3/4 juta tiket, 150 000 belum dijual. Berapa tiket telah dijual?',
        ),
        ('600 000', '600 000'),
      ),
    ],
  ),
  YearSixLesson(
    '2.1.1',
    (
      'Division may be mistaken for multiplication by the divisor.',
      'Bahagi mungkin disalah anggap sebagai darab dengan pembahagi.',
    ),
    (
      'Division asks how many groups fit. Use equal-sized fraction strips first. For calculation, multiply by the reciprocal of the divisor; convert mixed numbers first.',
      'Bahagi mencari bilangan kumpulan yang muat. Gunakan jalur pecahan sama saiz dahulu. Darab dengan salingan pembahagi dan tukar nombor bercampur dahulu.',
    ),
    (
      '3/4 ÷ 1/8 = 6/8 ÷ 1/8 = 6. Check: 6 × 1/8 = 3/4.',
      '3/4 ÷ 1/8 = 6/8 ÷ 1/8 = 6. Semak: 6 × 1/8 = 3/4.',
    ),
    [
      (('1 1/2 ÷ 1/4 = ____', '1 1/2 ÷ 1/4 = ____'), ('6', '6')),
      (('2/3 ÷ 2 = ____', '2/3 ÷ 2 = ____'), ('1/3', '1/3')),
    ],
    [
      (
        (
          '2 ÷ 2/5 = ____. Check by multiplication.',
          '2 ÷ 2/5 = ____. Semak dengan darab.',
        ),
        ('5; 5 × 2/5 = 2', '5; 5 × 2/5 = 2'),
      ),
    ],
  ),
  YearSixLesson(
    '2.2.1',
    (
      'The decimal point may be copied from one factor.',
      'Titik perpuluhan mungkin disalin daripada satu faktor.',
    ),
    (
      'Estimate first. Multiply as whole numbers, then use the total decimal places in the factors to place the decimal point in the product.',
      'Anggar dahulu. Darab seperti nombor bulat, kemudian gunakan jumlah tempat perpuluhan kedua-dua faktor untuk meletakkan titik perpuluhan hasil darab.',
    ),
    (
      '1.2 × 0.35: 12 × 35 = 420. Three decimal places give 0.420 = 0.42. It is less than 1.2 because 0.35 < 1.',
      '1.2 × 0.35: 12 × 35 = 420. Tiga tempat perpuluhan memberi 0.420 = 0.42. Nilainya kurang daripada 1.2 kerana 0.35 < 1.',
    ),
    [
      (('2.4 × 0.5 = ____', '2.4 × 0.5 = ____'), ('1.2', '1.2')),
      (('0.12 × 0.4 = ____', '0.12 × 0.4 = ____'), ('0.048', '0.048')),
    ],
    [(('1.25 × 0.6 = ____', '1.25 × 0.6 = ____'), ('0.75', '0.75'))],
  ),
  YearSixLesson(
    '2.2.2',
    ('Only the divisor may be scaled.', 'Hanya pembahagi mungkin diskalakan.'),
    (
      'Multiply dividend and divisor by the same power of ten to make the divisor whole. The quotient stays the same. Check by multiplication.',
      'Darab nombor dibahagi dan pembahagi dengan kuasa sepuluh yang sama supaya pembahagi menjadi nombor bulat. Hasil bahagi tidak berubah. Semak dengan darab.',
    ),
    (
      '4.8 ÷ 0.6 = 48 ÷ 6 = 8. Check: 8 × 0.6 = 4.8.',
      '4.8 ÷ 0.6 = 48 ÷ 6 = 8. Semak: 8 × 0.6 = 4.8.',
    ),
    [
      (('3.6 ÷ 0.4 = ____', '3.6 ÷ 0.4 = ____'), ('9', '9')),
      (('0.84 ÷ 0.7 = ____', '0.84 ÷ 0.7 = ____'), ('1.2', '1.2')),
    ],
    [(('1.05 ÷ 0.3 = ____', '1.05 ÷ 0.3 = ____'), ('3.5', '3.5'))],
  ),
  YearSixLesson(
    '2.3.1',
    (
      'A percentage above 100% may be considered impossible.',
      'Peratus melebihi 100% mungkin dianggap mustahil.',
    ),
    (
      'Percent means per hundred. Multiply a decimal by 100 to express a percentage; divide the percentage number by 100 to express a decimal.',
      'Peratus bermaksud bagi setiap seratus. Darab perpuluhan dengan 100 untuk menulis peratus; bahagi nombor peratus dengan 100 untuk menulis perpuluhan.',
    ),
    (
      '1.25 = 125/100 = 125%. Conversely, 240% = 240 ÷ 100 = 2.4.',
      '1.25 = 125/100 = 125%. Sebaliknya, 240% = 240 ÷ 100 = 2.4.',
    ),
    [
      (
        ('Convert 1.75 to a percentage.', 'Tukar 1.75 kepada peratus.'),
        ('175%', '175%'),
      ),
      (
        ('Convert 325% to a decimal.', 'Tukar 325% kepada perpuluhan.'),
        ('3.25', '3.25'),
      ),
    ],
    [
      (
        ('Convert 2.08 to a percentage.', 'Tukar 2.08 kepada peratus.'),
        ('208%', '208%'),
      ),
    ],
  ),
  YearSixLesson(
    '2.3.2',
    (
      'The percent symbol may be dropped or the reference quantities confused.',
      'Simbol peratus mungkin dibuang atau kuantiti rujukan dikelirukan.',
    ),
    (
      'For number sentences, add or subtract the percentage numbers and retain %. When describing quantities, establish whether the reference whole is the same first.',
      'Bagi ayat matematik, tambah atau tolak nombor peratus dan kekalkan %. Dalam konteks kuantiti, pastikan keseluruhan rujukan sama dahulu.',
    ),
    (
      '135% + 45% - 20% = 180% - 20% = 160%.',
      '135% + 45% - 20% = 180% - 20% = 160%.',
    ),
    [
      (('175% - 60% = ____', '175% - 60% = ____'), ('115%', '115%')),
      (('82% + 48% = ____', '82% + 48% = ____'), ('130%', '130%')),
    ],
    [
      (
        ('210% - 75% + 15% = ____', '210% - 75% + 15% = ____'),
        ('150%', '150%'),
      ),
    ],
  ),
  YearSixLesson(
    '2.3.3',
    (
      'The compared quantity may be used as 100% instead of the reference.',
      'Kuantiti dibandingkan mungkin dijadikan 100% menggantikan kuantiti rujukan.',
    ),
    (
      'Label the quantity representing 100%. Percentage value = percentage ÷ 100 × reference. To reverse, divide the compared value by the reference then multiply by 100%.',
      'Label kuantiti yang mewakili 100%. Nilai peratus = peratus ÷ 100 × rujukan. Untuk sebaliknya, bahagi nilai dibandingkan dengan rujukan kemudian darab 100%.',
    ),
    (
      '125% of 2.4 L = 1.25 × 2.4 = 3 L. Conversely, 3 ÷ 2.4 × 100% = 125%.',
      '125% daripada 2.4 L = 1.25 × 2.4 = 3 L. Sebaliknya, 3 ÷ 2.4 × 100% = 125%.',
    ),
    [
      (
        ('Find 150% of 1.8 kg.', 'Cari 150% daripada 1.8 kg.'),
        ('2.7 kg', '2.7 kg'),
      ),
      (
        (
          '1.5 L is what percentage of 1.2 L?',
          '1.5 L ialah berapa peratus daripada 1.2 L?',
        ),
        ('125%', '125%'),
      ),
    ],
    [
      (
        ('Find 12 1/2% of 4.8 L.', 'Cari 12 1/2% daripada 4.8 L.'),
        ('0.6 L', '0.6 L'),
      ),
    ],
  ),
  YearSixLesson(
    '2.4.1',
    (
      'Brackets or fraction values may be ignored in mixed operations.',
      'Kurungan atau nilai pecahan mungkin diabaikan dalam operasi bergabung.',
    ),
    (
      'Use equivalent fractions or decimals as needed. Brackets come first; multiplication/division precede addition/subtraction.',
      'Gunakan pecahan atau perpuluhan setara mengikut keperluan. Dahulukan kurungan; darab/bahagi sebelum tambah/tolak.',
    ),
    (
      '(1.5 + 1/2) × 3 = (1.5 + 0.5) × 3 = 6.',
      '(1.5 + 1/2) × 3 = (1.5 + 0.5) × 3 = 6.',
    ),
    [
      (('2.5 + 3/4 × 2 = ____', '2.5 + 3/4 × 2 = ____'), ('4', '4')),
      (('(3 - 1.2) ÷ 0.6 = ____', '(3 - 1.2) ÷ 0.6 = ____'), ('3', '3')),
    ],
    [(('4 × (1/2 + 0.25) = ____', '4 × (1/2 + 0.25) = ____'), ('3', '3'))],
  ),
  YearSixLesson(
    '2.5.1',
    (
      'A calculated value may be used without checking units or the reference whole.',
      'Nilai dikira mungkin digunakan tanpa menyemak unit atau keseluruhan rujukan.',
    ),
    (
      'Identify the whole and the required quantity. Sketch equal groups or a bar model. Convert units consistently, calculate, then check if the answer is reasonable.',
      'Kenal pasti keseluruhan dan kuantiti dicari. Lakarkan kumpulan sama besar atau model bar. Selaraskan unit, kira dan semak kemunasabahan jawapan.',
    ),
    (
      'A 2.4 L recipe is increased to 125% and poured into 0.25 L cups. 2.4 × 1.25 = 3 L; 3 ÷ 0.25 = 12 cups.',
      'Resipi 2.4 L ditambah menjadi 125% dan dituang ke dalam cawan 0.25 L. 2.4 × 1.25 = 3 L; 3 ÷ 0.25 = 12 cawan.',
    ),
    [
      (
        (
          'Share 1.5 kg of flour into bags of 1/4 kg. How many bags?',
          'Bahagikan 1.5 kg tepung kepada beg 1/4 kg. Berapa beg?',
        ),
        ('6 bags', '6 beg'),
      ),
      (
        (
          'A 1.6 L batch is increased to 150%. Find the new volume.',
          'Bancuhan 1.6 L ditambah menjadi 150%. Cari isi padu baharu.',
        ),
        ('2.4 L', '2.4 L'),
      ),
    ],
    [
      (
        (
          'A 3/4 m ribbon is cut into 1/8 m pieces. How many pieces?',
          'Reben 3/4 m dipotong kepada bahagian 1/8 m. Berapa bahagian?',
        ),
        ('6 pieces', '6 bahagian'),
      ),
    ],
  ),
  YearSixLesson(
    '3.1.1',
    (
      'An invoice may be treated as proof of payment.',
      'Invois mungkin dianggap bukti bayaran.',
    ),
    (
      'Use sample transaction documents: an invoice requests payment; a receipt records payment. Cost price is the purchase cost; selling price is the sale amount. Assets have value; liabilities are amounts owed.',
      'Gunakan contoh dokumen transaksi: invois meminta bayaran; resit merekod bayaran. Harga kos ialah kos belian; harga jual ialah amaun jualan. Aset bernilai; liabiliti ialah hutang.',
    ),
    (
      'A shop sends an invoice for RM80. After the buyer pays, it issues a receipt for RM80. The invoice alone does not prove payment.',
      'Kedai menghantar invois RM80. Selepas pembeli membayar, kedai mengeluarkan resit RM80. Invois sahaja tidak membuktikan bayaran.',
    ),
    [
      (
        (
          'Which document confirms a payment: invoice or receipt?',
          'Dokumen manakah mengesahkan bayaran: invois atau resit?',
        ),
        ('Receipt.', 'Resit.'),
      ),
      (
        (
          'Classify cash savings and an unpaid loan as asset or liability.',
          'Kelaskan simpanan tunai dan pinjaman belum dibayar sebagai aset atau liabiliti.',
        ),
        (
          'Savings: asset; unpaid loan: liability.',
          'Simpanan: aset; pinjaman belum dibayar: liabiliti.',
        ),
      ),
    ],
    [
      (
        (
          'A seller buys at RM30 and sells at RM38. Identify cost and selling price.',
          'Penjual membeli pada RM30 dan menjual pada RM38. Kenal pasti harga kos dan harga jual.',
        ),
        ('Cost RM30; selling price RM38.', 'Harga kos RM30; harga jual RM38.'),
      ),
    ],
  ),
  YearSixLesson(
    '3.1.2',
    (
      'Discount may be added or tax calculated on the wrong base.',
      'Diskaun mungkin ditambah atau cukai dikira atas asas yang salah.',
    ),
    (
      'Name the base quantity for each percentage. Profit = selling price - cost; loss = cost - selling price. Discount reduces a stated price. Use the rate and period given in the question for interest/dividends and the stated base for tax.',
      'Namakan kuantiti asas setiap peratus. Untung = harga jual - kos; rugi = kos - harga jual. Diskaun mengurangkan harga. Gunakan kadar dan tempoh diberi untuk faedah/dividen serta asas dinyatakan untuk cukai.',
    ),
    (
      'A bag marked RM80 has a 15% discount. Discount = 0.15 × 80 = RM12; pay RM68. If its cost was RM50, profit = RM18.',
      'Beg berharga RM80 diberi diskaun 15%. Diskaun = 0.15 × 80 = RM12; bayar RM68. Jika kos RM50, untung = RM18.',
    ),
    [
      (
        (
          'A hypothetical bill is RM50 before a stated 6% service tax. Find the total.',
          'Bil rekaan RM50 sebelum cukai perkhidmatan 6% yang diberi. Cari jumlah.',
        ),
        ('RM53', 'RM53'),
      ),
      (
        (
          'Savings RM1 200 earn simple interest at a stated 3% per year for one year. Find interest.',
          'Simpanan RM1 200 memperoleh faedah mudah pada kadar diberi 3% setahun untuk setahun. Cari faedah.',
        ),
        ('RM36', 'RM36'),
      ),
    ],
    [
      (
        (
          'A RM200 item has a 10% discount and then a RM5 rebate. Find the payment.',
          'Barang RM200 diberi diskaun 10% kemudian rebat RM5. Cari bayaran.',
        ),
        ('RM175', 'RM175'),
      ),
    ],
  ),
  YearSixLesson(
    '3.2.1',
    (
      'Insurance or takaful may be confused with ordinary savings.',
      'Insurans atau takaful mungkin dikelirukan dengan simpanan biasa.',
    ),
    (
      'Insurance and takaful provide financial protection against specified risks under stated conditions. Insurance uses premiums; takaful uses contributions in a mutual-assistance arrangement. Protection is subject to the agreement.',
      'Insurans dan takaful memberikan perlindungan kewangan terhadap risiko tertentu mengikut syarat. Insurans melibatkan premium; takaful melibatkan sumbangan melalui bantuan bersama. Perlindungan tertakluk pada perjanjian.',
    ),
    (
      'A sample card says: annual premium, cover for a stated accident, and a claim limit. This describes insurance protection, not a promise to pay for every expense.',
      'Kad contoh menyatakan premium tahunan, perlindungan kemalangan tertentu dan had tuntutan. Ini menerangkan perlindungan insurans, bukan janji membayar semua perbelanjaan.',
    ),
    [
      (
        (
          'Name the payment term commonly used for insurance.',
          'Namakan istilah bayaran yang lazim digunakan bagi insurans.',
        ),
        ('Premium.', 'Premium.'),
      ),
      (
        (
          'Which arrangement emphasises mutual assistance through participants’ contributions?',
          'Pengaturan manakah menekankan bantuan bersama melalui sumbangan peserta?',
        ),
        ('Takaful.', 'Takaful.'),
      ),
    ],
    [
      (
        (
          'Is an ordinary savings account itself insurance protection? Explain.',
          'Adakah akaun simpanan biasa itu sendiri perlindungan insurans? Jelaskan.',
        ),
        (
          'No. Saving money differs from an agreement covering specified risks.',
          'Tidak. Simpanan wang berbeza daripada perjanjian perlindungan risiko tertentu.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '3.2.2',
    (
      'Protection may be assumed to remove all risk or cover every loss.',
      'Perlindungan mungkin dianggap menghapuskan semua risiko atau meliputi setiap kerugian.',
    ),
    (
      'Discuss how a covered unexpected event can create a large cost. Protection can reduce the financial impact, but terms, exclusions and claim limits still apply.',
      'Bincangkan bagaimana kejadian luar jangka boleh menyebabkan kos besar. Perlindungan boleh mengurangkan kesan kewangan, tetapi syarat, pengecualian dan had tuntutan masih terpakai.',
    ),
    (
      'In a fictional policy, an eligible RM900 repair is covered up to RM700. The maximum payment is RM700; at least RM200 remains. Read the conditions before concluding.',
      'Dalam polisi rekaan, pembaikan RM900 yang layak dilindungi sehingga RM700. Bayaran maksimum RM700; sekurang-kurangnya RM200 berbaki. Baca syarat sebelum membuat kesimpulan.',
    ),
    [
      (
        (
          'Give one purpose of insurance/takaful.',
          'Berikan satu tujuan insurans/takaful.',
        ),
        (
          'Reduce the financial impact of a covered risk.',
          'Mengurangkan kesan kewangan risiko yang dilindungi.',
        ),
      ),
      (
        (
          'Does having protection mean every expense is paid? Why?',
          'Adakah perlindungan bermaksud semua perbelanjaan dibayar? Mengapa?',
        ),
        (
          'No; payment depends on coverage and conditions.',
          'Tidak; bayaran bergantung pada perlindungan dan syarat.',
        ),
      ),
    ],
    [
      (
        (
          'Why should a family read the claim limit?',
          'Mengapakah keluarga perlu membaca had tuntutan?',
        ),
        (
          'To know the maximum payable and plan for costs not covered.',
          'Untuk mengetahui bayaran maksimum dan merancang kos yang tidak dilindungi.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '3.3.1',
    (
      'All income may be treated as available spending money.',
      'Semua pendapatan mungkin dianggap wang yang boleh dibelanjakan.',
    ),
    (
      'Make a budget with income, needs, savings and optional spending. Compare total spending with income and justify a choice using the stated costs and risks.',
      'Sediakan belanjawan dengan pendapatan, keperluan, simpanan dan perbelanjaan pilihan. Bandingkan jumlah belanja dengan pendapatan dan beri alasan berdasarkan kos dan risiko diberi.',
    ),
    (
      'A fictional budget has RM500 income, RM320 needs and RM80 savings. Available for other spending = 500 - 320 - 80 = RM100.',
      'Belanjawan rekaan mempunyai pendapatan RM500, keperluan RM320 dan simpanan RM80. Baki perbelanjaan lain = 500 - 320 - 80 = RM100.',
    ),
    [
      (
        (
          'Income RM600, needs RM420, planned savings RM90. What remains?',
          'Pendapatan RM600, keperluan RM420, simpanan dirancang RM90. Berapakah baki?',
        ),
        ('RM90', 'RM90'),
      ),
      (
        (
          'A RM120 item has 20% discount. Can a RM100 budget cover it?',
          'Barang RM120 diberi diskaun 20%. Adakah belanjawan RM100 mencukupi?',
        ),
        ('Yes. Price RM96; balance RM4.', 'Ya. Harga RM96; baki RM4.'),
      ),
    ],
    [
      (
        (
          'A plan spends RM250 from RM220 income. Find the shortfall and suggest one adjustment.',
          'Pelan membelanjakan RM250 daripada pendapatan RM220. Cari kekurangan dan cadangkan pelarasan.',
        ),
        (
          'RM30 shortfall; reduce optional spending by at least RM30.',
          'Kekurangan RM30; kurangkan belanja pilihan sekurang-kurangnya RM30.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '4.1.1',
    (
      'All cities may be assumed to share the same local time.',
      'Semua bandar mungkin dianggap mempunyai waktu tempatan sama.',
    ),
    (
      'A time zone relates local time to a reference. Use the offsets supplied in the task. A larger positive offset is ahead; use a 24-hour clock and check the date.',
      'Zon masa menghubungkan waktu tempatan dengan waktu rujukan. Gunakan ofset yang diberi. Ofset positif lebih besar mendahului; gunakan sistem 24 jam dan semak tarikh.',
    ),
    (
      'Given City A UTC+8 and City B UTC+3, A is 5 hours ahead of B. At 12:00 in B it is 17:00 in A.',
      'Diberi Bandar A UTC+8 dan Bandar B UTC+3, A mendahului B sebanyak 5 jam. Pada 12:00 di B, waktu di A ialah 17:00.',
    ),
    [
      (
        (
          'Given A UTC+8 and B UTC+9, which is ahead?',
          'Diberi A UTC+8 dan B UTC+9, yang manakah mendahului?',
        ),
        ('B by 1 hour.', 'B sebanyak 1 jam.'),
      ),
      (
        (
          'Given A UTC+2 and B UTC+2, do local times differ?',
          'Diberi A UTC+2 dan B UTC+2, adakah waktu tempatan berbeza?',
        ),
        ('No, under the supplied offsets.', 'Tidak, berdasarkan ofset diberi.'),
      ),
    ],
    [
      (
        (
          'Given A UTC+5 and B UTC+8, which is behind?',
          'Diberi A UTC+5 dan B UTC+8, yang manakah ketinggalan?',
        ),
        ('A by 3 hours.', 'A sebanyak 3 jam.'),
      ),
    ],
  ),
  YearSixLesson(
    '4.1.2',
    (
      'Offsets on opposite sides of UTC may simply be subtracted by magnitude.',
      'Magnitud ofset pada sisi UTC berbeza mungkin ditolak begitu sahaja.',
    ),
    (
      'Find the difference between signed offsets. Translate along a timeline to check which city is ahead. Use only the offsets given; no seasonal changes are assumed.',
      'Cari beza ofset bertanda. Gunakan garis masa untuk menyemak bandar yang mendahului. Gunakan ofset diberi sahaja; tiada perubahan musim diandaikan.',
    ),
    (
      'Given A UTC+8 and B UTC-2, difference = 8 - (-2) = 10 hours. A is ahead.',
      'Diberi A UTC+8 dan B UTC-2, beza = 8 - (-2) = 10 jam. A mendahului.',
    ),
    [
      (
        (
          'Find the difference: A UTC+8, B UTC+1.',
          'Cari beza: A UTC+8, B UTC+1.',
        ),
        ('7 hours; A ahead.', '7 jam; A mendahului.'),
      ),
      (
        (
          'Find the difference: A UTC+3, B UTC-4.',
          'Cari beza: A UTC+3, B UTC-4.',
        ),
        ('7 hours; A ahead.', '7 jam; A mendahului.'),
      ),
    ],
    [
      (
        (
          'Find the difference: A UTC-5, B UTC+2.',
          'Cari beza: A UTC-5, B UTC+2.',
        ),
        ('7 hours; B ahead.', '7 jam; B mendahului.'),
      ),
    ],
  ),
  YearSixLesson(
    '4.2.1',
    (
      'Flight duration may be calculated using two different local clocks directly.',
      'Tempoh penerbangan mungkin dikira terus daripada dua waktu tempatan berbeza.',
    ),
    (
      'Convert departure to the destination time zone first, then add duration. Use a timeline and adjust the date when crossing midnight.',
      'Tukar waktu bertolak kepada zon masa destinasi dahulu, kemudian tambah tempoh. Gunakan garis masa dan laraskan tarikh apabila melepasi tengah malam.',
    ),
    (
      'A UTC+8 flight leaves Monday 22:00 for B UTC+3 and takes 7 hours. Departure is Monday 17:00 in B; arrival is Tuesday 00:00 in B.',
      'Penerbangan dari A UTC+8 bertolak Isnin 22:00 ke B UTC+3 selama 7 jam. Waktu bertolak di B ialah Isnin 17:00; tiba Selasa 00:00 di B.',
    ),
    [
      (
        (
          'A UTC+8 call at Monday 09:00 reaches B UTC+1 at what local time?',
          'Panggilan dari A UTC+8 pada Isnin 09:00 diterima di B UTC+1 pada waktu tempatan berapa?',
        ),
        ('Monday 02:00', 'Isnin 02:00'),
      ),
      (
        (
          'Leave A UTC+2 at 10:00; travel 4 hours to B UTC+5. Find arrival time.',
          'Bertolak dari A UTC+2 pada 10:00; perjalanan 4 jam ke B UTC+5. Cari waktu tiba.',
        ),
        ('17:00 same day', '17:00 hari yang sama'),
      ),
    ],
    [
      (
        (
          'Leave A UTC+8 at Friday 23:00; travel 3 hours to B UTC+9. Find arrival.',
          'Bertolak dari A UTC+8 pada Jumaat 23:00; perjalanan 3 jam ke B UTC+9. Cari waktu tiba.',
        ),
        ('Saturday 03:00', 'Sabtu 03:00'),
      ),
    ],
  ),
  YearSixLesson(
    '5.1.1',
    (
      'Unlike measures may be converted without a relationship supplied by the context.',
      'Ukuran berlainan mungkin ditukar tanpa hubungan yang diberi dalam konteks.',
    ),
    (
      'Length, mass and volume are different measures. Use the stated relationship or a unit-rate table; there is no universal conversion between kilograms and litres. Keep units on every step.',
      'Panjang, jisim dan isi padu ialah ukuran berbeza. Gunakan hubungan diberi atau jadual kadar seunit; tiada penukaran sejagat antara kilogram dan liter. Tulis unit pada setiap langkah.',
    ),
    (
      'A 2 m cable has mass 0.6 kg. At the same mass per metre, 1 m has mass 0.3 kg and 5 m has mass 1.5 kg.',
      'Kabel 2 m berjisim 0.6 kg. Pada jisim semeter yang sama, 1 m berjisim 0.3 kg dan 5 m berjisim 1.5 kg.',
    ),
    [
      (
        (
          'A 3 m hose holds 0.6 L. At the same volume per metre, how much does 8 m hold?',
          'Hos 3 m menampung 0.6 L. Pada isi padu semeter sama, berapa ditampung oleh 8 m?',
        ),
        ('1.6 L', '1.6 L'),
      ),
      (
        (
          'For a stated liquid, 2 L has mass 1.6 kg. Find the mass of 5 L at the same rate.',
          'Bagi cecair diberi, 2 L berjisim 1.6 kg. Cari jisim 5 L pada kadar sama.',
        ),
        ('4 kg', '4 kg'),
      ),
    ],
    [
      (
        (
          'A uniform 4 m ribbon has mass 120 g. Find the mass of 1.5 m.',
          'Reben seragam 4 m berjisim 120 g. Cari jisim 1.5 m.',
        ),
        ('45 g', '45 g'),
      ),
    ],
  ),
  YearSixLesson(
    '6.1.1',
    (
      'An equal-sided drawing may be assumed regular without checking angles.',
      'Lukisan sama sisi mungkin dianggap sekata tanpa menyemak sudut.',
    ),
    (
      'A regular polygon has equal sides and equal interior angles. Draw on suitable paper or software, then measure sides and interior angles. Include polygons from three to eight sides.',
      'Poligon sekata mempunyai sisi sama panjang dan sudut pedalaman sama besar. Lukis pada kertas sesuai atau perisian, kemudian ukur sisi dan sudut. Sertakan poligon tiga hingga lapan sisi.',
    ),
    (
      'Draw a square on a grid. Its four sides are equal and each interior angle measures 90 degrees. A non-square rectangle has equal angles but is not regular.',
      'Lukis segi empat sama pada grid. Empat sisinya sama panjang dan setiap sudut pedalaman ialah 90 darjah. Segi empat tepat bukan segi empat sama mempunyai sudut sama tetapi tidak sekata.',
    ),
    [
      (
        (
          'Draw a regular triangle and measure its interior angles.',
          'Lukis segi tiga sekata dan ukur sudut pedalamannya.',
        ),
        (
          'Three equal sides; each angle about 60 degrees.',
          'Tiga sisi sama; setiap sudut kira-kira 60 darjah.',
        ),
      ),
      (
        (
          'Draw a regular hexagon with a ruler/compass or software. Measure an interior angle.',
          'Lukis heksagon sekata dengan pembaris/jangka lukis atau perisian. Ukur satu sudut pedalaman.',
        ),
        (
          'Six equal sides; each interior angle about 120 degrees.',
          'Enam sisi sama; setiap sudut pedalaman kira-kira 120 darjah.',
        ),
      ),
    ],
    [
      (
        (
          'Draw a regular octagon using software. Measure sides and angles to check.',
          'Lukis oktagon sekata menggunakan perisian. Ukur sisi dan sudut untuk menyemak.',
        ),
        (
          'Eight equal sides; each interior angle about 135 degrees.',
          'Lapan sisi sama; setiap sudut pedalaman kira-kira 135 darjah.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '6.1.2',
    (
      'The wrong protractor scale may be read.',
      'Skala protraktor yang salah mungkin dibaca.',
    ),
    (
      'Draw a baseline ray, place the protractor centre at its endpoint, align zero to the ray, mark the required angle and draw the second ray. Use angles at most 180 degrees.',
      'Lukis sinar asas, letakkan pusat protraktor di hujungnya, jajarkan sifar pada sinar, tandakan sudut dan lukis sinar kedua. Gunakan sudut tidak melebihi 180 darjah.',
    ),
    (
      'For 65 degrees, start at the zero aligned with the baseline, mark 65 on that same scale, then join the vertex to the mark. Check that the angle is acute.',
      'Bagi 65 darjah, mula pada sifar yang sejajar garis asas, tandakan 65 pada skala sama dan sambung bucu dengan tanda. Semak bahawa sudut itu tirus.',
    ),
    [
      (
        ('Construct an angle of 40 degrees.', 'Bina sudut 40 darjah.'),
        (
          'An acute 40-degree angle, measured from the aligned zero.',
          'Sudut tirus 40 darjah, diukur daripada sifar sejajar.',
        ),
      ),
      (
        ('Construct an angle of 120 degrees.', 'Bina sudut 120 darjah.'),
        ('An obtuse 120-degree angle.', 'Sudut cakah 120 darjah.'),
      ),
    ],
    [
      (
        (
          'Construct 150 degrees and explain which scale you used.',
          'Bina 150 darjah dan jelaskan skala yang digunakan.',
        ),
        (
          '150-degree obtuse angle; scale starts at baseline zero.',
          'Sudut cakah 150 darjah; skala bermula pada sifar garis asas.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '6.2.1',
    (
      'The radius and diameter may be treated as equal lengths.',
      'Jejari dan diameter mungkin dianggap sama panjang.',
    ),
    (
      'The centre is equally distant from the circumference. A radius joins centre to circumference. A diameter joins two circumference points through the centre, so diameter = 2 × radius.',
      'Pusat berjarak sama dari lilitan. Jejari menyambung pusat ke lilitan. Diameter menyambung dua titik lilitan melalui pusat, maka diameter = 2 × jejari.',
    ),
    (
      'In a circle of radius 3 cm, a line through the centre from one edge to the other measures 6 cm: the diameter.',
      'Dalam bulatan berjejari 3 cm, garis melalui pusat dari satu tepi ke tepi bertentangan berukuran 6 cm: diameter.',
    ),
    [
      (
        ('Radius = 4 cm. Find diameter.', 'Jejari = 4 cm. Cari diameter.'),
        ('8 cm', '8 cm'),
      ),
      (
        ('Diameter = 14 cm. Find radius.', 'Diameter = 14 cm. Cari jejari.'),
        ('7 cm', '7 cm'),
      ),
    ],
    [
      (
        (
          'Does every line joining two points on a circle form a diameter? Explain.',
          'Adakah setiap garis yang menyambung dua titik pada bulatan ialah diameter? Jelaskan.',
        ),
        (
          'No; a diameter must pass through the centre.',
          'Tidak; diameter mesti melalui pusat.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '6.2.2',
    (
      'The compass opening may be set to the diameter.',
      'Bukaan jangka lukis mungkin ditetapkan kepada diameter.',
    ),
    (
      'Mark the centre. Set the compass opening to the required radius using a ruler. Keep it fixed while drawing. Label a radius and a diameter through the centre.',
      'Tandakan pusat. Tetapkan bukaan jangka lukis kepada jejari menggunakan pembaris. Kekalkan bukaan semasa melukis. Label jejari dan diameter melalui pusat.',
    ),
    (
      'To draw radius 2.5 cm, open the compass to 2.5 cm. Draw the circle about O. Label OA = 2.5 cm and a diameter AB = 5 cm.',
      'Untuk jejari 2.5 cm, buka jangka lukis kepada 2.5 cm. Lukis bulatan berpusat O. Label OA = 2.5 cm dan diameter AB = 5 cm.',
    ),
    [
      (
        (
          'Draw and label a circle of radius 3 cm.',
          'Lukis dan label bulatan berjejari 3 cm.',
        ),
        (
          'Centre labelled; radius 3 cm; diameter 6 cm.',
          'Pusat dilabel; jejari 3 cm; diameter 6 cm.',
        ),
      ),
      (
        (
          'Draw a circle with diameter 8 cm. What compass opening is needed?',
          'Lukis bulatan berdiameter 8 cm. Berapakah bukaan jangka lukis?',
        ),
        ('4 cm; labelled diameter 8 cm.', '4 cm; diameter berlabel 8 cm.'),
      ),
    ],
    [
      (
        (
          'Draw radius 1.5 cm and label its diameter.',
          'Lukis jejari 1.5 cm dan label diameternya.',
        ),
        ('Radius 1.5 cm; diameter 3 cm.', 'Jejari 1.5 cm; diameter 3 cm.'),
      ),
    ],
  ),
  YearSixLesson(
    '6.3.1',
    (
      'A contextual length may be identified as radius when it is diameter.',
      'Panjang dalam konteks mungkin dikenal pasti sebagai jejari sedangkan diameter.',
    ),
    (
      'Sketch and label the shape before calculating or constructing. Identify what is given and what is needed. Check the answer against the drawing and units.',
      'Lakar dan label bentuk sebelum mengira atau membina. Kenal pasti maklumat diberi dan dicari. Semak jawapan dengan lukisan dan unit.',
    ),
    (
      'A round badge measures 10 cm across through its centre. That is its diameter, so its radius is 10 ÷ 2 = 5 cm.',
      'Lencana bulat berukuran 10 cm merentasi pusat. Itu diameternya, maka jejari ialah 10 ÷ 2 = 5 cm.',
    ),
    [
      (
        (
          'A circular mat has radius 0.6 m. Find its width through the centre.',
          'Tikar bulat berjejari 0.6 m. Cari lebarnya melalui pusat.',
        ),
        ('1.2 m', '1.2 m'),
      ),
      (
        (
          'A designer needs a regular six-sided sign. Name the shape and give its interior angle.',
          'Pereka memerlukan papan tanda sekata enam sisi. Namakan bentuk dan nyatakan sudut pedalamannya.',
        ),
        ('Regular hexagon; 120 degrees.', 'Heksagon sekata; 120 darjah.'),
      ),
    ],
    [
      (
        (
          'A round lid is 18 cm across its centre. What compass opening draws it at full size?',
          'Penutup bulat berukuran 18 cm merentasi pusat. Berapakah bukaan jangka lukis untuk saiz sebenar?',
        ),
        ('9 cm', '9 cm'),
      ),
    ],
  ),
  YearSixLesson(
    '7.1.1',
    (
      'Grid steps may be reported as real distances without applying the scale.',
      'Langkah grid mungkin dilaporkan sebagai jarak sebenar tanpa menggunakan skala.',
    ),
    (
      'Read coordinates as horizontal then vertical. Count horizontal and vertical differences separately, then multiply each by the supplied distance per grid unit. Do not infer a diagonal distance.',
      'Baca koordinat mengufuk dahulu kemudian mencancang. Kira beza mengufuk dan mencancang secara berasingan, kemudian darab dengan jarak setiap unit grid. Jangan andaikan jarak pepenjuru.',
    ),
    (
      'A(1,2), B(5,5), scale 1 unit = 200 m. Horizontal: 4 × 200 = 800 m. Vertical: 3 × 200 = 600 m.',
      'A(1,2), B(5,5), skala 1 unit = 200 m. Mengufuk: 4 × 200 = 800 m. Mencancang: 3 × 200 = 600 m.',
    ),
    [
      (
        (
          'A(2,1), B(6,1); 1 unit = 50 m. Find horizontal distance.',
          'A(2,1), B(6,1); 1 unit = 50 m. Cari jarak mengufuk.',
        ),
        ('200 m', '200 m'),
      ),
      (
        (
          'C(3,2), D(3,7); 1 unit = 0.5 km. Find vertical distance.',
          'C(3,2), D(3,7); 1 unit = 0.5 km. Cari jarak mencancang.',
        ),
        ('2.5 km', '2.5 km'),
      ),
    ],
    [
      (
        (
          'P(1,1), Q(4,3); 1 unit = 100 m. Find horizontal and vertical distances.',
          'P(1,1), Q(4,3); 1 unit = 100 m. Cari jarak mengufuk dan mencancang.',
        ),
        (
          'Horizontal 300 m; vertical 200 m.',
          'Mengufuk 300 m; mencancang 200 m.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '7.2.1',
    (
      'Only one side may be simplified or the order reversed.',
      'Hanya satu bahagian mungkin dipermudahkan atau tertib diterbalikkan.',
    ),
    (
      'Keep the named order and use matching units. Divide both quantities by the same common factor until the ratio is simplest.',
      'Kekalkan tertib kuantiti dan gunakan unit sepadan. Bahagi kedua-dua kuantiti dengan faktor sepunya sama sehingga nisbah termudah.',
    ),
    (
      'Red:blue = 12:18 = 2:3 after dividing both by 6. Blue:red is 3:2, a different order.',
      'Merah:biru = 12:18 = 2:3 selepas kedua-duanya dibahagi 6. Biru:merah ialah 3:2, tertib berbeza.',
    ),
    [
      (('Simplify 15:25.', 'Permudahkan 15:25.'), ('3:5', '3:5')),
      (
        (
          '8 boys and 12 girls: find girls:boys in simplest form.',
          '8 murid lelaki dan 12 murid perempuan: cari perempuan:lelaki dalam bentuk termudah.',
        ),
        ('3:2', '3:2'),
      ),
    ],
    [(('Simplify 21:14.', 'Permudahkan 21:14.'), ('3:2', '3:2'))],
  ),
  YearSixLesson(
    '7.3.1',
    (
      'A fixed amount may be added instead of scaling both ratio parts.',
      'Amaun tetap mungkin ditambah dan bukannya menskalakan kedua-dua bahagian nisbah.',
    ),
    (
      'Draw equal ratio units. If one quantity is known, find one unit then the other. If the total is known, divide it by the sum of the ratio parts first.',
      'Lukis unit nisbah sama besar. Jika satu kuantiti diketahui, cari satu unit kemudian kuantiti lain. Jika jumlah diketahui, bahagi dengan jumlah bahagian nisbah dahulu.',
    ),
    (
      'A:B = 2:3 and total = 40. Five units = 40, so one unit = 8. A = 16 and B = 24.',
      'A:B = 2:3 dan jumlah = 40. Lima unit = 40, maka satu unit = 8. A = 16 dan B = 24.',
    ),
    [
      (
        ('A:B = 3:4. A = 15. Find B.', 'A:B = 3:4. A = 15. Cari B.'),
        ('20', '20'),
      ),
      (
        ('Share 42 in ratio 2:5.', 'Bahagikan 42 mengikut nisbah 2:5.'),
        ('12 and 30', '12 dan 30'),
      ),
    ],
    [
      (
        (
          'A:B = 4:3; total 56. Find both.',
          'A:B = 4:3; jumlah 56. Cari kedua-duanya.',
        ),
        ('A = 32; B = 24', 'A = 32; B = 24'),
      ),
    ],
  ),
  YearSixLesson(
    '7.4.1',
    (
      'A ratio part may be mistaken for a count or the full total.',
      'Bahagian nisbah mungkin disalah anggap sebagai bilangan atau jumlah keseluruhan.',
    ),
    (
      'Label each ratio part with its quantity. Choose a unit-rate or bar model. For coordinate routes, use the stated scale and the specified horizontal/vertical path.',
      'Label setiap bahagian nisbah dengan kuantitinya. Pilih kadar seunit atau model bar. Bagi laluan koordinat, gunakan skala dan laluan mengufuk/mencancang yang dinyatakan.',
    ),
    (
      'A drink uses concentrate:water = 1:4. For 2.5 L total, five units = 2.5 L, so concentrate = 0.5 L and water = 2 L.',
      'Minuman menggunakan pati:air = 1:4. Bagi jumlah 2.5 L, lima unit = 2.5 L, maka pati = 0.5 L dan air = 2 L.',
    ),
    [
      (
        (
          'A recipe uses flour:sugar = 3:2. Flour is 450 g. Find sugar.',
          'Resipi menggunakan tepung:gula = 3:2. Tepung 450 g. Cari gula.',
        ),
        ('300 g', '300 g'),
      ),
      (
        (
          'Walk horizontally from (1,2) to (5,2), then vertically to (5,4). Scale 100 m per unit. Find route length.',
          'Berjalan mengufuk dari (1,2) ke (5,2), kemudian mencancang ke (5,4). Skala 100 m seunit. Cari panjang laluan.',
        ),
        ('600 m', '600 m'),
      ),
    ],
    [
      (
        (
          'Mix red:white paint in ratio 2:3 to make 1.5 L. Find each volume.',
          'Campur cat merah:putih pada nisbah 2:3 untuk menghasilkan 1.5 L. Cari setiap isi padu.',
        ),
        ('Red 0.6 L; white 0.9 L.', 'Merah 0.6 L; putih 0.9 L.'),
      ),
    ],
  ),
  YearSixLesson(
    '8.1.1',
    (
      'Sector angles may be treated directly as pupil counts.',
      'Sudut sektor mungkin dianggap terus sebagai bilangan murid.',
    ),
    (
      'A full pie chart is 360 degrees. Link 180 degrees to half, 90 to a quarter and 45 to an eighth. Multiply the fraction by the total to find a quantity.',
      'Carta pai penuh ialah 360 darjah. Hubungkan 180 darjah dengan separuh, 90 dengan suku dan 45 dengan satu perlapan. Darab pecahan dengan jumlah untuk mencari kuantiti.',
    ),
    (
      'For 40 pupils, a 90-degree sector represents 1/4 × 40 = 10 pupils. A 180-degree sector represents 20 pupils.',
      'Bagi 40 murid, sektor 90 darjah mewakili 1/4 × 40 = 10 murid. Sektor 180 darjah mewakili 20 murid.',
    ),
    [
      (
        (
          'A chart represents 80 books. How many does a 45-degree sector represent?',
          'Carta mewakili 80 buku. Berapa buku diwakili sektor 45 darjah?',
        ),
        ('10 books', '10 buku'),
      ),
      (
        (
          'A chart has sectors 180, 90 and 45 degrees. Find the missing sector angle.',
          'Carta mempunyai sektor 180, 90 dan 45 darjah. Cari sudut sektor yang belum diisi.',
        ),
        ('45 degrees', '45 darjah'),
      ),
    ],
    [
      (
        (
          'Draw a pie chart for 16 votes: A=8, B=4, C=2, D=2. Label sector angles.',
          'Lukis carta pai bagi 16 undi: A=8, B=4, C=2, D=2. Label sudut sektor.',
        ),
        ('A 180; B 90; C 45; D 45 degrees.', 'A 180; B 90; C 45; D 45 darjah.'),
      ),
    ],
  ),
  YearSixLesson(
    '8.2.1',
    (
      'An unlikely event may be called impossible.',
      'Peristiwa kurang berkemungkinan mungkin dianggap mustahil.',
    ),
    (
      'List the possible outcomes under the stated conditions. An event can occur if at least one permitted outcome supports it; it cannot occur if none do. Give a reason.',
      'Senaraikan kesudahan yang mungkin mengikut syarat diberi. Peristiwa boleh berlaku jika sekurang-kurangnya satu kesudahan menyokongnya; tidak boleh berlaku jika tiada. Berikan alasan.',
    ),
    (
      'A bag contains only red and blue counters. Drawing red can occur; drawing green cannot occur because no green counter is present.',
      'Beg hanya mengandungi pembilang merah dan biru. Mengambil merah boleh berlaku; mengambil hijau tidak boleh berlaku kerana tiada pembilang hijau.',
    ),
    [
      (
        (
          'A standard die has faces 1 to 6. Can it show 7? Explain.',
          'Dadu biasa mempunyai muka 1 hingga 6. Bolehkah mendapat 7? Jelaskan.',
        ),
        ('No; 7 is not a possible face.', 'Tidak; tiada muka bernombor 7.'),
      ),
      (
        (
          'A bag has 9 blue and 1 yellow counter. Can yellow be drawn?',
          'Beg mempunyai 9 pembilang biru dan 1 kuning. Bolehkah kuning diambil?',
        ),
        (
          'Yes; a yellow counter is present, though less likely than blue.',
          'Ya; pembilang kuning ada walaupun kurang berkemungkinan berbanding biru.',
        ),
      ),
    ],
    [
      (
        (
          'A spinner has only 2, 4, 6 and 8. Can an odd number occur? Why?',
          'Pemutar hanya mempunyai 2, 4, 6 dan 8. Bolehkah nombor ganjil diperoleh? Mengapa?',
        ),
        (
          'No; every available number is even.',
          'Tidak; semua nombor yang ada ialah genap.',
        ),
      ),
    ],
  ),
  YearSixLesson(
    '8.2.2',
    (
      'More likely may be taken to mean certain.',
      'Besar kemungkinan mungkin dianggap pasti.',
    ),
    (
      'For equally drawable counters, compare counts. Use impossible, less likely, equally likely, more likely and certain, and justify using the available outcomes. More likely does not guarantee the next draw.',
      'Bagi pembilang yang sama peluang diambil, bandingkan bilangan. Gunakan mustahil, kecil kemungkinan, sama kemungkinan, besar kemungkinan dan pasti dengan alasan berdasarkan kesudahan. Besar kemungkinan tidak menjamin cabutan seterusnya.',
    ),
    (
      'A bag has 3 red and 1 blue counter. Red is more likely than blue but not certain. Green is impossible. Drawing red or blue is certain.',
      'Beg mempunyai 3 pembilang merah dan 1 biru. Merah lebih berkemungkinan tetapi bukan pasti. Hijau mustahil. Mengambil merah atau biru ialah pasti.',
    ),
    [
      (
        (
          'A bag has 5 red and 5 blue counters. Compare drawing red with blue.',
          'Beg mempunyai 5 pembilang merah dan 5 biru. Bandingkan mengambil merah dengan biru.',
        ),
        ('Equally likely.', 'Sama kemungkinan.'),
      ),
      (
        (
          'A bag has 1 red and 7 blue counters. Describe drawing red compared with blue.',
          'Beg mempunyai 1 pembilang merah dan 7 biru. Huraikan mengambil merah berbanding biru.',
        ),
        (
          'Red is less likely; blue is more likely, not certain.',
          'Merah kecil kemungkinan; biru besar kemungkinan, bukan pasti.',
        ),
      ),
    ],
    [
      (
        (
          'Only 6 yellow counters are in a bag. Classify drawing yellow and drawing red.',
          'Hanya 6 pembilang kuning dalam beg. Kelaskan mengambil kuning dan mengambil merah.',
        ),
        ('Yellow certain; red impossible.', 'Kuning pasti; merah mustahil.'),
      ),
    ],
  ),
  YearSixLesson(
    '8.3.1',
    (
      'An observed chart may be used to guarantee a future random event.',
      'Carta pemerhatian mungkin digunakan untuk menjamin peristiwa rawak seterusnya.',
    ),
    (
      'Identify what the data actually describes. Use the total to interpret a pie chart, then distinguish a statement about recorded data from a claim about future events.',
      'Kenal pasti perkara yang diterangkan oleh data. Gunakan jumlah untuk mentafsir carta pai, kemudian bezakan pernyataan data direkod dengan dakwaan tentang peristiwa akan datang.',
    ),
    (
      'A chart of 40 lunch choices has a 180-degree rice sector: 20 pupils chose rice. It does not guarantee that the next pupil asked will choose rice.',
      'Carta 40 pilihan makan mempunyai sektor nasi 180 darjah: 20 murid memilih nasi. Ini tidak menjamin murid seterusnya akan memilih nasi.',
    ),
    [
      (
        (
          'A chart of 64 votes has a 90-degree bus sector. How many bus votes?',
          'Carta 64 undi mempunyai sektor bas 90 darjah. Berapa undi bas?',
        ),
        ('16 votes', '16 undi'),
      ),
      (
        (
          'A bag has 6 red and 2 blue counters. Is a red draw guaranteed? Explain.',
          'Beg mempunyai 6 pembilang merah dan 2 biru. Adakah merah dijamin? Jelaskan.',
        ),
        (
          'No. Red is more likely, but blue can still be drawn.',
          'Tidak. Merah lebih berkemungkinan, tetapi biru masih boleh diambil.',
        ),
      ),
    ],
    [
      (
        (
          'A chart of 48 pupils has a 45-degree walking sector. Find walkers; say whether it proves tomorrow’s choices.',
          'Carta 48 murid mempunyai sektor berjalan 45 darjah. Cari bilangan pejalan; adakah ini membuktikan pilihan esok?',
        ),
        (
          '6 pupils; no, it describes the recorded choices only.',
          '6 murid; tidak, ini hanya menerangkan pilihan direkod.',
        ),
      ),
    ],
  ),
];

TeachingPack createYearSixSkillPack(String code, String language) {
  final lesson = yearSixLessons.firstWhere((l) => l.code == code);
  final skill = curriculumSkills.firstWhere((s) => s.code == code);
  final ms = language == 'ms' || language == 'Bahasa Melayu';
  String tr((String, String) pair) => ms ? pair.$2 : pair.$1;
  List<PracticeItem> items(
    List<((String, String), (String, String))> pairs,
  ) => [
    for (final (q, a) in pairs) PracticeItem(tr(q), tr(a), skillId: skill.id),
  ];
  return TeachingPack(
    id: teachingId('pack'),
    templateId: 'year6-skill-$code',
    title: skill.label(ms ? 'ms' : 'en'),
    topic: ms ? skill.topicMs : skill.topicEn,
    difficulty: 'Standard',
    language: ms ? 'Bahasa Melayu' : 'English',
    observation: tr(lesson.error),
    explanation: tr(lesson.explanation),
    example: tr(lesson.example),
    teachingNotes: tr(yearSixTeachingStrategies[code.split('.').first]!),
    questions: [
      ...items(lesson.practice),
      if (extendedYearSixQuestions[code] case final q?)
        PracticeItem(ms ? q.$2 : q.$1, ms ? q.$4 : q.$3, skillId: skill.id),
    ],
    followUp: items(lesson.followUp),
    updatedAt: DateTime.now(),
    skillIds: [skill.id],
    sourceNote:
        '${skill.source}. ${ms ? 'Aktiviti asal TeachVision berdasarkan peta penyelidikan; bukan soalan buku teks KPM. Semakan guru diperlukan.' : 'Original TeachVision activities aligned to the research map; not KPM textbook exercises. Teacher review required.'}',
  );
}
