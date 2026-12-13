enum TpScope { topic, skillGroup, overall }

enum TpEvidenceKind { written, observation, oral, followUp, project }

/// Snapshots keep the evidence cited in an earlier judgement intelligible after edits.
class TpEvidence {
  TpEvidence({
    required this.id,
    required this.kind,
    required this.description,
    required this.at,
    this.sourceId,
    List<String> attachmentIds = const [],
  }) : attachmentIds = List.unmodifiable(attachmentIds);
  final String id, description;
  final TpEvidenceKind kind;
  final DateTime at;
  final String? sourceId;
  final List<String> attachmentIds;
  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'description': description,
    'at': at.toIso8601String(),
    'sourceId': sourceId,
    'attachmentIds': attachmentIds,
  };
  factory TpEvidence.fromJson(Map<String, dynamic> j) => TpEvidence(
    id: j['id'] as String,
    kind: TpEvidenceKind.values.byName(j['kind'] as String),
    description: j['description'] as String,
    at: DateTime.parse(j['at'] as String),
    sourceId: j['sourceId'] as String?,
    attachmentIds: List<String>.from(j['attachmentIds'] as List? ?? []),
  );
}

class TpJudgement {
  TpJudgement({
    required this.id,
    required this.classId,
    required this.pupilId,
    required this.pupilName,
    required this.scope,
    required this.level,
    required this.descriptor,
    required this.curriculumReference,
    required this.reason,
    required this.teacherId,
    required this.teacherName,
    required this.at,
    required this.learningReviewed,
    this.topicCode,
    this.previousId,
    this.referenceVersion = '',
    this.assessmentId,
    List<String> skillIds = const [],
    List<TpEvidence> evidence = const [],
  }) : skillIds = List.unmodifiable(skillIds.toSet().toList()..sort()),
       evidence = List.unmodifiable(evidence) {
    if (level != null && (level! < 1 || level! > 6)) {
      throw const FormatException('TP must be 1–6 or not yet determined.');
    }
    if ((scope == TpScope.skillGroup &&
            (assessmentId == null || skillIds.isEmpty)) ||
        (scope == TpScope.topic && topicCode == null) ||
        (scope == TpScope.overall &&
            (topicCode != null || skillIds.isNotEmpty))) {
      throw const FormatException('Invalid TP scope.');
    }
  }
  final String id, classId, pupilId, pupilName, descriptor, curriculumReference;
  final String reason, teacherId, teacherName, referenceVersion;
  final String? topicCode, previousId, assessmentId;
  final TpScope scope;
  final int? level; // null means explicitly not yet determined, never TP0.
  final List<String> skillIds;
  final List<TpEvidence> evidence;
  final DateTime at;
  final bool learningReviewed;
  String get scopeKey => scope == TpScope.skillGroup
      ? 'assessment:$assessmentId:${skillIds.join(',')}'
      : scope == TpScope.overall
      ? 'overall'
      : 'topic:$topicCode:${skillIds.join(',')}';
  Map<String, dynamic> toJson() => {
    'id': id,
    'classId': classId,
    'pupilId': pupilId,
    'pupilName': pupilName,
    'scope': scope.name,
    'assessmentId': assessmentId,
    'topicCode': topicCode,
    'skillIds': skillIds,
    'level': level,
    'descriptor': descriptor,
    'curriculumReference': curriculumReference,
    'referenceVersion': referenceVersion,
    'reason': reason,
    'teacherId': teacherId,
    'teacherName': teacherName,
    'at': at.toIso8601String(),
    'previousId': previousId,
    'learningReviewed': learningReviewed,
    'evidence': evidence.map((e) => e.toJson()).toList(),
  };
  factory TpJudgement.fromJson(Map<String, dynamic> j) => TpJudgement(
    id: j['id'] as String,
    classId: j['classId'] as String,
    pupilId: j['pupilId'] as String,
    pupilName: j['pupilName'] as String,
    scope: TpScope.values.byName(j['scope'] as String),
    assessmentId: j['assessmentId'] as String?,
    topicCode: j['topicCode'] as String?,
    level: j['level'] as int?,
    skillIds: List<String>.from(j['skillIds'] as List? ?? []),
    descriptor: j['descriptor'] as String,
    curriculumReference: j['curriculumReference'] as String,
    referenceVersion: j['referenceVersion'] as String? ?? '',
    reason: j['reason'] as String,
    teacherId: j['teacherId'] as String,
    teacherName: j['teacherName'] as String,
    at: DateTime.parse(j['at'] as String),
    previousId: j['previousId'] as String?,
    learningReviewed: j['learningReviewed'] == true,
    evidence: (j['evidence'] as List)
        .map((e) => TpEvidence.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}
