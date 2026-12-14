"""Original TeachVision lesson drafts. Absolute-path, non-destructive output."""
from pathlib import Path
import json, math, hashlib, sys
from fractions import Fraction as F
from decimal import Decimal as D

ROOT=Path(r'C:\Users\laisi\obsidian\FYP2')
OUT=ROOT/'D_Output'/'TeachVision_Year6_Teaching_Packs'
MAP=json.loads((ROOT/'D_Output/TeachVision_Year6_Research_2026-10-21/curriculum-map.json').read_text(encoding='utf-8'))
PACKS=[]
def add(code,title,prior,materials,explain,bm,visual,examples,activity,diagnostic,practice,assessment,reassessment,support):
    PACKS.append(dict(code=code,title=title,prior=prior,materials=materials,explain=explain,bm=bm,visual=visual,examples=examples,activity=activity,diagnostic=diagnostic,practice=practice,assessment=assessment,reassessment=reassessment,support=support))

add('1.1.1','Read and write numbers to ten million','Place value to one million; zero as a placeholder.','Digit cards; place-value chart; mini-whiteboards.',
'Read the millions group, then the thousands group, then the ones group. A zero holds a place even when it is not spoken.',
'Baca nombor mengikut kumpulan juta, ribu dan sa. Sifar mengekalkan nilai tempat.',
'Millions | Thousands | Ones\n       4 |       072 |  015\n4 000 000 + 70 000 + 2 000 + 10 + 5',
['4 072 015: split into 4 | 072 | 015. Read “four million seventy-two thousand and fifteen”; BM: “empat juta tujuh puluh dua ribu lima belas”. The 0 in 072 keeps the hundred-thousands position.',
'“Nine million six thousand and eight”: write groups 9 | 006 | 008, giving 9 006 008. Check that the thousands and ones groups each contain three digits.'],
'Pairs build 2 050 304 with cards, read it to a partner, then change only the ten-thousands digit to 8. Partner writes the new number (2 080 304) and explains the changed value.',
[('What is the value of 7 in 370 204?','70 000.'),('Write six hundred thousand and five in digits.','600 005.')],
[('Write 3 040 006 in words.','Three million forty thousand and six.'),('Write eight million two hundred thousand and nine in digits.','8 200 009.'),('What is the value of 5 in 5 018 204?','5 000 000.'),('Write 10 000 000 in words.','Ten million.')],
[('Write seven million thirty thousand and four in digits; show the three groups.','7 | 030 | 004 = 7 030 004.'),('Read 6 005 090 and explain the zeros.','Six million five thousand and ninety; zeros preserve unoccupied place-value columns.')],
[('Write two million nine thousand and six in digits.','2 009 006.'),('Write 9 070 008 in words.','Nine million seventy thousand and eight.')],
'If zeros disappear, use three boxes per group before removing the chart. If fluent, ask for two different numbers containing three zeros and justify their readings.')

add('1.1.2','Represent numbers and recognise patterns','Place value and counting in equal steps.','Number-line strips; counters labelled 100 000; digit cards.',
'A number line shows position and equal intervals. Test a pattern rule on every adjacent pair, not just the first pair.',
'Semak beza antara setiap dua nombor berturutan. Jarak yang sama mewakili nilai yang sama.',
'2 000 000 --(+250 000)--> 2 250 000 --(+250 000)--> 2 500 000\n2 500 000 = 2 000 000 + 500 000',
['2 500 000 lies halfway between 2 000 000 and 3 000 000 because each half-interval is 500 000.',
'8 000 000, 7 600 000, 7 200 000: the differences are −400 000 and −400 000. Continue with 6 800 000; verify by subtracting again.'],
'Groups mark 1 000 000 to 3 000 000 in steps of 500 000. One student hides a label; another restores it using equal spacing. Then create a decreasing pattern and exchange it.',
[('Continue 100 000, 200 000, __.','300 000.'),('Which is greater: 2 040 000 or 2 400 000?','2 400 000.')],
[('Expand 6 250 000 by place value.','6 000 000 + 200 000 + 50 000.'),('Continue 3 000 000, 3 500 000, 4 000 000, __.','4 500 000.'),('Fill 9 000 000, __, 8 000 000 using equal steps.','8 500 000.'),('Where is 4 750 000 between 4 500 000 and 5 000 000?','Halfway.')],
[('Represent 7 500 000 on a line from 7 000 000 to 8 000 000 and explain.','Midpoint; 500 000 from each end.'),('Continue 6 400 000, 6 100 000, 5 800 000 and state the rule.','5 500 000; subtract 300 000.')],
[('Continue 1 250 000, 1 500 000, 1 750 000.','2 000 000; add 250 000.'),('Expand 8 060 000.','8 000 000 + 60 000.')],
'If step size changes unintentionally, draw equal jumps and label each difference. Extension: create two different rules that share the same first number and compare their fifth terms.')

add('1.1.3','Read and write fractional millions','Unit fractions; mixed numbers; meaning of one million.','Equal paper strips; million labels; fraction cards.',
'The whole bar means one million, not one object. A mixed number combines whole millions and a fraction of another million.',
'Satu bar mewakili satu juta. Nyatakan unit juta apabila membaca pecahan.',
'One million: [1/4][1/4][1/4][1/4]\nThree quarters of a million: [###][###][###][   ]',
['A town library network records 3/4 million loans. Read “three quarters of a million”; BM “tiga perempat juta”. Shade three of four equal parts of a million bar.',
'Two full million bars and five of eight parts of another bar give 2 5/8 million. Read “two and five eighths million”; BM “dua lima perlapan juta”.'],
'Pairs match spoken labels, symbols and bars for 1/2, 3/4, 4/5, 7/8 and 9/10 million. Add whole bars to make mixed numbers and let the partner read them.',
[('How many quarters make a whole?','4.'),('What does the 2 mean in 2 1/5?','Two wholes.')],
[('Write half a million using a fraction.','1/2 million.'),('Read 4/5 million in words.','Four fifths of a million.'),('Write two and three quarters million using numerals.','2 3/4 million.'),('Describe a bar model for 1 7/8 million.','One full million bar plus seven of eight equal parts of another.')],
[('Write “three and nine tenths million” as a mixed number.','3 9/10 million.'),('Read 5 1/2 million and describe its model.','Five and a half million; five whole bars and half of a sixth.')],
[('Write “six and one quarter million” in numerals.','6 1/4 million.'),('Read 7/8 million.','Seven eighths of a million.')],
'If the million unit is omitted, label the whole before shading. If mixed numbers are confused, physically separate full bars from the fractional bar. Extension: represent the same quantity using different equivalent fractions.')

add('1.1.4','Read and write decimal millions','Tenths, hundredths and thousandths; number words.','Place-value chart headed million; number cards.',
'In decimal millions, digits after the point are tenths, hundredths and thousandths of a million. Read decimal digits individually.',
'Baca digit selepas titik perpuluhan satu demi satu dan sebut unit juta.',
'Million units | tenths | hundredths | thousandths\n            2 |      0 |          4 |           5\n                         2.045 million',
['2.045 million tickets: read “two point zero four five million”; BM “dua perpuluhan sifar empat lima juta”. The zero tenths must remain.',
'“Six point three zero eight million” becomes 6.308 million. Place 3 in tenths, 0 in hundredths and 8 in thousandths; read back to check.'],
'One student reads 1.206, 4.030 and 7.005 million; the partner builds each on a place-value chart. Swap roles and explain why dropping an internal zero changes the number.',
[('Read 0.25.','Zero point two five.'),('Which is larger: 0.5 or 0.05?','0.5.')],
[('Read 3.125 million.','Three point one two five million.'),('Write eight point zero seven million.','8.07 million.'),('Write five point zero zero four million.','5.004 million.'),('Are 2.50 million and 2.5 million equal? Explain.','Yes; a trailing zero does not change the value.')],
[('Write nine point zero two six million, then read it back.','9.026 million; nine point zero two six million.'),('Explain why 1.05 million is not 1.5 million.','Five hundredths of a million differs from five tenths of a million.')],
[('Write four point zero zero nine million.','4.009 million.'),('Read 6.240 million.','Six point two four zero million; also equivalent in value to 6.24 million.')],
'If zero places are lost, fill each chart column before writing the numeral. Extension: order three decimal-million quantities and explain using place values.')

add('1.1.5','Convert whole numbers and millions','Fraction equivalence; multiplying/dividing by powers of ten.','Million bar; place-value chart.',
'To change millions into a count, multiply by 1 000 000. To change a count into millions, divide by 1 000 000.',
'Darab dengan satu juta untuk mendapat nombor bulat. Bahagi dengan satu juta untuk menulis dalam unit juta.',
'0.625 million <--> 625 000 <--> 5/8 million\nOne million split into 8 equal parts: each part = 125 000',
['2.375 million = 2 million + 0.375 million = 2 000 000 + 375 000 = 2 375 000. Conversely divide 2 375 000 by 1 000 000.',
'3/8 million: 1 000 000 ÷ 8 = 125 000; multiply by 3 to obtain 375 000. Thus 375 000 = 0.375 million = 3/8 million.'],
'Make matching triples for 500 000, 750 000 and 1 250 000: whole-number card, decimal-million card and fractional-million card. Require a calculation to justify every match.',
[('What is 1/2 of 100?','50.'),('What is 0.4 × 1 000?','400.')],
[('Convert 0.8 million to a whole number.','800 000.'),('Convert 1 3/4 million to a whole number.','1 750 000.'),('Write 2 125 000 in decimal millions.','2.125 million.'),('Write 500 000 as a fraction of a million.','1/2 million.')],
[('Convert 4 3/5 million to a whole number and decimal millions.','4 600 000; 4.6 million.'),('Write 875 000 as decimal and fractional millions.','0.875 million; 7/8 million.')],
[('Convert 3.250 million to a whole number.','3 250 000.'),('Write 1 500 000 in fractional millions.','1 1/2 million.')],
'If students multiply by 100 instead, write the unit equation 1 million = 1 000 000 first. Extension: explain why 0.125 million is larger than 125.')

add('1.2.1','Operate with whole numbers and millions','Conversions to millions; four operations; inverse operations.','Operation cards; bar models; calculators for checking only.',
'Make units consistent. Calculate brackets first, then multiplication/division, then addition/subtraction; work left to right among operations of equal priority.',
'Samakan unit dahulu. Selesaikan tanda kurung sebelum operasi lain. Semak anu menggunakan operasi songsang.',
'(2.5 + 0.75) million × 2\n          3.25 million × 2 = 6.5 million',
['(2 1/2 million + 750 000) × 2: convert 750 000 to 0.75 million. The bracket gives 3.25 million; double it to get 6.5 million.',
'□ ÷ 4 = 0.6 million. Multiply both sides by 4: □ = 2.4 million. Check 2 400 000 ÷ 4 = 600 000.'],
'Pairs compare 2 million + 0.5 million × 3 with (2 million + 0.5 million) × 3. Use an operation tree: answers 3.5 million and 7.5 million. Explain why the brackets matter.',
[('Calculate 12 − 3 × 2.','6.'),('Convert 1/4 million to a whole number.','250 000.')],
[('2 000 000 + 750 000 = ?','2 750 000.'),('3.5 million − 1 1/4 million = ?','2.25 million.'),('(1.2 million + 300 000) ÷ 3 = ?','500 000.'),('□ − 0.8 million = 1.7 million.','□ = 2.5 million.')],
[('Calculate 4 million − 0.5 million × 3; explain order.','2.5 million; multiply first.'),('Find □ in (□ + 250 000) ÷ 5 = 300 000.','□ = 1 250 000: 300 000 × 5 − 250 000.')],
[('(2 million − 500 000) × 2 = ?','3 million.'),('□ ÷ 3 = 0.7 million.','□ = 2.1 million.')],
'If unit mixing occurs, rewrite everything as whole numbers first. If order is weak, box the first operation. Extension: create a bracketed and unbracketed pair with different answers.')

add('1.3.1','Prime and composite numbers','Factors and exact division.','Counters; 1–100 grid; factor-pair cards.',
'A prime number has exactly two positive factors. A composite number has more than two. Zero and one are neither.',
'Nombor perdana mempunyai tepat dua faktor positif. Sifar dan satu bukan nombor perdana atau nombor gubahan.',
'13: 1 × 13 only           -> prime\n12: 1 × 12, 2 × 6, 3 × 4 -> composite',
['For 17, test division by 2, 3 and 4; none divides exactly. No new factor pair can begin beyond √17. Only 1 and 17 remain: prime. Students may instead check all smaller divisors.',
'For 21, 3 × 7 gives a factor pair besides 1 × 21. Its factors are 1, 3, 7 and 21, so it is composite. Odd does not mean prime.'],
'Build all rectangular arrays for 12 and 13 counters. Sort 1, 2, 9, 19 and 25 into prime/composite/neither; justify with factors. Extend the class grid by crossing out multiples.',
[('List the factors of 6.','1, 2, 3, 6.'),('Does 4 divide 18 exactly?','No.')],
[('Classify 2.','Prime: factors 1 and 2.'),('Classify 1.','Neither; only one positive factor.'),('Classify 49.','Composite: 7 × 7.'),('Which are prime: 11, 15, 23, 27?','11 and 23.')],
[('Classify 29 and justify.','Prime; only 1 and 29 divide it exactly.'),('Explain why “all odd numbers are prime” is false.','For example 9 is odd but has factors 1, 3, 9.')],
[('Classify 31.','Prime.'),('Classify 35 and give a factor pair.','Composite; 5 × 7.')],
'If students count factor pairs instead of factors, list unique factors explicitly. Extension: explain why 2 is the only even prime.')

