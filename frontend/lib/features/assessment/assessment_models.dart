import '../teaching/teaching_models.dart';

class SchoolSettings {
  const SchoolSettings({this.schoolType = 'SK', this.language = 'en'});
  final String schoolType, language;
  String text(String en, String ms) => language == 'ms' ? ms : en;
  Map<String, dynamic> toJson() => {
    'schoolType': schoolType,
    'language': language,
  };
  factory SchoolSettings.fromJson(Map<String, dynamic> j) => SchoolSettings(
    schoolType: ['SK', 'SJKC', 'SJKT'].contains(j['schoolType'])
        ? j['schoolType'] as String
        : 'SK',
    language: j['language'] == 'ms' ? 'ms' : 'en',
  );
}

enum ResultStatus { marked, absent, unmarked }

enum ScoreBand { priority, consolidation, extension, notAssessed }

enum ScanStage {
  needed,
  uploaded,
  analysing,
  failed,
  clearer,
  awaitingReview,
  reviewed,
}

/// Decimal input is kept as a rational number. Display rounding never changes a band.
class ExactMark {
  ExactMark._(this.numerator, this.denominator);
  final BigInt numerator, denominator;
  factory ExactMark.parse(String text) {
    final value = text.trim();
    if (!RegExp(r'^\d{1,6}(?:\.\d{1,6})?$').hasMatch(value)) {
      throw const FormatException(
        'Use a non-negative mark with up to six decimal places.',
      );
    }
    final parts = value.split('.');
    final scale = parts.length == 1 ? 0 : parts[1].length;
    return ExactMark._(BigInt.parse(parts.join()), BigInt.from(10).pow(scale));
  }
  bool get isZero => numerator == BigInt.zero;
  int compareTo(ExactMark other) =>
      (numerator * other.denominator).compareTo(other.numerator * denominator);
  double get value => numerator.toDouble() / denominator.toDouble();
}

ScoreBand scoreBand(String? marks, String maximum, ResultStatus status) {
  final max = ExactMark.parse(maximum);
  if (max.isZero) {
    throw const FormatException('Maximum mark must be greater than zero.');
  }
  if (status != ResultStatus.marked) {
    if (marks != null && marks.trim().isNotEmpty) {
      throw const FormatException('Absent/unmarked pupils cannot have a mark.');
    }
    return ScoreBand.notAssessed;
  }
  if (marks == null || marks.trim().isEmpty) return ScoreBand.notAssessed;
  final mark = ExactMark.parse(marks);
  if (mark.compareTo(max) > 0) {
    throw const FormatException('Mark exceeds the maximum.');
  }
  final left = BigInt.from(100) * mark.numerator * max.denominator;
  final right = max.numerator * mark.denominator;
  if (left < BigInt.from(40) * right) return ScoreBand.priority;
  if (left < BigInt.from(70) * right) return ScoreBand.consolidation;
  return ScoreBand.extension;
}

String bandLabel(ScoreBand band, SchoolSettings s) => switch (band) {
  ScoreBand.priority => s.text('Priority support', 'Sokongan keutamaan'),
  ScoreBand.consolidation => s.text('Consolidation', 'Pengukuhan'),
  ScoreBand.extension => s.text('Extension', 'Pengayaan'),
  ScoreBand.notAssessed => s.text('Not assessed', 'Belum ditaksir'),
};

String stageLabel(ScanStage stage, SchoolSettings s) => switch (stage) {
  ScanStage.needed => s.text('Scan required', 'Imbasan diperlukan'),
  ScanStage.uploaded => s.text('Ready to analyse', 'Sedia dianalisis'),
  ScanStage.analysing => s.text('Analysing', 'Sedang menganalisis'),
  ScanStage.failed => s.text('Analysis failed', 'Analisis gagal'),
  ScanStage.clearer => s.text(
    'Clearer scan needed',
    'Imbasan lebih jelas diperlukan',
  ),
  ScanStage.awaitingReview => s.text(
    'Teacher review needed',
    'Semakan guru diperlukan',
  ),
  ScanStage.reviewed => s.text('Reviewed', 'Telah disemak'),
};

class EvidenceFile {
  const EvidenceFile({
    required this.id,
    required this.name,
    required this.mime,
    required this.size,
  });
  final String id, name, mime;
  final int size;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'mime': mime,
    'size': size,
  };
  factory EvidenceFile.fromJson(Map<String, dynamic> j) => EvidenceFile(
    id: j['id'] as String,
    name: j['name'] as String,
    mime: j['mime'] as String,
    size: j['size'] as int,
  );
}

