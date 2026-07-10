import 'package:flutter_test/flutter_test.dart';
import 'package:teachvision/models/diagnostic_record.dart';

void main() {
  test('DiagnosticRecord creates Firestore payload', () {
    const record = DiagnosticRecord(
      studentName: 'Aisyah',
      topic: 'Fractions - Addition',
      originalEquationLatex: r'\frac{1}{2} + \frac{1}{3}',
      isCorrect: false,
      cognitiveError: 'Student added denominators directly.',
      correctedEquationLatex: r'\frac{3}{6} + \frac{2}{6} = \frac{5}{6}',
    );

    final data = record.toFirestore();

    expect(data['studentName'], 'Aisyah');
    expect(data['topic'], 'Fractions - Addition');
    expect(data['isCorrect'], isFalse);
    expect(data['createdAt'], isNotNull);
  });
}