add('1.4.1','Solve whole-number and million problems','Number forms, operations and prime/composite classification.','Problem cards; bar-model strips.',
'Name the unknown, put quantities in the same unit, choose operations and check the result in the story.',
'Kenal pasti anu, samakan unit, bina ayat matematik dan semak jawapan mengikut situasi.',
'Total 2.5 million\n[used 750 000][remaining 1 750 000]\nremaining -> five equal groups',
['A publisher has 2.5 million sheets, uses 750 000, then shares the rest equally among 5 centres. Remaining = 2 500 000 − 750 000 = 1 750 000; each gets 350 000 sheets. Check 5 × 350 000 + 750 000 = 2 500 000.',
'A club wants equal teams of more than one student from 23 students, with more than one team and none left over. 23 is prime, so no such arrangement exists. Adding one student makes 24; for example 4 teams of 6 work.'],
'Pairs annotate a story: 1.2 million flyers over 3 equal delivery rounds. Draw three bars, find each share (400 000), then write a reverse question with the total unknown.',
[('Convert 1.5 million to a whole number.','1 500 000.'),('Is 15 prime? Give a reason.','No; 3 × 5 = 15.')],
[('Two centres receive 1/2 million and 0.75 million books. Total?','1 250 000 books.'),('A factory makes 3 million items in 6 equal batches. Per batch?','500 000 items.'),('2.8 million tokens lose 600 000 in circulation. Remaining?','2 200 000 tokens.'),('Can 17 counters make equal rows with more than one row and more than one counter per row?','No; 17 is prime.')],
[('From 4 million sheets, reserve 1 million and share the rest among 6 schools. How many each?','500 000 sheets: (4 000 000 − 1 000 000) ÷ 6.'),('A fund has an unknown total. After spending 250 000, 1.75 million remains. Find the total.','2 000 000; add 250 000 back.')],
[('Share 3.6 million items equally among 4 depots.','900 000 items each.'),('Can 21 students form equal teams of 3? Explain.','Yes: 7 teams; 21 is composite.')],
'If operation choice is weak, act out removing versus sharing before calculating. Extension: find two valid team sizes for 24 and prove both.')

add('2.1.1','Dividing fractions','Equivalent fractions; mixed to improper fractions; multiplication.','Equal-length paper fraction bars divided into halves, quarters and eighths; scissors; coloured pencils.',
'Division can ask “How many groups of this size fit?” or “How much is in each equal share?” For nonzero divisors, multiply by the reciprocal of the divisor. Convert mixed numbers first. The answer need not be smaller.',
'Berapa banyak kumpulan sebesar pembahagi dapat dibentuk? Tukar nombor bercampur kepada pecahan tak wajar. Darab dengan salingan pembahagi sahaja.',
'All bars have the same whole. Each box below is 1/8.\n3/4 : [#][#][#][#][#][#][ ][ ]\n1/8 : [#][ ][ ][ ][ ][ ][ ][ ]\nSix 1/8 groups fit in 3/4.\nSharing 3/4 between 2: group A [#][#][#]; group B [#][#][#].\nEach group contains 3/8 of the original whole.',
['3/4 ÷ 1/8: rename 3/4 as 6/8. Six eighth-sized groups fit. Symbolically 3/4 × 8/1 = 24/4 = 6. Check 6 × 1/8 = 3/4.',
'1 1/2 ÷ 3/4: convert to 3/2 ÷ 3/4. Multiply by the divisor’s reciprocal: 3/2 × 4/3 = 12/6 = 2. Check 2 × 3/4 = 1 1/2.',
'3/4 ÷ 2: share six eighths between two students; each receives three eighths. Symbolically 3/4 × 1/2 = 3/8. Here division by a number greater than 1 makes the result smaller.'],
'Pairs model 1 ÷ 1/4 and 3/4 ÷ 1/4 with equal bars. Count groups, write equations (4 and 3), then model 1/2 ÷ 2 as equal sharing (1/4 each). Compare the two meanings; do not merely recite a rule.',
[('Write an equivalent fraction to 3/4 with denominator 8.','6/8.'),('Write 1 1/2 as an improper fraction.','3/2.')],
[('1/2 ÷ 1/4 = ? Draw groups.','2.'),('2 ÷ 2/5 = ?','5.'),('3/4 ÷ 3 = ?','1/4.'),('3/4 ÷ 1 1/2 = ? Convert the divisor first.','1/2: 3/4 ÷ 3/2 = 3/4 × 2/3 = 1/2. The dividend is half of a group of size 1 1/2.')],
[('2 1/4 ÷ 3/4 = ? Show conversion and an inverse check.','9/4 × 4/3 = 3; 3 × 3/4 = 2 1/4.'),('A 2/3 m ribbon is shared equally among 4 students. Length each?','1/6 m; 2/3 × 1/4 = 2/12 = 1/6.')],
[('1 1/2 ÷ 1 1/4 = ? Convert both mixed numbers.','1 1/5: 3/2 ÷ 5/4 = 3/2 × 4/5 = 6/5.'),('A 4/5 L drink is shared equally into 2 cups. Amount in each?','2/5 L.')],
'If equivalent fractions are weak, overlay halves and quarters before using eighths. If both fractions are inverted, keep the dividend card fixed and turn only the divisor card over. Contrast 1/2 ÷ 1/4 = 2 with the incorrect multiplication answer 1/8. Extension: explain why 1/2 ÷ 3/4 = 2/3 without claiming two thirds of a physical object must be a whole group.')

add('2.2.1','Multiply decimals by decimals','Whole-number multiplication; tenths and hundredths.','10-by-10 grid; coloured pencils; place-value chart.',
'Estimate first. Multiply whole-number digits, then restore place value. A tenth of a tenth is a hundredth.',
'Anggarkan dahulu. Satu persepuluh daripada satu persepuluh ialah satu perseratus.',
'0.4 × 0.3: overlap 4 of 10 columns with 3 of 10 rows\nOverlap = 12 of 100 small squares = 0.12',
['0.4 × 0.3: 4 × 3 = 12; tenths × tenths gives hundredths, so 12/100 = 0.12. Since both factors are below 1, 1.2 is unreasonable.',
'1.25 × 0.6: 125 × 6 = 750. Two decimal places plus one gives three: 0.750 = 0.75. Check 1.25 × (6/10) = 7.5/10.'],
'Pairs shade 0.2 × 0.5 on a hundred grid (10 squares). Compare 0.1 and 1.0; explain which fits the shaded area. Then sketch 0.6 × 0.5 (30 squares).',
[('What is 6 × 7?','42.'),('Write 8 hundredths as a decimal.','0.08.')],
[('0.7 × 0.2 = ?','0.14.'),('1.2 × 0.4 = ?','0.48.'),('2.5 × 1.2 = ?','3.'),('0.15 × 0.3 = ?','0.045.')],
[('Calculate 1.5 × 0.8 and explain decimal placement.','1.20 = 1.2; 15 × 8 = 120 with two decimal places.'),('Calculate 0.25 × 0.6. Is the result less than 0.25?','0.15; yes, multiplying by 0.6 takes part of 0.25.')],
[('0.9 × 0.4 = ?','0.36.'),('1.25 × 0.4 = ?','0.5.')],
'If decimal placement is guessed, use hundred-grid area first. Extension: find two decimal factors below 1 with product 0.12 and explain.')

add('2.2.2','Divide decimals by decimals','Whole-number division; equivalent ratios; place value.','Number-line strips; place-value cards.',
'Scale both numbers by the same power of ten until the divisor is whole. The quotient stays the same because the group sizes and total scale together.',
'Darab kedua-dua nombor dengan kuasa sepuluh yang sama sehingga pembahagi menjadi nombor bulat.',
'1.2 ÷ 0.3 = 12 ÷ 3 = 4\n0 --0.3--0.6--0.9--1.2 : four equal jumps',
['2.4 ÷ 0.6: multiply both by 10 to get 24 ÷ 6 = 4. Check 4 × 0.6 = 2.4.',
'0.375 ÷ 0.5: multiply both by 10 to get 3.75 ÷ 5 = 0.75. Check 0.75 × 0.5 = 0.375; scaling only the divisor would change the problem.'],
'Students mark jumps of 0.2 along a number line from 0 to 1.0. Count 5 jumps; compare 1.0 ÷ 0.2 with 10 ÷ 2. Repeat for 0.9 ÷ 0.3.',
[('Calculate 36 ÷ 6.','6.'),('Calculate 0.4 × 10.','4.')],
[('1.8 ÷ 0.3 = ?','6.'),('3.6 ÷ 1.2 = ?','3.'),('0.48 ÷ 0.6 = ?','0.8.'),('0.125 ÷ 0.5 = ?','0.25.')],
[('2.25 ÷ 1.5 = ? Show equivalent division.','22.5 ÷ 15 = 1.5.'),('0.084 ÷ 0.4 = ? Check by multiplication.','0.21; 0.21 × 0.4 = 0.084.')],
[('4.2 ÷ 0.7 = ?','6.'),('0.675 ÷ 0.9 = ?','0.75.')],
'If only one number is scaled, write ×10 above both arrows. If students insist division makes smaller, use the grouping number line. Extension: invent two equivalent decimal divisions with quotient 3.')

add('2.3.1','Convert decimals and percentages above 100%','Percent as per hundred; decimal place value.','Hundred grids; decimal/percent cards.',
'One whole is 100%. More than one whole is more than 100%. Multiply the decimal by 100 to write its percentage; divide a percentage number by 100 for the decimal.',
'Satu keseluruhan bersamaan 100%. Nilai melebihi satu bersamaan peratus melebihi 100%.',
'[one full grid = 100%] + [one quarter grid = 25%]\n                 1.25 = 125%',
['1.35 = 1 + 0.35. These parts are 100% and 35%, giving 135%.',
'225% = 225/100 = 2.25. Two full grids and a quarter-grid show why the result exceeds 2.'],
'Pairs match 1.2, 1.5 and 2.05 with 120%, 150% and 205%. Sketch whole grids plus the extra part. Explain why 205% is not 20.5.',
[('Write 50% as a decimal.','0.5.'),('What percentage is one whole?','100%.')],
[('Convert 1.6 to a percentage.','160%.'),('Convert 2.75 to a percentage.','275%.'),('Convert 180% to a decimal.','1.8.'),('Convert 312.5% to a decimal.','3.125.')],
[('Convert 1.08 to a percentage and describe a grid model.','108%; one whole grid plus 8 squares of another.'),('Convert 250% to a decimal and explain why it exceeds 1.','2.5; it represents two and a half wholes.')],
[('Convert 1.45 to a percentage.','145%.'),('Convert 325% to a decimal.','3.25.')],
'If 100% is treated as a maximum, place two full grids side by side. Extension: place 99%, 100% and 101% on a decimal number line.')

add('2.3.2','Add and subtract percentages','Fraction addition; meaning of a common whole.','Hundred grids; percentage strips.',
'Add or subtract percentage values as numbers carrying the percent symbol. In a story, check that percentages refer to the same base before combining them.',
'Tambah atau tolak nilai peratus. Dalam situasi harian, pastikan asas perbandingan adalah sama.',
'125% + 37 1/2% = 100% + 25% + 37 1/2% = 162 1/2%',
['125% + 37 1/2%: add 125 + 37 + 1/2 = 162 1/2; keep %. A result above 100% is allowed.',
'150% − 62 1/2%: subtract 62 first to get 88%, then another 1/2% to get 87 1/2%. Check 87 1/2 + 62 1/2 = 150.'],
'Pairs combine strips of 75% and 50% of the same reference bar, then remove 25%. Record 75% + 50% = 125% and 125% − 25% = 100%. Discuss why equal-looking percentages of different totals cannot simply describe one combined quantity.',
[('Calculate 35 + 45.','80.'),('Calculate 3 1/2 + 2 1/2.','6.')],
[('60% + 55% = ?','115%.'),('200% − 85% = ?','115%.'),('75 1/2% + 24 1/2% = ?','100%.'),('130% − 12 1/2% = ?','117 1/2%.')],
[('112 1/2% + 37 1/2% = ?','150%.'),('175% − 62 1/2% = ? Show a check.','112 1/2%; adding 62 1/2% returns 175%.')],
[('80% + 65% = ?','145%.'),('160% − 27 1/2% = ?','132 1/2%.')],
'If mixed fractions are weak, use 0.5 as a bridge then return to half-percent notation. Extension: write two different percentage sums equal to 150%.')