class LearningNeed {
  const LearningNeed({
    required this.skillId,
    required this.note,
    this.origin = 'teacher',
    this.evidence = '',
  });
  final String skillId, note, origin, evidence;
  Map<String, dynamic> toJson() => {
    'skillId': skillId,
    'note': note,
    'origin': origin,
    'evidence': evidence,
  };
  factory LearningNeed.fromJson(Map<String, dynamic> j) => LearningNeed(
    skillId: j['skillId'] as String,
    note: j['note'] as String,
    origin: j['origin'] as String? ?? 'teacher',
    evidence: j['evidence'] as String? ?? '',
  );
}

class ScanFinding {
  const ScanFinding({
    required this.question,
    required this.page,
    required this.observed,
    required this.interpretation,
    required this.alternative,
    required this.check,
    this.skillId = '',
    this.accepted = false,
  });
  final String question, observed, interpretation, alternative, check, skillId;
  final int page;
  final bool accepted;
  ScanFinding copyWith({bool? accepted, String? skillId}) => ScanFinding(
    question: question,
    page: page,
    observed: observed,
    interpretation: interpretation,
    alternative: alternative,
    check: check,
    skillId: skillId ?? this.skillId,
    accepted: accepted ?? this.accepted,
  );
  Map<String, dynamic> toJson() => {
    'question': question,
    'page': page,
    'observed': observed,
    'interpretation': interpretation,
    'alternative': alternative,
    'check': check,
    'skillId': skillId,
    'accepted': accepted,
  };
  factory ScanFinding.fromJson(Map<String, dynamic> j) => ScanFinding(
    question: j['question'] as String,
    page: j['page'] as int,
    observed: j['observed'] as String,
    interpretation: j['interpretation'] as String,
    alternative: j['alternative'] as String,
    check: j['check'] as String,
    skillId: j['skillId'] as String? ?? '',
    accepted: j['accepted'] == true,
  );
}

class PupilResult {
  const PupilResult({
    required this.pupilId,
    this.status = ResultStatus.unmarked,
    this.marks,
    this.origin = 'manual',
    this.needs = const [],
    this.files = const [],
    this.findings = const [],
    this.stage = ScanStage.needed,
    this.reviewNote = '',
    this.error = '',
    this.reviewedAt,
    this.history = const [],
    this.marking = const {},
  });
  final Map<String, dynamic> marking;
  final String pupilId, origin, reviewNote, error;
  final String? marks;
  final ResultStatus status;
  final List<LearningNeed> needs;
  final List<EvidenceFile> files;
  final List<ScanFinding> findings;
  final ScanStage stage;
  final DateTime? reviewedAt;
  final List<Map<String, dynamic>> history;
  PupilResult copyWith({
    String? marks,
    ResultStatus? status,
    String? origin,
    List<LearningNeed>? needs,
    List<EvidenceFile>? files,
    List<ScanFinding>? findings,
    ScanStage? stage,
    String? reviewNote,
    String? error,
    DateTime? reviewedAt,
    bool clearReview = false,
    List<Map<String, dynamic>>? history,
    Map<String, dynamic>? marking,
  }) => PupilResult(
    marking: marking ?? this.marking,
    pupilId: pupilId,
    marks: status != null && status != ResultStatus.marked
        ? null
        : marks ?? this.marks,
    status: status ?? this.status,
    origin: origin ?? this.origin,
    needs: needs ?? this.needs,
    files: files ?? this.files,
    findings: findings ?? this.findings,
    stage: stage ?? this.stage,
    reviewNote: reviewNote ?? this.reviewNote,
    error: error ?? this.error,
    reviewedAt: clearReview ? null : reviewedAt ?? this.reviewedAt,
    history: history ?? this.history,
  );
  Map<String, dynamic> toJson() => {
    'pupilId': pupilId,
    'marking': marking,
    'marks': marks,
    'status': status.name,
    'origin': origin,
    'needs': needs.map((n) => n.toJson()).toList(),
    'files': files.map((f) => f.toJson()).toList(),
    'findings': findings.map((f) => f.toJson()).toList(),
    'stage': stage.name,
    'reviewNote': reviewNote,
    'error': error,
    'reviewedAt': reviewedAt?.toIso8601String(),
    'history': history,
  };
  factory PupilResult.fromJson(Map<String, dynamic> j) => PupilResult(
    pupilId: j['pupilId'] as String,
    marking: Map<String, dynamic>.from(j['marking'] as Map? ?? {}),
    marks: j['marks'] as String?,
    status: ResultStatus.values.byName(j['status'] as String),
    origin: j['origin'] as String? ?? 'manual',
    needs: (j['needs'] as List? ?? [])
        .map((n) => LearningNeed.fromJson(Map<String, dynamic>.from(n as Map)))
        .toList(),
    files: (j['files'] as List? ?? [])
        .map((f) => EvidenceFile.fromJson(Map<String, dynamic>.from(f as Map)))
        .toList(),
    findings: (j['findings'] as List? ?? [])
        .map((f) => ScanFinding.fromJson(Map<String, dynamic>.from(f as Map)))
        .toList(),
    stage: ScanStage.values.byName(j['stage'] as String? ?? 'needed'),
    reviewNote: j['reviewNote'] as String? ?? '',
    error: j['error'] as String? ?? '',
    reviewedAt: DateTime.tryParse(j['reviewedAt'] as String? ?? ''),
    history: List<Map<String, dynamic>>.from(
      (j['history'] as List? ?? []).map(
        (h) => Map<String, dynamic>.from(h as Map),
      ),
    ),
  );
}

