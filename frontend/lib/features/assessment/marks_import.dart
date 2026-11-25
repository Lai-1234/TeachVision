import 'package:csv/csv.dart';
import 'assessment_models.dart';

class MarkImportRow {
  const MarkImportRow(
    this.line,
    this.pupilId,
    this.label,
    this.marks,
    this.status,
    this.error,
  );
  final int line;
  final String? pupilId, marks;
  final String label, error;
  final ResultStatus status;
  bool get valid => pupilId != null && error.isEmpty;
}

List<MarkImportRow> previewMarks(String text, ClassAssessment exam) {
  final normalized = text
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final lines = const CsvToListConverter(shouldParseNumbers: false, eol: '\n')
      .convert(
        normalized,
        fieldDelimiter: normalized.split('\n').first.contains('\t')
            ? '\t'
            : ',',
      );
  if (lines.isEmpty) return [];
  final headers = lines.first
      .map((c) => c.toString().trim().toLowerCase())
      .toList();
  int column(List<String> names) => headers.indexWhere(names.contains);
  final id = column([
        'id',
        'pupil id',
        'pupil_id',
        'student id',
        'student_id',
        'id murid',
      ]),
      name = column(['name', 'nama', 'pupil name', 'student name']),
      mark = column(['mark', 'marks', 'score', 'markah']),
      status = column(['status']);
  if ((id < 0 && name < 0) || mark < 0) {
    throw const FormatException(
      'Headers required: Pupil ID or Name, Mark, optional Status. / Tajuk: ID Murid atau Nama, Markah, Status.',
    );
  }
  final seen = <String>{};
  final output = <MarkImportRow>[];
  for (var i = 1; i < lines.length; i++) {
    final row = lines[i];
    if (row.every((v) => v.toString().trim().isEmpty)) continue;
    String cell(int index) =>
        index >= 0 && index < row.length ? row[index].toString().trim() : '';
    final identity = cell(id),
        pupilName = cell(name),
        raw = cell(mark),
        state = cell(status).toLowerCase();
    final candidates = exam.pupils
        .where(
          (p) => identity.isNotEmpty
              ? p.id == identity
              : p.name.toLowerCase() == pupilName.toLowerCase(),
        )
        .toList();
    String error = '';
    String? pupilId;
    if (candidates.length != 1) {
      error = candidates.isEmpty
          ? 'Unknown pupil / Murid tidak dijumpai'
          : 'Duplicate name: use Pupil ID / Nama sama: gunakan ID Murid';
    } else {
      pupilId = candidates.single.id;
      if (!seen.add(pupilId)) {
        error = 'Duplicate result row / Baris keputusan berulang';
      }
    }
    ResultStatus resultStatus;
    if (['absent', 'tidak hadir', 'th'].contains(state)) {
      resultStatus = ResultStatus.absent;
    } else if (['unmarked', 'belum ditanda', 'not assessed'].contains(state)) {
      resultStatus = ResultStatus.unmarked;
    } else if (state.isEmpty) {
      resultStatus = raw.isEmpty ? ResultStatus.unmarked : ResultStatus.marked;
    } else if (['marked', 'ditanda', 'present', 'hadir'].contains(state)) {
      resultStatus = raw.isEmpty ? ResultStatus.unmarked : ResultStatus.marked;
    } else {
      resultStatus = ResultStatus.unmarked;
      error = 'Unknown status / Status tidak dikenali';
    }
    try {
      scoreBand(raw.isEmpty ? null : raw, exam.maximum, resultStatus);
    } on FormatException catch (e) {
      error = e.message;
    }
    output.add(
      MarkImportRow(
        i + 1,
        pupilId,
        candidates.length == 1 ? candidates.single.name : pupilName,
        raw.isEmpty ? null : raw,
        resultStatus,
        error,
      ),
    );
  }
  return output;
}

PupilResult changedMark(
  PupilResult old,
  String? mark,
  ResultStatus status, {
  String origin = 'manual',
}) {
  if (old.marks == mark && old.status == status) return old;
  return PupilResult(
    pupilId: old.pupilId,
    marks: mark,
    status: status,
    origin: origin,
    needs: old.needs,
    files: old.files,
    findings: old.findings,
    stage: old.stage,
    reviewNote: old.reviewNote,
    reviewedAt: old.reviewedAt,
    error: old.error,
    history: [
      ...old.history,
      {
        'marks': old.marks,
        'status': old.status.name,
        'at': DateTime.now().toIso8601String(),
        'origin': old.origin,
      },
    ],
  );
}