add('2.3.3','Find percentage quantities and reverse percentages','Decimal multiplication/division; percent conversions.','Double number lines; hundred grids.',
'Percentage amount = percentage ÷ 100 × base. To find what percent one quantity is of another, divide part by base then multiply by 100. To recover a base, divide the amount by the percentage multiplier.',
'Kenal pasti kuantiti asas. Nilai peratus boleh melebihi kuantiti asas apabila peratus melebihi 100%.',
'Base:     0 -------- 2.4 L -------- 3.0 L\nPercent:  0 -------- 100% --------- 125%',
['125% of 2.4 L = 1.25 × 2.4 = 3.0 L. Alternatively 100% is 2.4 L and 25% is 0.6 L; add them.',
'3.6 kg is what percent of 2.4 kg? 3.6 ÷ 2.4 × 100% = 150%. Conversely, if 3.6 kg is 150% of a base, the base is 3.6 ÷ 1.5 = 2.4 kg.',
'12 1/2% of 1.6 L = 0.125 × 1.6 = 0.2 L. A half-percent is not half of the whole.'],
'Groups build a double number line for a base of 4.8 kg: mark 50%=2.4 kg, 100%=4.8 kg and 150%=7.2 kg. Swap an amount card and ask for its percentage.',
[('Write 25% as a decimal.','0.25.'),('Calculate 2.4 ÷ 2.','1.2.')],
[('150% of 1.2 L = ?','1.8 L.'),('62 1/2% of 2.4 kg = ?','1.5 kg.'),('2.7 is what percent of 1.8?','150%.'),('3.0 L is 125% of a base volume. Find the base.','2.4 L.')],
[('Find 112 1/2% of 4.8 m.','5.4 m.'),('4.5 kg is what percent of 3.6 kg?','125%.')],
[('Find 175% of 2.4 L.','4.2 L.'),('2.8 kg is 140% of a base mass. Find the base.','2 kg.')],
'If the base is wrong, label “100%” before any operation. If reversing is difficult, use the double line. Extension: compare 150% of 2.4 with 120% of 3.0 and explain equality.')

add('2.4.1','Mixed operations with fractions and decimals','Basic fraction and decimal operations; equivalent forms.','Operation-tree cards; fraction strips.',
'Use brackets first; otherwise multiplication/division before addition/subtraction. Each task here uses two different operation types once each.',
'Selesaikan tanda kurung dahulu. Tanpa tanda kurung, darab atau bahagi didahulukan daripada tambah atau tolak.',
'2 + 0.5 × 3 = 2 + 1.5 = 3.5\n(2 + 0.5) × 3 = 2.5 × 3 = 7.5',
['1/2 + 3/4 ÷ 3: divide first, giving 3/4 × 1/3 = 1/4. Then 1/2 + 1/4 = 3/4.',
'(1.2 + 0.8) ÷ 0.5: the bracket is 2.0, then 2 ÷ 0.5 = 4. Do not divide 0.8 alone.'],
'Pairs arrange cards to show 3 − 1/2 × 4 and (3 − 1/2) × 4. Compute 1 and 10, then explain the first operation in each. Use strips to check half of four.',
[('Calculate 1/2 + 1/4.','3/4.'),('Calculate 0.6 ÷ 0.2.','3.')],
[('4 + 0.5 × 6 = ?','7.'),('(4 + 0.5) × 6 = ?','27.'),('2 − 3/4 ÷ 3 = ?','1 3/4.'),('(1/2 + 1/4) ÷ 3 = ?','1/4.')],
[('Calculate 1.5 + 0.6 ÷ 0.3; mark the first operation.','3.5; divide 0.6 by 0.3 first.'),('Calculate (2 − 1/2) × 4 and explain.','6; bracket gives 1 1/2, then multiply by 4.')],
[('5 − 0.4 × 3 = ?','3.8.'),('(3/4 + 1/4) ÷ 2 = ?','1/2.')],
'If students always work left to right, highlight the priority operation and draw a two-step tree. Extension: insert brackets into a two-operation sentence to change its answer.')

add('2.5.1','Solve fraction, decimal and percentage problems','Fraction division; decimals; percentage of a quantity.','Context cards; fraction strips; bar model.',
'Choose a representation from the story: equal-sized groups, equal shares or a percentage of a known base. Keep units attached.',
'Lukis model yang sesuai. Tentukan sama ada soalan melibatkan kumpulan, perkongsian atau peratus daripada kuantiti asas.',
'3 L juice -> use 25% = 0.75 L -> 2.25 L left\n2.25 L ÷ 0.25 L per cup = 9 cups',
['A jug holds 3 L. After 25% is used, fill 0.25 L cups. Used = 0.25 × 3 = 0.75 L; remaining = 2.25 L; 2.25 ÷ 0.25 = 9 full cups.',
'A 1 1/2 m ribbon is cut into 1/4 m pieces. 3/2 ÷ 1/4 = 6 pieces. Check 6 × 1/4 m = 1 1/2 m.'],
'Pairs solve: a 2.4 kg mixture contains 50% flour; divide the flour into 0.3 kg bags. Draw the percentage bar then groups: 1.2 kg flour, 4 bags. A partner checks units and story meaning.',
[('Find 50% of 1.6.','0.8.'),('Calculate 1 ÷ 1/4.','4.')],
[('Share 2.4 L equally into 0.6 L bottles. How many?','4 bottles.'),('Find 150% of a 1.2 kg recipe quantity.','1.8 kg.'),('Cut 2 1/2 m into 1/2 m pieces. How many?','5 pieces.'),('A 4 kg bag has 25% used. How much remains?','3 kg.')],
[('A 2 L drink has 25% served. Put the rest in 0.3 L cups. How many full cups?','5 cups: (2 − 0.5) ÷ 0.3.'),('Three students share 1 1/2 m of ribbon equally. Each length?','1/2 m.')],
[('A 3.2 kg recipe is enlarged to 125%. Find the new mass.','4 kg.'),('Cut 1 3/4 m into 1/4 m pieces.','7 pieces.')],
'If the whole/base is unclear, underline it and draw a complete bar. If answers lack units, ask what is being counted. Extension: solve the juice example by finding the unused percentage first.')

add('3.1.1','Recognise financial terms','Money notation; buying, selling and saving.','Fictional shop cards; mock bill, invoice, receipt and voucher; glossary below.',
'Cost price is the seller’s buying cost; selling price is what the customer pays. Profit is selling above cost; loss is selling below cost. Discount reduces the stated price; rebate returns or offsets an amount under stated terms. A voucher gives a stated entitlement. A bill requests payment; an invoice lists a charge for goods/services; a receipt acknowledges payment. Assets are things owned with value; liabilities are amounts owed. Interest is a charge/return calculated under stated terms; a dividend is a distribution to eligible holders; service tax is a tax on specified services. Examples here are fictional, not current tax or financial advice.',
'Bezakan harga kos dengan harga jual. Bil atau invois meminta bayaran; resit menunjukkan bayaran telah diterima.',
'Buy stock -> cost price -> sell -> selling price\nInvoice/bill -> payment -> receipt\nOwned with value: asset | Owed: liability',
['A shop buys a bag for RM30 and sells it for RM40. RM30 is cost price, RM40 selling price, and the RM10 difference is profit. A receipt records the customer’s payment.',
'A bicycle owned by a family is an asset. An unpaid loan is a liability. A shop voucher may reduce a purchase price only if its terms allow; it is not automatically cash.'],
'Create 16 glossary cards from the explanation and match each to a fictional example. Students sort documents into request-for-payment, proof-of-payment and conditional entitlement. Accept overlap between bill and invoice when explained.',
[('What does RM mean?','Malaysian ringgit.'),('Does owing RM20 mean you own RM20?','No; it is an amount to repay.')],
[('Name the document acknowledging a completed payment.','Receipt.'),('A shop sells below its buying cost: profit or loss?','Loss.'),('What is a reduction from a listed price called?','Discount.'),('Explain the difference between a rebate and a dividend.','Rebate returns/offsets money under stated terms; dividend is a distribution to eligible holders.')],
[('Explain cost price, selling price, asset and liability using examples.','Buying cost; customer price; owned item with value; amount owed. Accept suitable examples.'),('Distinguish interest from service tax.','Interest is a charge/return under financial terms; service tax is tax on specified services, not the lender’s interest.')],
[('Distinguish an invoice from a receipt.','Invoice requests/lists payment due; receipt acknowledges payment received.'),('Explain a voucher and give one condition it might have.','Stated entitlement, e.g. RM10 off with minimum spend RM50.')],
'If vocabulary overloads students, group into prices/results, documents, ownership/debt and returns/charges. Extension: annotate a mock transaction using all relevant terms; no personal family-finance disclosure.')

add('3.1.2','Calculate money amounts','Percentages; decimal money arithmetic.','Fictional price cards; calculation table; calculator for checking.',
'Profit = selling price − cost; loss = cost − selling price. Discount or simple one-period interest/dividend = stated rate × stated base. State the order of deductions and charges. All rates below are invented classroom assumptions, not current Malaysian rates or product offers.',
'Nyatakan asas pengiraan dan urutan potongan. Kadar dalam latihan ini ialah andaian pembelajaran sahaja.',
'List RM200 -> 10% discount RM20 -> RM180 -> RM5 rebate -> RM175',
['Cost RM80, selling RM100: profit = 100 − 80 = RM20. If instead sold for RM70, loss = 80 − 70 = RM10. Reverse: selling RM100 and profit RM20 means cost RM80.',
'Hypothetical service bill: base RM100; classroom tax assumption 5% on that full base gives RM5, so total RM105. Separately, RM200 at 3% simple interest for one year earns RM6; RM500 at a stated 4% one-period dividend gives RM20. These are separate calculations, not guaranteed returns.'],
'Pairs follow the RM200 price chain in the visual, then invent a selling price for an item costing RM120 and explain profit/loss. Compare taking RM5 off before versus after the 10% discount; the terms determine the correct route.',
[('Find 10% of RM80.','RM8.'),('RM50 − RM37 = ?','RM13.')],
[('Cost RM45, sale RM60: profit?','RM15.'),('Sale RM70 with loss RM10: cost?','RM80.'),('RM150 with 20% discount then RM5 rebate: final price?','RM115.'),('Calculate one-year simple interest on RM400 at the fictional rate 2.5%.','RM10.')],
[('A fictional dividend is 3% of RM800. Find it; then find sale price for cost RM50 plus profit RM12.','RM24 dividend; RM62 selling price.'),('A fictional service price is RM240; apply 10% discount, then a stated 5% classroom tax on the discounted price. Total?','RM226.80: 240 − 24 = 216; 5% × 216 = 10.80.')],
[('Cost RM90, profit RM18: selling price?','RM108.'),('RM300 less 15% discount and then RM10 rebate: final price?','RM245.')],
'If students use the wrong base, write rate × base before substituting numbers. If profit/loss signs confuse, compare sale and cost on a bar. Extension: reverse a known selling price and profit to find cost.')

add('3.2.1','Recognise insurance and takaful','Risk as a possible unwanted event; asset vocabulary.','Fictional cover cards with covered/excluded events; no real sales materials.',
'Insurance and takaful are arrangements providing specified protection under contract terms. A premium or contribution does not mean every loss is covered. Takaful uses a mutual-assistance framework; exact rights and benefits depend on the contract. This is an introductory classroom model, not product advice.',
'Insurans dan takaful menyediakan perlindungan mengikut syarat. Bukan semua kejadian dilindungi.',
'Possible risk -> stated protection terms -> covered event? -> request assessed\nNot: payment made -> every loss automatically paid',
['Fictional Card A is labelled insurance: premium RM20 per month; specified accidental damage only. A theft claim cannot be assumed covered because theft is not listed. Read the terms instead of relying on the payment amount.',
'Fictional Card B is labelled takaful: participants contribute to an arrangement for specified protection. “Mutual assistance” helps explain its purpose, but the exact benefit still depends on its stated terms.'],
'Pairs read Card A and Card B from the examples. Highlight the protection label, payment wording and covered event. Add a card labelled ordinary savings and explain why saving alone is not an insurance/takaful contract.',
[('What is an asset?','Something owned with value.'),('Can an unwanted event happen even if we are careful?','Yes; care reduces some risks but does not remove all uncertainty.')],
[('What is the payment commonly called in the insurance example?','Premium.'),('What is the payment called in the takaful example?','Contribution.'),('Does buying cover remove every risk?','No.'),('Is an ordinary savings account automatically insurance?','No; it is not by itself a protection contract.')],
[('Describe one shared purpose of insurance and takaful.','Specified financial protection when covered events occur, subject to terms.'),('A card covers accidental damage but does not mention theft. Can you promise theft payment? Why?','No; coverage must be checked in the terms.')],
[('Name the two protection arrangements studied.','Insurance and takaful.'),('Why should a person read exclusions?','They identify events or conditions not covered.')],
'If students equate protection with guaranteed payment, colour-code “covered”, “excluded” and “unknown—check”. Extension: explain why comparison requires terms, not just payment size.')