class ClassAssessment {
  const ClassAssessment({
    required this.id,
    required this.classId,
    required this.name,
    required this.maximum,
    required this.pupils,
    required this.settings,
    required this.createdAt,
    this.results = const {},
    this.paper,
    this.scheme,
    this.setupComplete = true,
    this.setupStep = 0,
    this.paperText = '',
    this.schemeText = '',
    this.dueAt,
    this.completedAt,
    this.skillIds = const [],
    this.studyGroupId,
    this.studyGroupName,
    this.setupFlowVersion = 1,
    this.questionDraft,
    this.guidance,
  });
  final Map<String, dynamic>? guidance;
  final String id, classId, name, maximum;
  final List<ClassPupil> pupils;
  final SchoolSettings settings;
  final DateTime createdAt;
  final DateTime? dueAt, completedAt;
  final Map<String, PupilResult> results;
  final EvidenceFile? paper, scheme;
  final bool setupComplete;
  final int setupStep;
  final String paperText, schemeText;
  final List<String> skillIds;
  final String? studyGroupId, studyGroupName;
  final int setupFlowVersion;
  final Map<String, dynamic>? questionDraft;
  int get setupTotalSteps => 3;
  int get setupDisplayStep => setupFlowVersion >= 2
      ? setupStep.clamp(0, 2)
      : setupStep >= 3
      ? 2
      : setupStep > 0
      ? 1
      : 0;
  bool get hasPaper => paper != null || paperText.trim().isNotEmpty;
  bool get hasScheme => scheme != null || schemeText.trim().isNotEmpty;
  bool get canAnalyse => setupComplete && scoredCount > 0;
  PupilResult result(String id) => results[id] ?? PupilResult(pupilId: id);
  ScoreBand band(String id) {
    final r = result(id);
    return scoreBand(r.marks, maximum, r.status);
  }