add('3.2.2','Explain the purpose of protection','Introductory insurance/takaful concepts.','Fictional risk scenarios; two-column consequence chart.',
'Protection can help manage the financial effect of a covered loss. It does not prevent the event itself or replace sensible precautions. Benefits depend on limits, exclusions and the agreement.',
'Perlindungan membantu mengurus kesan kewangan, bukan menjamin kejadian buruk tidak berlaku.',
'Unwanted event -> possible cost\nPrecautions reduce risk | Protection may help with covered cost',
['A fictional family’s asset suffers covered damage costing RM800. Their stated agreement pays RM600 in this example. The remaining RM200 still needs funding. Protection reduced the cost impact but did not prevent damage.',
'A bicycle is locked but could still be damaged. A lock is a precaution; a suitable protection arrangement may address specified financial loss. These serve different purposes.'],
'Groups receive “damaged asset”, “medical expense” and “lost item” scenario cards. For each, identify possible cost, one precaution and one question about cover. Do not ask students to disclose their families’ arrangements.',
[('What is a covered event?','An event included under the agreement’s terms.'),('Does protection stop every accident?','No.')],
[('Give one purpose of insurance/takaful.','To help with specified financial consequences of covered events.'),('Why are precautions still important?','They can reduce the chance/severity of harm.'),('What should be checked before assuming an item is covered?','Covered events, exclusions, limits and relevant terms.'),('If a fictional loss is RM500 and an agreed payment RM350, what remains?','RM150.')],
[('Explain one benefit and one limitation of protection.','Benefit: help with covered cost. Limitation: not all losses are covered; terms/limits apply.'),('A student says “We have cover, so we need not be careful.” Respond.','Incorrect: protection does not prevent injury/damage; precautions remain necessary.')],
[('Give an example of a financial consequence of damage.','For example repair or replacement cost.'),('Fictional cost RM900, agreed payment RM700: remaining cost and what it shows?','RM200; protection may not pay the whole cost.')],
'If students only say “it is important”, ask “important because it helps with which cost?” Extension: distinguish reducing the risk from managing the financial consequence.')

add('3.3.1','Solve financial-management problems','Money vocabulary; percentages; budget arithmetic.','Fictional budget, invoice and receipt cards.',
'List money available, necessary costs and conditions. Calculate the final amount, compare with the budget and justify a decision. Fictional rates and protection payments are classroom assumptions only.',
'Semak bajet, syarat baucer dan jumlah akhir sebelum membuat keputusan.',
'Budget RM300\n[discounted item RM216][delivery RM12][remaining RM72]',
['An item lists RM240 with 10% off and RM12 delivery. Discount = RM24; payable = 240 − 24 + 12 = RM228. From RM300, RM72 remains. Keep the receipt; confirm the invoice includes delivery.',
'A fictional club earns RM500 and owes RM180 for supplies. After paying the liability, RM320 remains. Setting aside RM80 leaves RM240 for other spending. Money owed cannot be treated as free spending money.'],
'Pairs compare Offer A: RM100 less 20%, no delivery; Offer B: RM90 less a RM15 voucher, plus RM8 delivery. Totals RM80 and RM83. Explain why the larger advertised reduction alone is insufficient.',
[('Find 20% of RM50.','RM10.'),('What does a receipt show?','Payment received.')],
[('Budget RM200, item RM150 and delivery RM15. Balance?','RM35.'),('RM120 item with RM20 voucher valid at RM100 minimum spend. Payable?','RM100.'),('Cost RM60 and selling RM75. Profit?','RM15.'),('A fictional one-year simple interest payment is 2% on RM500. Amount?','RM10.')],
[('Budget RM250: item RM200 less 15%, then RM10 delivery. Payable and balance?','RM180 payable; RM70 balance.'),('A fictional repair costs RM600; confirmed protection payment is RM400. Can savings RM150 cover the rest? Explain.','No; remaining RM200 exceeds savings by RM50.')],
[('Item RM180 less 10%, then RM8 delivery. Payable?','RM170.'),('RM400 income, RM125 owed, then RM75 saved. Available for other spending?','RM200.')],
'If terms are missed, circle eligibility, order and exclusions before calculating. Extension: write a fair comparison including full costs rather than slogans.')

add('4.1.1','Understand time zones','Read 24-hour clocks; hours in a day.','Fictional city offset cards; clock faces.',
'At the same instant, different zones can show different local times. This pack supplies fixed UTC offsets for fictional cities; it makes no claim about current real-city daylight-saving rules.',
'Pada saat yang sama, waktu tempatan boleh berbeza. Gunakan ofset yang diberikan dalam soalan.',
'Same instant: UTC 06:00 -> City A UTC+8: 14:00\n                       -> City B UTC+9: 15:00',
['At UTC 06:00, City A at UTC+8 shows 06:00 + 8 h = 14:00. This is the same instant, not eight hours of travel.',
'At the same instant City B at UTC+9 shows 15:00. Its clock is one hour ahead of City A, because 9 − 8 = 1. A country can have more than one time zone; do not assume one country equals one clock.'],
'Give each group a UTC+6, UTC+8 or UTC+10 card. Set the reference clock to UTC 04:00; groups display 10:00, 12:00 and 14:00. Line up the cards by offset and discuss simultaneous time.',
[('Write 3 pm in 24-hour time.','15:00.'),('How many hours are in one day?','24.')],
[('What does UTC+7 indicate in this activity?','Seven hours ahead of UTC.'),('At UTC 05:00, what is the time at UTC+8?','13:00.'),('Which is ahead: UTC+5 or UTC+9?','UTC+9.'),('Must all places in a large country share a time zone?','No.')],
[('At UTC 08:00, give the times at UTC+6 and UTC+8.','14:00 and 16:00.'),('Explain how two clocks can show different times at the same instant.','Their locations use different local time-zone offsets.')],
[('At UTC 03:00, what does UTC+9 show?','12:00.'),('Are UTC+7 and UTC+7 locations in different offset zones?','No; their supplied UTC offsets match.')],
'If offsets are confused with travel time, display clocks simultaneously. Extension: explain how a zone can already show the next date.')

add('4.1.2','Find differences between time zones','UTC offset meaning; time addition/subtraction.','Offset table; number-line strips.',
'Subtract the supplied UTC offsets to find the clock difference. A larger offset is ahead. Then add or subtract the difference, checking the date.',
'Cari beza ofset. Tentukan bandar yang mendahului dan semak perubahan tarikh.',
'City A UTC+8 ---- 2 hours ahead of ---- City B UTC+6\nA 16:00 <----------------------------> B 14:00',
['A is UTC+8, B is UTC+6. Difference = 8 − 6 = 2 h; A is ahead. When A is 16:00, B is 14:00.',
'C is UTC+9 and D is UTC+5. C is 4 h ahead. When D is 22:30 Monday, C is 02:30 Tuesday: 1 h 30 min to midnight plus 2 h 30 min after it.'],
'Pairs use fixed fictional offsets +4, +7 and +10. Choose two cards, find the difference, and convert a supplied local clock reading. Partner checks by converting back.',
[('How long from 23:00 to midnight?','1 hour.'),('Which is ahead: UTC+8 or UTC+6?','UTC+8.')],
[('Difference between UTC+8 and UTC+3?','5 hours; UTC+8 is ahead.'),('A UTC+9 is 15:20. B UTC+7 time?','13:20, same date.'),('B UTC+4 is 20:00. C UTC+8 time?','00:00 next date.'),('A UTC+6 is 01:15 Tuesday. D UTC+3 time?','22:15 Monday.')],
[('X UTC+10 and Y UTC+7: find the difference and Y time when X is 18:40.','3 hours; Y is 15:40.'),('M UTC+5 is 23:30 Friday. N UTC+8 time/date?','02:30 Saturday.')],
[('Difference between UTC+9 and UTC+2?','7 hours.'),('P UTC+8 is 02:00 Sunday. Q UTC+6 time/date?','00:00 Sunday.')],
'If students reverse direction, place offsets on a line before converting clocks. If midnight is missed, split the jump there. Extension: include supplied negative offsets, only after secure positive-offset work.')

add('4.2.1','Solve time-zone travel and meeting problems','Time-zone differences; elapsed time.','Fictional itinerary; dual timelines.',
'For travel, either add elapsed time then convert zone, or convert departure to the destination zone then add duration. Keep dates visible. Use only supplied offsets.',
'Tempoh perjalanan berbeza daripada beza zon masa. Catat tarikh pada garis masa.',
'Depart A 20:00 Mon -- 6 h --> 02:00 Tue in A zone\nDestination B is 2 h ahead -> arrive 04:00 Tue in B',
['A UTC+6 departure is 20:00 Monday; B UTC+8 flight duration 6 h. Add duration to get 02:00 Tuesday in A’s zone; add the 2 h zone difference: 04:00 Tuesday at B.',
'Meeting at X UTC+9 is 10:30 Wednesday. Y UTC+7 is 2 h behind, so its local start is 08:30 Wednesday. A 45-minute meeting ends at 09:15 in Y.'],
'Pairs draw two timelines for a trip from UTC+8 at 09:00 to UTC+5 lasting 4 h. Show arrival 10:00 destination time using both methods. Discuss why the displayed clock difference is not the flight duration.',
[('Add 2 h 30 min to 10:15.','12:45.'),('Difference between UTC+8 and UTC+5?','3 hours.')],
[('UTC+7 departure 12:00, destination UTC+9, duration 3 h. Arrival?','17:00 same day.'),('UTC+8 meeting 16:00; participant UTC+6 time?','14:00.'),('UTC+5 departure 23:00 Monday; destination UTC+8; duration 2 h. Arrival?','04:00 Tuesday.'),('A UTC+9 meeting starts 11:00; B UTC+7 starts when and ends after 30 min?','09:00 start; 09:30 end.')],
[('Leave UTC+8 at 21:30 Friday; fly 5 h to UTC+6. Local arrival?','00:30 Saturday.'),('Meeting UTC+6 at 14:20 for 50 min. Give start/end at UTC+9.','17:20–18:10 same day.')],
[('Leave UTC+7 at 18:00; fly 4 h to UTC+9. Arrival?','00:00 next day.'),('A UTC+8 call is 09:15; UTC+5 local time?','06:15 same day.')],
'If elapsed time is added twice, label each arrow “travel duration” or “zone conversion”. Extension: solve backwards from arrival to departure.')

add('5.1.1','Relate length, mass and liquid volume','Metric conversions; multiplication/division.','String; ruler; labelled pretend liquid containers; relationship cards.',
'Different measures cannot be converted directly without a relationship. Use the supplied rate: equal lengths of uniform material have proportionate mass; a stated model can connect length and liquid volume or mass and liquid volume. Do not assume every liquid has water’s mass.',
'Panjang, jisim dan isi padu cecair memerlukan maklumat perkaitan. Jangan tukar meter terus kepada kilogram tanpa maklumat.',
'Uniform wire: 1 m -> 0.2 kg; 3 m -> 0.6 kg\nStated trough model: 1 m filled length -> 2 L\nStated liquid batch: 1 L -> 0.8 kg',
['Uniform wire has mass 0.2 kg per metre. For 3.5 m: 3.5 × 0.2 = 0.7 kg = 700 g. For 1.2 kg of that wire: 1.2 ÷ 0.2 = 6 m.',
'A uniform trough at a fixed depth holds 2 L per metre of filled length. 1.5 m holds 3 L. In a separate fictional liquid batch, each litre has mass 0.8 kg, so 3 L has mass 2.4 kg. The two supplied relationships, not a universal conversion, justify these steps.'],
'Groups make tables for each of the three relationships in the visual at 1, 2 and 4 units. Explain which given rate is needed for each answer. Use labelled containers rather than unsafe lifting or liquids.',
[('Convert 0.5 kg to grams.','500 g.'),('Convert 1.5 L to millilitres.','1 500 mL.')],
[('Uniform rope: 0.3 kg/m. Mass of 4 m?','1.2 kg.'),('Uniform trough at fixed depth: 1.5 L/m. Volume for 2 m?','3 L.'),('Given liquid: 0.9 kg/L. Mass of 2 L?','1.8 kg.'),('Wire: 0.25 kg/m. Length with mass 1.5 kg?','6 m.')],
[('Trough holds 2.5 L/m at fixed depth. Find volume for 1.2 m.','3 L.'),('Rope 0.4 kg/m: mass of 2.5 m? Separately liquid 0.8 kg/L: volume with mass 2 kg?','1 kg rope; 2.5 L liquid.')],
[('Uniform cable is 0.15 kg/m. Find mass of 6 m.','0.9 kg.'),('Trough holds 4 L/m at fixed depth. Length for 10 L? A liquid of 0.7 kg/L has what mass for 10 L?','2.5 m; 7 kg.')],
'If unrelated units are directly converted, request the missing rate. If metric errors occur, convert within a measure before relating different measures. Extension: design a consistent two-step relationship story.')

add('6.1.1','Draw regular polygons and measure interior angles','Polygon sides; angle measurement.','Ruler; protractor; square/triangular grids; supplied regular-polygon visual; geometry software for 5- and 7-sided construction.',
'A regular polygon has equal sides and equal interior angles. Measure the angle inside the shape. A square grid alone does not make a drawn shape regular.',
'Poligon sekata mempunyai sisi sama panjang dan sudut pedalaman sama besar. Ukur sudut di bahagian dalam bentuk.',
'Sides:        3     4     5      6      7        8\nInterior:    60°   90°  108°   120°  about     135°\n                                   128.6°\nUse the supplied image models; this text is a reference, not a scale drawing.',
['Draw a square on a square grid with sides of 4 equal units. Measure an interior angle: place the protractor centre at a vertex, align its baseline with a side, and read the inside angle 90°. Check all sides and angles.',
'Use the regular-polygon tool to create a regular hexagon, or join six equidistant points around a circle. Measure an interior angle: approximately 120°. The outside turn of 60° is not the interior angle.'],
'Pairs draw a triangle on a triangular grid and a square on a square grid. Use a regular-polygon software tool or the supplied reference models to reproduce 5-, 6-, 7- and 8-sided shapes, then measure one interior angle each. Explain why hand-drawn equality is approximate. Formula memorisation is not required.',
[('How many sides has a hexagon?','6.'),('What size is a right angle?','90°.')],
[('Draw a regular triangle and measure an interior angle.','Equal sides and approximately 60°.'),('Draw a square and mark an interior angle.','Equal sides and approximately 90°.'),('Reproduce a regular pentagon using the model/tool; measure an interior angle.','Five equal sides; approximately 108°.'),('Reproduce a regular octagon; measure an interior angle.','Eight equal sides; approximately 135°.')],
[('Construct a regular hexagon using a suitable grid/tool and measure an interior angle.','Six equal sides and angles; approximately 120°.'),('Use the model/tool to draw a regular heptagon; explain how you checked regularity.','Seven equal sides and equal angles; interior angles approximately 128.6° (about 129° on a school protractor).')],
[('Draw a square in a different orientation; measure its interior angles.','All 90°; rotation does not change them.'),('Reproduce a regular octagon at a different size; measure an interior angle.','Approximately 135°; size does not change the angle.')],
'If students measure the outside, shade the interior first. If construction consumes the lesson, prioritise accurate triangle/square/hexagon work and schedule continuation for the remaining shapes; do not claim drawing coverage completed from viewing models. Extension: compare how angles change as side count rises.')