  List<PupilResult> get requiredReviews => pupils
      .where((p) => band(p.id) == ScoreBand.priority)
      .map((p) => result(p.id))
      .toList();
  int get reviewedRequired => requiredReviews
      .where((r) => r.stage == ScanStage.reviewed && r.reviewedAt != null)
      .length;
  int get scoredCount =>
      pupils.where((p) => band(p.id) != ScoreBand.notAssessed).length;
  ClassAssessment copyWith({
    Map<String, PupilResult>? results,
    EvidenceFile? paper,
    EvidenceFile? scheme,
    String? name,
    String? maximum,
    bool? setupComplete,
    int? setupStep,
    String? paperText,
    String? schemeText,
    bool clearPaper = false,
    bool clearScheme = false,
    String? classId,
    List<ClassPupil>? pupils,
    SchoolSettings? settings,
    DateTime? dueAt,
    DateTime? completedAt,
    List<String>? skillIds,
    String? studyGroupId,
    String? studyGroupName,
    bool clearStudyGroup = false,
    int? setupFlowVersion,
    Map<String, dynamic>? questionDraft,
    bool clearQuestionDraft = false,
    Map<String, dynamic>? guidance,
  }) => ClassAssessment(
    guidance: guidance ?? this.guidance,
    id: id,
    classId: classId ?? this.classId,
    name: name ?? this.name,
    maximum: maximum ?? this.maximum,
    pupils: pupils ?? this.pupils,
    settings: settings ?? this.settings,
    createdAt: createdAt,
    results: results ?? this.results,
    paper: clearPaper ? null : paper ?? this.paper,
    scheme: clearScheme ? null : scheme ?? this.scheme,
    setupComplete: setupComplete ?? this.setupComplete,
    setupStep: setupStep ?? this.setupStep,
    paperText: paperText ?? this.paperText,
    schemeText: schemeText ?? this.schemeText,
    dueAt: dueAt ?? this.dueAt,
    completedAt: completedAt ?? this.completedAt,
    skillIds: skillIds ?? this.skillIds,
    studyGroupId: clearStudyGroup ? null : studyGroupId ?? this.studyGroupId,
    studyGroupName: clearStudyGroup
        ? null
        : studyGroupName ?? this.studyGroupName,
    setupFlowVersion: setupFlowVersion ?? this.setupFlowVersion,
    questionDraft: clearQuestionDraft
        ? null
        : questionDraft ?? this.questionDraft,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'classId': classId,
    'name': name,
    'maximum': maximum,
    'pupils': pupils.map((p) => p.toJson()).toList(),
    'settings': settings.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'results': results.map((k, v) => MapEntry(k, v.toJson())),
    'paper': paper?.toJson(),
    'scheme': scheme?.toJson(),
    'setupComplete': setupComplete,
    'setupStep': setupStep,
    'paperText': paperText,
    'schemeText': schemeText,
    'dueAt': dueAt?.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'skillIds': skillIds,
    'studyGroupId': studyGroupId,
    'studyGroupName': studyGroupName,
    'setupFlowVersion': setupFlowVersion,
    'questionDraft': questionDraft,
    'guidance': guidance,
  };
  factory ClassAssessment.fromJson(Map<String, dynamic> j) => ClassAssessment(
    guidance: j['guidance'] == null
        ? null
        : Map<String, dynamic>.from(j['guidance'] as Map),
    id: j['id'] as String,
    classId: j['classId'] as String,
    name: j['name'] as String,
    maximum: j['maximum'] as String,
    // Preserve assessments that already contain results. Older empty setups
    // become resumable drafts instead of producing empty analytical charts.
    setupComplete:
        j['setupComplete'] as bool? ??
        (j['results'] as Map).values.any(
          (r) => (r as Map)['status'] == 'marked' || r['marks'] != null,
        ),
    setupStep: j['setupStep'] as int? ?? 0,
    paperText: j['paperText'] as String? ?? '',
    schemeText: j['schemeText'] as String? ?? '',
    skillIds: List<String>.from(j['skillIds'] as List? ?? []),
    studyGroupId: j['studyGroupId'] as String?,
    studyGroupName: j['studyGroupName'] as String?,
    setupFlowVersion: j['setupFlowVersion'] as int? ?? 1,
    questionDraft: j['questionDraft'] == null
        ? null
        : Map<String, dynamic>.from(j['questionDraft'] as Map),
    dueAt: DateTime.tryParse(j['dueAt'] as String? ?? ''),
    completedAt: DateTime.tryParse(j['completedAt'] as String? ?? ''),
    pupils: (j['pupils'] as List)
        .map((p) => ClassPupil.fromJson(Map<String, dynamic>.from(p as Map)))
        .toList(),
    settings: SchoolSettings.fromJson(
      Map<String, dynamic>.from(j['settings'] as Map),
    ),
    createdAt: DateTime.parse(j['createdAt'] as String),
    results: Map<String, dynamic>.from(j['results'] as Map).map(
      (k, v) => MapEntry(
        k,
        PupilResult.fromJson(Map<String, dynamic>.from(v as Map)),
      ),
    ),
    paper: j['paper'] == null
        ? null
        : EvidenceFile.fromJson(Map<String, dynamic>.from(j['paper'] as Map)),
    scheme: j['scheme'] == null
        ? null
        : EvidenceFile.fromJson(Map<String, dynamic>.from(j['scheme'] as Map)),
  );
}