add('6.1.2','Construct angles up to 180 degrees','Angle types; ruler and protractor use.','Ruler; protractor; blank paper.',
'Draw a baseline ray. Put the protractor centre on the vertex and its zero on that ray. Read the scale starting at that zero, mark the required angle, then join the vertex to the mark.',
'Letakkan pusat protraktor pada bucu. Baca skala bermula daripada sifar pada garis asas.',
'Vertex O ---------> A : baseline OA\nFor 60°: mark 60 on the scale starting at OA; draw OB to the mark.\nThe text sketch is not for measurement; use ruler/protractor.',
['To construct 60°, draw OA, centre the protractor at O and align zero with OA. Mark 60°, draw ray OB and label angle AOB = 60°. It should be acute; 120° would show the wrong scale was used.',
'For 135°, repeat the same baseline procedure and mark 135° from the chosen zero. The result is obtuse, larger than a right angle but smaller than 180°. Re-measure to check.'],
'Partners construct 45° and 120°, hide their labels and exchange papers. Measure each other’s angles and explain any mismatch using vertex alignment or scale choice.',
[('Is 30° acute or obtuse?','Acute.'),('How many degrees is a straight angle?','180°.')],
[('Construct 30°.','30° acute angle.'),('Construct 90°.','90° right angle.'),('Construct 150°.','150° obtuse angle.'),('Construct 180°.','Two opposite rays forming a straight angle.')],
[('Construct and label 75°; explain the scale used.','75° from the baseline zero; centre correctly placed.'),('Construct and label 125°; check whether its size is reasonable.','125°, obtuse, between 90° and 180°.')],
[('Construct 50°.','50° acute angle.'),('Construct 140°.','140° obtuse angle.')],
'If the wrong scale is used, identify acute/obtuse before drawing and circle the correct zero. Extension: construct two adjacent angles whose total is 180°. For hand work use a teacher-set tolerance such as ±2°, not a claim of official grading.')

add('6.2.1','Identify centre, radius and diameter','Line segments; measuring length.','Supplied circle visual; circular paper; ruler.',
'The centre is equally distant from the circumference. A radius joins the centre to the circumference. A diameter joins two circumference points through the centre; its length is twice the radius.',
'Jejari menghubungkan pusat dengan lilitan. Diameter melalui pusat dan panjangnya dua kali jejari.',
'A -------- O -------- B\nO is the centre; A and B are on the circle.\nOA = OB = radius; AB = diameter.\nUse the circle image; the text line alone is not a circle.',
['If OA is 3 cm and A–O–B is a straight line, OB is also 3 cm. Thus AB = 3 + 3 = 6 cm. OA is a radius and AB a diameter.',
'A segment joining two boundary points but missing the centre is not a diameter. Its endpoints alone are insufficient; it must pass through O.'],
'Fold a circular paper in half twice; intersecting folds locate its centre. Mark one radius and one diameter in different colours. Compare measured lengths and explain why a non-central chord is not a diameter.',
[('What is a line segment?','A straight part of a line with two endpoints.'),('What is double 4 cm?','8 cm.')],
[('Name the point O at the middle of the supplied circle.','Centre.'),('Name a segment from O to the circumference.','Radius.'),('Radius 4 cm: diameter?','8 cm.'),('Diameter 10 cm: radius?','5 cm.')],
[('On a circle mark centre C, radius CP and diameter PQ through C.','C at centre; P,Q on circumference; P,C,Q collinear.'),('Explain why a segment missing the centre cannot be the diameter.','A diameter must pass through the centre.')],
[('Radius 2.5 cm: diameter?','5 cm.'),('Diameter 14 cm: radius?','7 cm.')],
'If radius and diameter are confused, colour one half versus the full centre-crossing segment. Extension: show several radii and explain why they are equal.')

add('6.2.2','Draw and label circles','Centre/radius/diameter; ruler measurement.','Compass; ruler; blank paper; pencil.',
'Set the compass opening to the radius, not the diameter. Keep the point at the centre while turning once. Label the centre, a radius and a diameter.',
'Bukaan jangka lukis ialah jejari, bukan diameter. Kekalkan pusat semasa melukis bulatan.',
'Compass opening r = 3 cm -> circle diameter d = 6 cm\nCentre O; OA = 3 cm; A–O–B straight -> AB = 6 cm',
['Draw radius 3 cm: measure the compass opening as 3 cm, place the point at O and turn fully without changing the opening. Mark A on the circle, then extend AO through O to B; label OA = 3 cm, AB = 6 cm.',
'Given diameter 5 cm, first find radius 5 ÷ 2 = 2.5 cm. Set the compass to 2.5 cm. An opening of 5 cm would produce the wrong 10 cm diameter.'],
'Partners draw circles of radius 2 cm and 4 cm, label the three features and exchange for measurement. Check equal radii in two directions; discuss how compass slipping distorts the circle. Handle compass points safely.',
[('Diameter is twice radius. Find diameter for radius 2 cm.','4 cm.'),('Where must a diameter pass?','Through the centre.')],
[('Draw radius 2 cm; label centre, radius and diameter.','Radius 2 cm; diameter 4 cm; correct labels.'),('Draw radius 3.5 cm and label diameter.','Diameter 7 cm.'),('Draw diameter 6 cm. State compass opening.','3 cm.'),('Draw diameter 8 cm. State compass opening.','4 cm.')],
[('Construct a circle of radius 2.5 cm and label O, OA and diameter AB.','OA 2.5 cm; AB 5 cm; A,O,B collinear.'),('Explain and correct a circle drawn with opening 6 cm when diameter 6 cm was requested.','Opening should be 3 cm; redraw. Original diameter was 12 cm.')],
[('Draw a circle of radius 1.5 cm with labels.','Diameter 3 cm.'),('Draw a circle of diameter 7 cm.','Compass opening 3.5 cm; correct centre/radius/diameter labels.')],
'If the compass slips, practise a smaller circle with light pressure. If radius/diameter is confused, draw the centre-crossing line first. Extension: draw concentric circles and compare their radii. Judge physical work using a stated teacher tolerance, e.g. ±1 mm.')

add('6.3.1','Solve space and shape problems','Angle construction; regular polygons; circles.','Ruler; compass; protractor; design cards.',
'Identify the geometric feature before calculating or drawing. Distinguish radius from diameter and an interior angle from a turn.',
'Kenal pasti ukuran yang diberi. Bezakan jejari dengan diameter dan sudut pedalaman dengan sudut pusingan.',
'Round badge: diameter 8 cm -> radius 4 cm\nCorner design: square interior angle = 90°',
['A round badge must fit exactly across an 8 cm-wide square backing, touching opposite sides. Its diameter is 8 cm, so set the compass to 4 cm. A compass setting of 8 cm would make a badge twice as wide.',
'A square-tile design has a 90° corner split into 35° and an unknown angle. Unknown = 90 − 35 = 55°. Check 35 + 55 = 90. Draw the full right angle before splitting it.'],
'Pairs design a circular label of diameter 6 cm with a centre ray and another ray making 120°. They must specify the 3 cm compass opening and measure the angle, then exchange for checking.',
[('Radius 5 cm: diameter?','10 cm.'),('Size of a square’s interior angle?','90°.')],
[('A circular plate has diameter 12 cm. Radius?','6 cm.'),('A straight angle is split into 65° and an unknown angle. Unknown?','115°.'),('A regular hexagonal badge has what interior angle?','120°.'),('A circle of radius 4 cm needs a square backing just fitting its diameter. Minimum square side?','8 cm.')],
[('Design a circle of diameter 7 cm and label its radius.','Radius 3.5 cm; correct construction.'),('A 135° corner is split into 45° and an unknown angle. Find and check it.','90°; 45 + 90 = 135.')],
[('Circular sticker diameter 9 cm: compass opening?','4.5 cm.'),('Straight angle split into 110° and another part: find the other part.','70°.')],
'If an unrelated perimeter/area formula is used, label what the question actually asks. Extension: justify a design using two different geometry facts. Sketches in text are not measurement diagrams.')

add('7.1.1','Find horizontal and vertical distances','Coordinate order (x,y); subtraction; scale.','Square grid; ruler; supplied coordinate visual.',
'Read x first and y second. Horizontal separation uses x-coordinates; vertical separation uses y-coordinates. Multiply the number of grid intervals by the scale. Neither separation alone is a diagonal distance.',
'Koordinat x dahulu, kemudian y. Jarak mengufuk menggunakan beza x; jarak mencancang menggunakan beza y.',
'A(1,2) -> C(5,2): 4 horizontal intervals\nC(5,2) -> B(5,5): 3 vertical intervals\nScale: each interval represents 2 km',
['A(1,2), B(5,5), 2 km per interval: horizontal separation = (5 − 1) × 2 = 8 km; vertical separation = (5 − 2) × 2 = 6 km. An L-shaped route through C has length 14 km, not the straight-line distance.',
'Map scale 1:100 000 means 1 cm represents 100 000 cm = 1 km. A horizontal map distance of 3 cm therefore represents 3 km.'],
'Plot P(2,1), Q(6,4), then draw horizontal and vertical projections. With 0.5 km per interval, find 2 km horizontally and 1.5 km vertically. Change the scale to 1 km and explain what changes.',
[('In (3,5), which coordinate is horizontal?','3.'),('How many intervals from 2 to 6?','4.')],
[('A(1,1), B(4,1), 2 km/interval: horizontal distance?','6 km.'),('C(3,2), D(3,7), 1 km/interval: vertical distance?','5 km.'),('P(2,3), Q(6,5), 3 km/interval: horizontal and vertical separation?','12 km and 6 km.'),('Scale 1:100 000; 4 cm horizontal map distance represents what?','4 km.')],
[('A(1,2), B(5,6), scale 0.5 km/interval: both separations?','2 km horizontally; 2 km vertically.'),('Explain why adding horizontal and vertical separation does not generally give direct diagonal distance.','It measures an L-shaped route, not the straight line joining the points.')],
[('P(2,1), Q(7,4), 2 km/interval: horizontal and vertical separation?','10 km; 6 km.'),('Scale 1:100 000: 2.5 cm represents what?','2.5 km.')],
'If points rather than intervals are counted, trace jumps between grid lines. If x/y is reversed, use “along, then up”. Extension: find two pairs of points with the same horizontal separation.')

add('7.2.1','Simplify ratios of two quantities','Factors; whole-number division; matching units.','Two-colour counters; ratio bars.',
'A ratio compares quantities in a stated order. Divide both terms by the same common factor; keep simplifying until no common factor above 1 remains.',
'Susunan kuantiti penting. Bahagi kedua-dua sebutan nisbah dengan faktor sepunya yang sama.',
'Red  [RR][RR][RR] = 6\nBlue [BB][BB]     = 4\nRed:blue = 6:4 = 3:2',
['12 red and 18 blue counters: red:blue = 12:18. Divide both by 6 to obtain 2:3. Blue:red would be 3:2.',
'Compare 1 m ribbon to 50 cm ribbon: use common units, 100:50 = 2:1. Writing 1:50 mixes units and gives the wrong comparison.'],
'Groups build 8 red and 12 blue counters, bundle into groups of 4, and describe 2 red bundles to 3 blue bundles. Double the counters and show the simplest ratio is unchanged.',
[('What is a common factor of 8 and 12 greater than 1?','2 or 4.'),('How many centimetres in 1 m?','100 cm.')],
[('Simplify 10:15.','2:3.'),('Simplify 18:12.','3:2.'),('Five boys and ten girls: boys:girls?','1:2.'),('Compare 2 m to 50 cm in simplest form.','4:1.')],
[('Simplify 24:36 and explain your division.','2:3; divide both by 12.'),('A box has 9 red and 6 blue counters. Give blue:red and red:total.','2:3 and 3:5.')],
[('Simplify 14:21.','2:3.'),('Compare 150 cm to 1 m.','3:2.')],
'If only one term is changed, bundle both colours using the same bundle size. If order is reversed, label each term before using numbers. Extension: explain why 2:3 and 4:6 are equivalent but 2:3 and 3:2 are not.')

add('7.3.1','Find quantities from a ratio','Equivalent ratios; sharing equally.','Equal-unit bars; counters.',
'A ratio gives relative parts, not always the actual counts. Find the value of one part from a known quantity or the total, then scale each part.',
'Cari nilai satu bahagian dahulu. Jika jumlah diberi, jumlahkan bahagian nisbah sebelum membahagi.',
'Red:blue = 2:3\nRed  [unit][unit]\nBlue [unit][unit][unit]\nTotal 5 units',
['Red:blue = 2:3 and red = 8. Two units represent 8, so one unit is 4. Blue is 3 × 4 = 12.',
'Red:blue = 2:3 and total = 25. Total parts = 5; one part = 25 ÷ 5 = 5. Red = 10 and blue = 15. Check both the total and the ratio.'],
'Pairs share 24 counters in ratio 1:3. Build four equal parts of six, allocate 6 and 18, and verify. Give another pair only the first amount and ask them to reconstruct the second.',
[('Simplify 6:9.','2:3.'),('Calculate 24 ÷ 4.','6.')],
[('A:B = 3:2, A = 12. Find B.','8.'),('A:B = 1:4, total 30. Find both.','A=6, B=24.'),('A:B = 2:5, B = 20. Find A.','8.'),('A:B = 3:4, total 42. Find both.','A=18, B=24.')],
[('Share 40 stickers in ratio 3:5. Show the unit value and both shares.','One unit=5; shares 15 and 25.'),('Red:blue = 4:3 and blue = 18. Find red and total.','Red=24; total=42.')],
[('A:B = 2:3, total 35. Find both.','14 and 21.'),('A:B = 5:2, A=30. Find B.','12.')],
'If total is divided by only one ratio term, draw all parts before calculating. If students add instead of scale, check that the final ratio simplifies correctly. Extension: invent a valid total for ratio 4:5 and justify divisibility by 9.')

add('7.4.1','Solve coordinate, ratio and proportion problems','Coordinates, scale and ratio-unit method.','Grid map; ratio bars; scenario cards.',
'Keep the route calculation and allocation calculation separate. Read the scale, calculate distances, then use ratios for the quantities being shared.',
'Gunakan skala untuk jarak dan bahagian nisbah untuk agihan. Semak unit bagi setiap jawapan.',
'Map A(1,1) -> C(4,1) -> B(4,3), scale 2 km/interval\nRoute: 6 km + 4 km = 10 km\nShare 30 water bottles in ratio 2:3 -> 12 and 18',
['For the shown L-shaped route, horizontal travel is (4−1)×2 = 6 km and vertical is (3−1)×2 = 4 km; total 10 km. This is not a claim about a direct diagonal route.',
'Two teams share 30 water bottles in ratio 2:3. Five parts represent 30, so each part is 6. Team A gets 12 and Team B 18; total and ratio both check.'],
'Pairs design an L-shaped route P(2,1) to Q(5,5), using 1 km/interval. Mark the turning point and total 7 km. Share 28 supplies in ratio 3:4: 12 and 16. Explain why the supply ratio need not equal the distance ratio.',
[('Find 3+4 equal ratio parts.','7 parts.'),('Four intervals at 2 km each represent what?','8 km.')],
[('Move from (1,2) to (5,2), scale 1 km/interval. Distance?','4 km.'),('Share 24 bottles in ratio 1:2.','8 and 16.'),('A:B=3:2, A receives 15 items. B receives?','10.'),('L-route (2,1) to (6,4), 2 km/interval. Length?','14 km: 8+6.')],
[('L-route A(1,1) to B(4,5), 0.5 km/interval: horizontal, vertical and total?','1.5 km; 2 km; 3.5 km.'),('Share 35 packs in ratio 2:5. Show a check.','10 and 25; total35 and ratio2:5.')],
[('L-route (1,2) to (3,5), 3 km/interval. Total?','15 km.'),('A:B=4:3; total49. Find both.','28 and 21.')],
'If too many facts overwhelm, underline only the facts needed for the current sub-question. Extension: find a different L-route with the same total and explain.')

add('8.1.1','Complete and interpret pie charts','Fractions of a whole; 360° full turn.','Supplied pie-chart image; blank circle; protractor; coloured pencils.',
'The full circle represents the total. A 180° sector is half, 90° is a quarter and 45° is an eighth. Use the same total for every sector.',
'Satu bulatan penuh mewakili jumlah. Sudut 180°, 90° dan 45° masing-masing mewakili separuh, suku dan satu perlapan.',
'Total 40 students: A20 ->180°; B10 ->90°; C5 ->45°; D5 ->45°\nCheck: 20+10+5+5=40; 180+90+45+45=360°\nUse the supplied pie-chart image for the visual sectors.',
['With 40 votes, 20 votes are half the total. Sector angle = 1/2 × 360° = 180°. Ten votes are one quarter: 90°.',
'Each group of 5 out of 40 is 1/8, so each angle is 45°. Complete the remaining two sectors; the four angles sum to 360°. A 180° sector is twice a 90° sector, not equal just because both are one slice.'],
'Groups complete a blank circle for 24 choices: A12, B6, C3, D3. Calculate 180°,90°,45°,45°, draw with a protractor, colour and label categories plus quantities. Ask two comparison questions about the finished chart.',
[('What is one quarter of 40?','10.'),('How many degrees in a full turn?','360°.')],
[('Total32: quantity for 180°?','16.'),('Total32: quantity for 90°?','8.'),('Total32: quantity for 45°?','4.'),('For counts16,8,4,4 out of32, give sector angles and largest category.','180°,90°,45°,45°; first category.')],
[('Complete a pie chart for 48 votes:24,12,6,6. Label quantities and angles.','180°,90°,45°,45° respectively; all labels and total48 correct.'),('How many more votes has the largest category than either smallest one?','18 votes:24−6.')],
[('Complete sectors for 56 choices:28,14,7,7.','180°,90°,45°,45°.'),('In that chart, how many choices do the 90° and one 45° sector represent together?','21 choices.')],
'If angle and quantity are mixed, make two labelled columns. If sectors do not total a full turn, sum before drawing. Extension: explain why charts with different totals cannot be compared by sector count alone.')

add('8.2.1','Decide whether events can occur','Describe objects and possible outcomes.','Opaque bag; 3 red and 1 blue identical counters; no green counters.',
'Use the stated situation to decide whether an event can occur and explain why. “Possible” does not mean certain. This lesson follows the BM can/cannot-occur reading; the English source uses likely/unlikely wording. The teacher should reconcile this wording before adopting an English assessment; the next pack covers likelihood categories explicitly.',
'Nyatakan sama ada peristiwa boleh berlaku berdasarkan keadaan yang diberi. Mungkin berlaku tidak bermaksud pasti berlaku.',
'Bag contents: R R R B\nDraw red -> can occur\nDraw green -> cannot occur (no green counters)',
['One counter is drawn from the shown bag. Red can occur because three red counters are present. It is not certain because blue is also present.',
'Green cannot occur because the bag contains no green counter and nothing is added before the draw. The explanation depends on the stated contents, not what happened on one trial.'],
'Students list every colour that could be drawn. Draw once, replace, and repeat five times. Compare observed outcomes with the possible list: a colour not observed may still be possible. Then add green and explain how the possible set changes.',
[('Name the colours in R R B.','Red and blue.'),('If you did not draw blue once, does that remove blue from the bag?','No, especially when the counter is replaced.')],
[('Bag R R B: can red occur? Why?','Yes; red is present.'),('Same bag: can yellow occur?','No; none is present.'),('Cards numbered1–4: can a 3 be drawn?','Yes; card3 is present.'),('Same cards: can a 7 be drawn without adding cards?','No; no7 card.')],
[('Bag B B G: can green occur? Is it certain? Explain.','Possible, not certain; green and blue are both present.'),('Same bag: can red occur? Explain from contents.','No; there are no red counters.')],
[('Cards2,4,6,8: can an even number occur?','Yes; every card is even.'),('Same cards: can 5 occur?','No;5 is absent.')],
'If “not seen” is confused with impossible, keep the complete contents visible beside the trial tally. Extension: alter the contents to turn an impossible event into a possible but uncertain event.')

add('8.2.2','Describe five likelihood categories','Possible outcomes; compare counts.','Identical counters; opaque bags; likelihood line.',
'For a well-mixed draw of equally selectable counters: none matching means impossible; fewer matching than not matching means less likely; equal counts means equally likely; more matching means more likely; all matching means certain. A short run need not match the expected balance.',
'Gunakan mustahil, kecil kemungkinan, sama kemungkinan, besar kemungkinan dan pasti. Beri sebab berdasarkan kandungan beg.',
'Impossible --- Less likely --- Equally likely --- More likely --- Certain\nRed counts out of4: 0             1                  2              3         4',
['Bag R R R B: red is more likely than not red because3 counters are red and1 is not. Blue is less likely. Neither outcome is guaranteed.',
'Bag R R B B: red and not red have equal counts, so they are equally likely. Drawing blue three times does not change the next draw if each counter is replaced and mixed.'],
'Groups build five bags with 0,1,2,3,4 red counters out of4. Place each under the correct likelihood label. Test a selected bag ten times with replacement, and discuss why a small trial count is not proof of certainty.',
[('In R R B, how many are not red?','1.'),('Does “more likely” mean “certain”?','No.')],
[('Bag B B B B: likelihood of red?','Impossible.'),('Bag R B B B: likelihood of red?','Less likely.'),('Bag R R B B: likelihood of red?','Equally likely (red versus not red).'),('Bag R R R R: likelihood of red?','Certain.')],
[('Bag R R R B: classify red and justify.','More likely;3 red versus1 not red.'),('Bag R R B B: after a red draw is replaced, classify the next red draw.','Equally likely; contents remain2 red and2 blue.')],
[('Bag G G G Y: classify yellow with a reason.','Less likely;1 yellow versus3 not yellow.'),('Bag G G G G: classify green and red.','Green certain; red impossible.')],
'If everyday guesses dominate, return to a fully specified bag. If trials are seen as promises, distinguish expected tendency from guaranteed next result. Extension: build a different-sized bag with the same likelihood category.')

add('8.3.1','Solve data and likelihood problems','Pie-chart fractions; likelihood categories.','Pie-chart template; choice data cards; counters.',
'Check the data total and labels, interpret the chart, then use the actual selection rule to reason about chance. A chart of preferences alone does not guarantee what a randomly chosen person will prefer.',
'Semak jumlah data dan cara pemilihan. Kategori paling besar tidak bermaksud hasil itu pasti dipilih.',
'Class choices (32): A16 | B8 | C4 | D4\nPie angles:          180° |90°|45°|45°\nRandom student: A16 versus not-A16 -> equally likely',
['From32 students,16 choose A. A’s sector is180°. If each student is equally likely to be chosen, A and not-A are equally likely because16 versus16. The largest single category is not necessarily more likely than all other categories combined.',
'Category C has4 of32 choices. C is less likely than not-C (4 versus28). A category E with no students is impossible under this selection rule; future preferences could change, so specify that the present list is used.'],
'Groups complete a chart for40 choices: A20,B10,C5,D5. Represent the choices with labelled counters. Compare the likelihood of A, B, and either C or D when one counter is drawn fairly. Require data-based reasons.',
[('What angle represents half a circle?','180°.'),('Bag R R B B: red versus not-red?','Equally likely.')],
[('For total24 with counts12,6,3,3, give sector angles.','180°,90°,45°,45°.'),('How many more chose the first than the second category?','6.'),('Randomly choose one of these24: first category versus all others?','Equally likely;12 versus12.'),('Could a category with count0 be selected from this unchanged list?','No; impossible.')],
[('Complete a pie chart for48 choices:24,12,6,6. What is the difference between largest and smallest?','Angles180°,90°,45°,45°; difference18.'),('Select one of those48 people fairly. Classify the chance of the second category and explain.','Less likely;12 in it and36 outside it.')],
[('For56 choices28,14,7,7, give the first two angles and count difference.','180°,90°; difference14.'),('From that list, classify first-category versus not-first and last-category versus not-last.','First equally likely (28:28); last less likely (7:49).')],
'If “largest” is treated as certain, compare the category against all remaining data. If chart fractions are weak, make a bar before the circle. Extension: identify which claims would change if selection were not equally likely.')

# Independent numerical checks for the authored examples and answer keys.
# Exact fractions/decimals avoid floating-point agreement masking a wrong key.
CHECKS=[]
def check(label, actual, expected):
    assert actual == expected, (label, actual, expected)
    CHECKS.append(dict(check=label,result='pass',value=str(actual)))

for text, expected in [
('3/4 / (1/8)','6'),('3/2 / (3/4)','2'),('3/4 / 2','3/8'),
('1/2 / (1/4)','2'),('2 / (2/5)','5'),('3/4 / 3','1/4'),
('5/4 / (1/2)','5/2'),('9/4 / (3/4)','3'),('2/3 / 4','1/6'),
('3/2 / (1/4)','6'),('4/5 / 2','2/5'),('1/2 / (3/4)','2/3'),('3/4 / (3/2)','1/2'),('3/2 / (5/4)','6/5')]:
    # Parse only this fixed authored expression list with Fraction operands.
    import re
    expr=re.sub(r'\d+/\d+',lambda m: 'F("'+m[0]+'")',text)
    check('fraction '+text,eval(expr,{'F':F,'__builtins__':{}}),F(expected))

numeric=[
('(2.5+.75)*2','6.5'),('2.4/4','.6'),('2+.5*3','3.5'),('(2+.5)*3','7.5'),
('3.5-1.25','2.25'),('(1.2+.3)/3','.5'),('1.7+.8','2.5'),('4-.5*3','2.5'),('.3*5-.25','1.25'),
('(2-.5)*2','3'),('.7*3','2.1'),('(2.5-.75)/5','.35'),('1.2/3','.4'),('3/6','.5'),('2.8-.6','2.2'),('(4-1)/6','.5'),('3.6/4','.9'),
('.4*.3','.12'),('1.25*.6','.75'),('.2*.5','.1'),('.6*.5','.3'),('.7*.2','.14'),('1.2*.4','.48'),('2.5*1.2','3'),('.15*.3','.045'),('1.5*.8','1.2'),('.25*.6','.15'),('.9*.4','.36'),('1.25*.4','.5'),
('2.4/.6','4'),('.375/.5','.75'),('1/.2','5'),('.9/.3','3'),('1.8/.3','6'),('3.6/1.2','3'),('.48/.6','.8'),('.125/.5','.25'),('2.25/1.5','1.5'),('.084/.4','.21'),('4.2/.7','6'),('.675/.9','.75'),
('1.35*100','135'),('225/100','2.25'),('1.6*100','160'),('2.75*100','275'),('180/100','1.8'),('312.5/100','3.125'),('1.08*100','108'),('250/100','2.5'),('1.45*100','145'),('325/100','3.25'),
('125+37.5','162.5'),('150-62.5','87.5'),('60+55','115'),('200-85','115'),('75.5+24.5','100'),('130-12.5','117.5'),('112.5+37.5','150'),('175-62.5','112.5'),('80+65','145'),('160-27.5','132.5'),
('1.25*2.4','3'),('3.6/2.4*100','150'),('3.6/1.5','2.4'),('.125*1.6','.2'),('1.5*1.2','1.8'),('.625*2.4','1.5'),('2.7/1.8*100','150'),('3/1.25','2.4'),('1.125*4.8','5.4'),('4.5/3.6*100','125'),('1.75*2.4','4.2'),('2.8/1.4','2'),
('.5+.75/3','.75'),('(1.2+.8)/.5','4'),('3-.5*4','1'),('(3-.5)*4','10'),('4+.5*6','7'),('(4+.5)*6','27'),('2-.75/3','1.75'),('(.5+.25)/3','.25'),('1.5+.6/.3','3.5'),('(2-.5)*4','6'),('5-.4*3','3.8'),('(.75+.25)/2','.5'),
('(3-3*.25)/.25','9'),('1.5/.25','6'),('2.4*.5/.3','4'),('2.4/.6','4'),('2.5/.5','5'),('4*(1-.25)','3'),('(2-2*.25)/.3','5'),('1.5/3','.5'),('3.2*1.25','4'),('1.75/.25','7'),
('200*.9-5','175'),('100-80','20'),('80-70','10'),('100*1.05','105'),('200*.03','6'),('500*.04','20'),('60-45','15'),('70+10','80'),('150*.8-5','115'),('400*.025','10'),('800*.03','24'),('50+12','62'),('240*.9*1.05','226.8'),('90+18','108'),('300*.85-10','245'),
('800-600','200'),('500-350','150'),('900-700','200'),('240*.9+12','228'),('300-228','72'),('500-180-80','240'),('100*.8','80'),('90-15+8','83'),('200-150-15','35'),('120-20','100'),('75-60','15'),('500*.02','10'),('200*.85+10','180'),('250-180','70'),('600-400-150','50'),('180*.9+8','170'),('400-125-75','200'),
('3.5*.2','.7'),('1.2/.2','6'),('1.5*2','3'),('3*.8','2.4'),('4*.3','1.2'),('2*1.5','3'),('2*.9','1.8'),('1.5/.25','6'),('1.2*2.5','3'),('2.5*.4','1'),('2/.8','2.5'),('6*.15','.9'),('10/4','2.5'),('10*.7','7'),
('90-35','55'),('180-65','115'),('135-45','90'),('180-110','70'),
('(5-1)*2','8'),('(5-2)*2','6'),('(6-2)*.5','2'),('(4-1)*.5','1.5'),('(4-1)*2','6'),('(7-2)*1','5'),('(6-2)*3','12'),('(5-3)*3','6'),('(5-1)*.5','2'),('(6-2)*.5','2'),('(7-2)*2','10'),('(4-1)*2','6'),
('8/2*3','12'),('25/5*2','10'),('25/5*3','15'),('24/4*3','18'),('12/3*2','8'),('30/5*4','24'),('20/5*2','8'),('42/7*3','18'),('42/7*4','24'),('40/8*3','15'),('40/8*5','25'),('18/3*4','24'),('35/5*2','14'),('35/5*3','21'),('30/5*2','12'),
('((4-1)+(3-1))*2','10'),('28/7*3','12'),('28/7*4','16'),('24/3','8'),('24/3*2','16'),('15/3*2','10'),('((6-2)+(4-1))*2','14'),('((4-1)+(5-1))*.5','3.5'),('35/7*2','10'),('35/7*5','25'),('((3-1)+(5-2))*3','15'),('49/7*4','28'),('49/7*3','21')]
import re
for expression, expected in numeric:
    converted=re.sub(r'(?<![\w])(?:\d+(?:\.\d*)?|\.\d+)',lambda m:'D("'+m[0]+'")',expression)
    check(expression,eval(converted,{'D':D,'__builtins__':{}}),D(expected))

for a,b,expected in [(10,15,(2,3)),(18,12,(3,2)),(24,36,(2,3)),(14,21,(2,3)),(150,100,(3,2)),(200,50,(4,1)),(9,15,(3,5))]:
    g=math.gcd(a,b); check(f'ratio {a}:{b}',(a//g,b//g),expected)
for n,expected in [(2,True),(11,True),(13,True),(17,True),(19,True),(23,True),(29,True),(31,True),(9,False),(15,False),(21,False),(27,False),(35,False),(49,False)]:
    check(f'prime {n}',n>1 and all(n%i for i in range(2,math.isqrt(n)+1)),expected)
for n,angle in [(3,60),(4,90),(5,108),(6,120),(8,135)]:
    check(f'regular polygon {n}',F((n-2)*180,n),F(angle))
check('heptagon rounded to 0.1 degree',round((7-2)*180/7,1),128.6)
for total in [24,32,40,48,56]:
    counts=[total//2,total//4,total//8,total//8]
    check(f'pie angles total{total}',[F(c,total)*360 for c in counts],[F(180),F(90),F(45),F(45)])
    check(f'pie counts total{total}',sum(counts),total)
check('48 largest-smallest',24-6,18)
check('56 90 and45 quantities',14+7,21)

# Time cases checked as signed minutes so date rollover is explicit.
time_cases=[('D22:30 +4h',22*60+30,4*60,1590),('B20:00 +4h',20*60,240,1440),
('A01:15 -3h',75,-180,-105),('M23:30 +3h',1410,180,1590),('P02:00 -2h',120,-120,0),
('20:00 +6h flight +2h zone',1200,480,1680),('09:00 +4h flight -3h zone',540,60,600),
('23:00 +2h flight +3h zone',1380,300,1680),('21:30 +5h flight -2h zone',1290,180,1470),
('18:00 +4h flight +2h zone',1080,360,1440),('14:20 +3h zone +50min',860,230,1090)]
for label,start,delta,expected in time_cases: check(label,start+delta,expected)

flat={p['standard_pembelajaran']:(t,s,p) for t in MAP['topics'] for s in t['subtopics'] for p in s['skills']}
check('38 unique packs',len({p['code'] for p in PACKS}),38)
check('all mapped standards covered',set(p['code'] for p in PACKS),set(flat))
check('lesson minutes',sum([5,10,10,12,13,7,3]),60)
from pypdf import PdfReader
bm_pdf=ROOT/'A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BM_2021.pdf'
en_pdf=ROOT/'A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BI_2022.pdf'
reader=PdfReader(str(bm_pdf))
for pack in PACKS:
    t,s,sp=flat[pack['code']]
    text=reader.pages[sp['source_pages']['bm']['pdf_1_based']-1].extract_text()
    check('source code '+pack['code'],pack['code'] in text,True)
    for section,count in [('diagnostic',2),('practice',4),('assessment',2),('reassessment',2)]:
        check(pack['code']+' '+section+' item count',len(pack[section]),count)
    assert len(pack['examples'])>=2
    # New follow-up prompts, not a copy of the assessment/worksheet.
    old={q for sec in ['practice','assessment'] for q,a in pack[sec]}
    check(pack['code']+' fresh reassessment prompts',all(q not in old for q,a in pack['reassessment']),True)

def save(path,text):
    path.parent.mkdir(parents=True,exist_ok=True)
    if path.exists() and path.read_text(encoding='utf-8') != text and '--refresh' not in sys.argv:
        raise RuntimeError('Will not overwrite changed file: '+str(path))
    path.write_text(text,encoding='utf-8')

# Precisely constructed mathematical illustrations, not generative images.
from PIL import Image, ImageDraw, ImageFont
ASSETS=OUT/'assets'; ASSETS.mkdir(parents=True,exist_ok=True)
FONT='C:/Windows/Fonts/arial.ttf'
def canvas(title,w=1200,h=760):
    im=Image.new('RGB',(w,h),'white'); draw=ImageDraw.Draw(im)
    draw.text((35,20),title,fill='#143b55',font=ImageFont.truetype(FONT,30))
    return im,draw
def label(draw,xy,text,size=23,fill='#18394c'):
    draw.text(xy,text,fill=fill,font=ImageFont.truetype(FONT,size))
im,dr=canvas('Divide fractions: keep the whole the same',1200,600)
for y,filled,caption in [(110,6,'3/4 = 6/8'),(230,1,'1/8 group'),(350,3,'3/8 share')]:
    label(dr,(40,y+15),caption)
    for i in range(8):dr.rectangle((270+i*100,y,370+i*100,y+65),fill=('#36a6b4' if i<filled else '#f0f4f7'),outline='#18394c',width=2)
label(dr,(40,460),'Six 1/8 groups fit in 3/4:  3/4 ÷ 1/8 = 6',27)
label(dr,(40,510),'Share 3/4 equally between two:  3/4 ÷ 2 = 3/8',27)
im.save(ASSETS/'fraction-bars.png')
im,dr=canvas('Regular polygons: equal sides and equal interior angles',1200,850)
for k,n in enumerate(range(3,9)):
    cx=210+(k%3)*390;cy=235+(k//3)*355;r=110
    points=[(cx+r*math.cos(-math.pi/2+2*math.pi*j/n),cy+r*math.sin(-math.pi/2+2*math.pi*j/n)) for j in range(n)]
    dr.polygon(points,fill='#e0f4f4',outline='#17485b',width=4)
    angle=(n-2)*180/n
    label(dr,(cx-145,cy+125),f'{n} sides; interior {angle:.1f}°',23)
label(dr,(35,785),'Reference models only. Construct and measure your own shapes.',23)
im.save(ASSETS/'regular-polygons.png')
im,dr=canvas('Circle: centre, radius and diameter',1100,650)
cx,cy,r=550,330,210
dr.ellipse((cx-r,cy-r,cx+r,cy+r),outline='#17485b',width=4)
dr.line((cx-r,cy,cx+r,cy),fill='#b55b2b',width=5)
dr.line((cx,cy,cx,cy-r),fill='#158d99',width=5)
dr.ellipse((cx-5,cy-5,cx+5,cy+5),fill='#17485b')
for xy,t in [((cx-r-28,cy-10),'A'),((cx+r+10,cy-10),'B'),((cx+10,cy+12),'O'),((cx-8,cy-r-35),'C')]:label(dr,xy,t)
label(dr,(45,555),'O = centre     OC = radius     AB = diameter (passes through O)',24)
label(dr,(45,595),'If radius is 3 cm, diameter is 6 cm. Diagram is not printed to scale.',22)
im.save(ASSETS/'circle-parts.png')
im,dr=canvas('Coordinate separations: 2 km per grid interval',1000,790)
ox,oy,step=140,660,85
for i in range(7):
    dr.line((ox+i*step,oy,ox+i*step,oy-6*step),fill='#bcd0d7',width=1)
    dr.line((ox,oy-i*step,ox+6*step,oy-i*step),fill='#bcd0d7',width=1)
    label(dr,(ox+i*step-8,oy+10),str(i),20)
    if i:label(dr,(ox-30,oy-i*step-10),str(i),20)
dr.line((ox,oy,ox+6*step+20,oy),fill='#18394c',width=3)
dr.line((ox,oy,ox,oy-6*step-20),fill='#18394c',width=3)
label(dr,(ox+6*step+30,oy-5),'x');label(dr,(ox-10,oy-6*step-55),'y')
pts={'A(1,2)':(1,2),'C(5,2)':(5,2),'B(5,5)':(5,5)}
dr.line((ox+step,oy-2*step,ox+5*step,oy-2*step,ox+5*step,oy-5*step),fill='#159b9b',width=5)
for name,(x,y) in pts.items():
    px,py=ox+x*step,oy-y*step;dr.ellipse((px-6,py-6,px+6,py+6),fill='#b55b2b');label(dr,(px+10,py-30),name,22)
label(dr,(35,735),'Horizontal: 8 km | Vertical: 6 km | L-route: 14 km (not diagonal)',23)
im.save(ASSETS/'coordinates.png')
im,dr=canvas('Pie chart: 40 students, four categories',1100,700)
bbox=(90,120,610,640);start=-90
cols=['#55aebb','#e4aa53','#8aa873','#bd91be']
for (name,count,angle),col in zip([('A',20,180),('B',10,90),('C',5,45),('D',5,45)],cols):
    dr.pieslice(bbox,start,start+angle,fill=col,outline='white',width=4);start+=angle
for i,(name,count,angle) in enumerate([('A',20,180),('B',10,90),('C',5,45),('D',5,45)]):
    y=180+i*90;dr.rectangle((670,y,705,y+35),fill=cols[i]);label(dr,(725,y),f'{name}: {count} students; {angle}°',24)
label(dr,(670,570),'Total: 40; full turn: 360°',23)
im.save(ASSETS/'pie-chart.png')

def prompts(items):
    return '\n\n'.join(f'{i}. {q}\n\n   Answer/work: ____________________________________' for i,(q,a) in enumerate(items,1))
def answers(items):
    return '\n'.join(f'{i}. {a}' for i,(q,a) in enumerate(items,1))
asset_map={'2.1.1':'fraction-bars.png','6.1.1':'regular-polygons.png','6.2.1':'circle-parts.png','6.2.2':'circle-parts.png','7.1.1':'coordinates.png','8.1.1':'pie-chart.png'}
index=[]
for pack in PACKS:
    code=pack['code']; t,s,sp=flat[code]; pages=sp['source_pages']; fname=f'SP-{code}.md'
    visual='```text\n'+pack['visual']+'\n```'
    if code in asset_map:visual+='\n\n![[D_Output/TeachVision_Year6_Teaching_Packs/assets/'+asset_map[code]+']]'
    worked='\n\n'.join(f'**Example {i}.** {e}' for i,e in enumerate(pack['examples'],1))
    text=f'''# SP {code} — {pack['title']}

**TeachVision original teaching draft · Year 6 · 60 minutes · 14 December 2026**

## Teacher preparation and alignment

- **Topic:** {t['labels']['bm']} / {t['labels']['en']}.
- **Standard Kandungan {s['standard_kandungan']}:** {s['labels']['bm']} / {s['labels']['en']}.
- **Standard Pembelajaran:** {code}. **Curriculum scope (paraphrased):** {sp['outcome_paraphrase_en']}
- **Learning target for this lesson:** Students explain the key idea below and solve/perform the two independent assessment tasks with a defensible method. Broad standards may require continuation; task completion is not proof of full-standard mastery.
- **Prior knowledge:** {pack['prior']}
- **Materials:** {pack['materials']}
- **Terminology/representations:** {s['instructional_design_representations_terms_units']}
- **Language:** English student tasks with a short BM explanation; not a complete BM translation. Use in a class only after the teacher checks language suitability. Chinese/Tamil versions are not supplied or validated.
- **Source:** KPM/BPK Year 6 KSSR (Semakan 2017), BM September 2021, printed p.{pages['bm']['printed']} (PDF p.{pages['bm']['pdf_1_based']}); English January 2022, printed p.{pages['en']['printed']} (PDF p.{pages['en']['pdf_1_based']}). See [[A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BM_2021.pdf]] and [[A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BI_2022.pdf]]. Curriculum source, not authorship of these questions. School-variant crosswalk and release limits: [[D_Output/TeachVision_Year6_Teaching_Packs/00-Start-here]].

---

## 1. Optional diagnostic or oral retrieval — 0–5 minutes

Use these two questions to choose support, not to assign TP. If skipping the written diagnostic, spend the same five minutes on oral retrieval with these prompts.

{prompts(pack['diagnostic'])}

## 2. Visual explanation — 5–15 minutes

{pack['explain']}

**BM:** {pack['bm']}

{visual}

Ask: “What does each part represent? How does the picture support your answer?” Text sketches are conceptual, not physical measurement templates.

## 3. Step-by-step worked examples — 15–25 minutes

{worked}

Teacher models the first example; students explain the next step in the other example(s). Require a reason or inverse check, not only the answer.

## 4. Partner/concrete activity — 25–37 minutes

{pack['activity']}

Observe the representation, method and explanation. Use the targeted support below during this block; do not add a separate untimed intervention.

## 5. Student practice worksheet — 37–50 minutes

**Instruction:** Work independently first, then compare methods. Show working and units where relevant. / **Arahan:** Tunjukkan langkah pengiraan dan unit yang sesuai.

{prompts(pack['practice'])}

## 6. Independent assessment — 50–57 minutes

No answer-key access. Use new working, not a copied example. Record any assistance.

{prompts(pack['assessment'])}

## 7. Feedback and exit explanation — 57–60 minutes

Ask the student to explain one method or correct one error. Record **secure on these tasks / developing / not yet evidenced**, with the actual work supporting the judgement. These are lesson notes, not official TP levels. Preserve any original assessment marks.

---

## Targeted support and extension

{pack['support']}

Use observed work to choose support; a low overall score alone does not identify the cause. If time is insufficient, record unfinished work and continue later rather than marking it completed.

## Fresh reassessment — next lesson or after targeted teaching

**Outside the initial 60 minutes.** Allow about five minutes, or longer for construction/reasoning tasks. Assess only students actually checked. Keep this evidence separate from the first assessment.

{prompts(pack['reassessment'])}

---

## Teacher answer key — keep separate from student handout

### Diagnostic
{answers(pack['diagnostic'])}

### Practice
{answers(pack['practice'])}

### Independent assessment
{answers(pack['assessment'])}

### Fresh reassessment
{answers(pack['reassessment'])}

**Suggested lesson scoring, not an official KPM scheme:** For each independent assessment item, record 1 point for the required correct answer/features (all requested parts for multi-part items), and 1 for valid working, construction process or explanation. Accept equivalent fractions and other mathematically valid methods. Total 4 points; note partial success descriptively rather than losing the detail. For conceptual items, accept accurate equivalent wording. For drawn work, inspect the physical construction and record the agreed tolerance. Do not turn this four-point result into TP automatically.

**Teacher review before use:** Check classroom language, resource availability and student prerequisites. The curriculum references were checked; this original pack has not been classroom-piloted or endorsed by KPM.
'''
    save(OUT/fname,text)
    index.append((code,pack['title'],pages['bm']['printed'],fname))

readme='''# TeachVision — Year 6 learning-standard teaching packs

**38 separate 60-minute packs · 8 topics · draft collection created 14 December 2026**

Start with [[D_Output/TeachVision_Year6_Teaching_Packs/SP-2.1.1|Dividing fractions — SP 2.1.1]].

## What is included

Every learning standard in the existing 38-SP crosswalk has its own lesson: optional diagnostic, short visual explanation, worked examples with reasoning, partner activity, four practice questions, two independent assessment questions, answers, targeted support and two fresh reassessment questions. There are 380 diagnostic/practice/assessment/reassessment prompts, plus worked examples and activity tasks.

**Coverage means one authored lesson per SP, not proof that one hour teaches every aspect of that SP to every student.** Broad standards such as 1.2.1, 1.4.1, 3.1.1–3.3.1, 5.1.1 and 6.1.1 need pacing decisions and potentially further sessions. Do not compress construction tasks or conceptual discussion just to finish a sheet.

### Each lesson totals exactly 60 minutes

| Block | Minutes |
|---|---:|
| Optional written diagnostic OR oral retrieval | 5 |
| Visual explanation | 10 |
| Worked examples | 10 |
| Partner/concrete activity | 12 |
| Practice worksheet | 13 |
| Independent assessment | 7 |
| Feedback | 3 |
| Total | 60 |

Targeted help is delivered during activity/practice. Fresh reassessment occurs **later**, not secretly added to the 60 minutes. Times are design estimates, not pilot observations.

## Sources, edition and applicability

The 38 codes and page locations were rechecked directly in the vault's KPM/BPK **DSKP Matematik Tahun 6**, September 2021, KSSR (Semakan 2017): [[A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BM_2021.pdf]]. English reference: [[A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BI_2022.pdf]], January 2022. Curriculum tables are BM printed pp.32–33,36–37,40,44,48,52,56,60. SP 2.1.1 covers division involving proper fractions, whole numbers and mixed numbers, with given fraction denominators up to 10 (BM p.36; English p.32). This is distinct from older pre-Semakan documents with different numbering.

Web recheck on 14 December 2026: the [labelled ASIE mirror of the BPK BM original](https://asiemodel.net/wp-content/uploads/2022/08/3.-DSKP-MATEMATIK-TAHUN-6_isbn.pdf) was indexed but direct web-tool retrieval failed; direct local PDF inspection therefore supplies the page evidence. ASIE is a host, not the curriculum publisher. [KPM's 11 February 2026 statement](https://www.moe.gov.my/storage/files/shares/Kenyataan%20Media/KM2026/KM%20KPM%20Berhubung%20Kurikulum%20Baharu%20Mata%20Pelajaran%20Sejarah%20Sekolah%20Rendah%20Hanya%20Ditawarkan%20Kepada%20Murid%20Tahun%205%20Dan%20Tahun%206.pdf) says the new curriculum starts in 2027 with Year 1 and Form 1; it is not a Year 6 mathematics replacement notice. The [KPM 2027 curriculum page](https://www.moe.gov.my/index.php/kurikulum-persekolahan-2027) was also checked. No replacement Year 6 DSKP was identified in this limited recheck; verify school/BPK updates before later-year deployment.

Detailed prior variant evidence: [[D_Output/TeachVision_Year6_Research_2026-10-21/04-Sources-coverage-and-validation]] and [[D_Output/TeachVision_Year6_Research_2026-10-21/01-Curriculum-map]]. This new collection does not redo every school-language policy audit.

| Setting/material | Status of this collection |
|---|---|
| Mathematical mapping to the local BM/English Year 6 DSKPs | 38 SP codes covered; local BM tables rechecked; source pages in each pack |
| English teaching tasks | Complete authored draft set; teacher/language/classroom review required |
| BM | Short explanations and common instructions supplied; **not a fully translated BM pack set** |
| SJK(C)/SJK(T) | Earlier crosswalk available; these new activities have not received variant-specific classroom review |
| Chinese/Tamil task versions | Not supplied; not validated; no automatic English/BM substitution |
| DLP/class language | Teacher must confirm applicable class arrangement; school type alone does not select language |

**8.2.1 wording caution:** BM describes whether an event may/cannot occur; the English edition says likely/unlikely. Pack 8.2.1 explicitly uses the BM possibility interpretation; 8.2.2 addresses graded likelihood. Obtain the subject teacher's interpretation before using the English 8.2.1 assessment.

## Use and safeguards

1. Choose by the actual learning need and appropriate class language, not only overall score band.
2. Read source scope and prerequisites. Keep the teacher answer-key section away from the student worksheet.
3. Print/draw required grids or use the supplied images. Images are explanatory and **not physical measurement templates**; use actual rulers, compasses and protractors for construction.
4. All mathematical questions/examples are original authored material; no textbook pages or commercial worksheets were copied. These are not official KPM teaching recommendations.
5. Money rates, service-tax percentages, protection benefits and city offsets are fictional stated assumptions. Do not present them as current Malaysian financial terms, current tax policy or actual city schedules. No financial-product advice is given.
6. Follow-up records and teacher TP judgements remain separate from original marks. A short worksheet does not automatically determine overall TP or establish a misconception.

## Quality checks and remaining review

The accompanying [[D_Output/TeachVision_Year6_Teaching_Packs/validation-results.json]] records the actual automated checks: complete SP coverage, source-code presence on cited BM PDF pages, item counts, fresh follow-up wording, timing, exact fraction/decimal arithmetic, ratios, primes, geometry and pie totals, and selected time/date rollover cases. Numerical checks target the authored calculations; they are not a psychometric validation. All conceptual answers and unit interpretations were also reviewed during drafting. No MCQs are used, so answer-option uniqueness is not applicable. Student-created diagrams must be checked by the teacher.

Before classroom release, a qualified teacher should check content accuracy and suitability, language and interpretation, realistic pacing (especially broad standards), accessibility, physical constructions and assessment rubrics. No teacher endorsement or pilot success is claimed for this pack set.

## Pack index

| SP | Pack | BM printed page |
|---|---|---:|
'''
for code,title,page,fname in index:
    readme+=f'| {code} | [[D_Output/TeachVision_Year6_Teaching_Packs/{fname}|{title}]] | {page} |\n'
save(OUT/'00-Start-here.md',readme)
manifest={'created':'2026-12-14','status':'original teaching drafts; not classroom validated','count':len(PACKS),'language':'English tasks with BM prompts; not full bilingual translation','packs':PACKS}
save(OUT/'pack-content.json',json.dumps(manifest,ensure_ascii=False,indent=2))
result={'status':'passed','check_count':len(CHECKS),'pack_count':len(PACKS),'source_sha256':{str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in [bm_pdf,en_pdf]},'checks':CHECKS,'limits':['Not teacher endorsement','No classroom piloting','Not every standard can be mastered in 60 minutes','BM/Chinese/Tamil complete translations not supplied','No official TP conversion']}
save(OUT/'validation-results.json',json.dumps(result,ensure_ascii=False,indent=2))
print(json.dumps({'output':str(OUT),'packs':len(PACKS),'checks_passed':len(CHECKS),'markdown_files':len(list(OUT.glob('*.md'))),'images':len(list(ASSETS.glob('*.png')))},indent=2))
