import '../assessment/assessment_models.dart' show SchoolSettings;

String teachingId(String prefix) =>
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';
int _sequence = 0;

class PracticeItem {
  const PracticeItem(this.prompt, this.answer, {this.skillId});
  final String prompt;
  final String answer;
  final String? skillId;
  Map<String, dynamic> toJson() => {
    'prompt': prompt,
    'answer': answer,
    'skillId': skillId,
  };
  factory PracticeItem.fromJson(Map<String, dynamic> json) => PracticeItem(
    json['prompt'] as String,
    json['answer'] as String,
    skillId: json['skillId'] as String?,
  );
}

class TeachingPack {
  const TeachingPack({
    required this.id,
    required this.templateId,
    required this.title,
    required this.topic,
    required this.difficulty,
    required this.language,
    required this.observation,
    required this.explanation,
    required this.example,
    required this.questions,
    required this.followUp,
    required this.updatedAt,
    this.ready = false,
    this.skillIds = const [],
    this.sourceNote = '',
    this.prerequisite = false,
    this.teachingNotes = '',
    this.module = const {},
  });
  final String id, templateId, title, topic, difficulty, language;
  final String observation, explanation, example;
  final List<PracticeItem> questions, followUp;
  final DateTime updatedAt;
  final bool ready;
  final List<String> skillIds;
  final String sourceNote;
  final bool prerequisite;
  final String teachingNotes;
  final Map<String, dynamic> module;

  TeachingPack copyWith({
    String? id,
    String? title,
    String? observation,
    String? explanation,
    String? example,
    List<PracticeItem>? questions,
    List<PracticeItem>? followUp,
    bool? ready,
    String? teachingNotes,
    List<String>? skillIds,
    Map<String, dynamic>? module,
  }) => TeachingPack(
    id: id ?? this.id,
    module: module ?? this.module,
    templateId: templateId,
    title: title ?? this.title,
    topic: topic,
    difficulty: difficulty,
    language: language,
    observation: observation ?? this.observation,
    explanation: explanation ?? this.explanation,
    example: example ?? this.example,
    questions: questions ?? this.questions,
    followUp: followUp ?? this.followUp,
    ready:
        ready ??
        ((title != null ||
                observation != null ||
                explanation != null ||
                example != null ||
                questions != null ||
                followUp != null ||
                teachingNotes != null)
            ? false
            : this.ready),
    updatedAt: DateTime.now(),
    skillIds: skillIds ?? this.skillIds,
    sourceNote: sourceNote,
    prerequisite: prerequisite,
    teachingNotes: teachingNotes ?? this.teachingNotes,
  );

  bool get valid =>
      title.trim().isNotEmpty &&
      explanation.trim().isNotEmpty &&
      example.trim().isNotEmpty &&
      questions.isNotEmpty &&
      followUp.isNotEmpty &&
      [
        ...questions,
        ...followUp,
      ].every((q) => q.prompt.trim().isNotEmpty && q.answer.trim().isNotEmpty);

  Map<String, dynamic> toJson() => {
    'id': id,
    'module': module,
    'templateId': templateId,
    'title': title,
    'topic': topic,
    'difficulty': difficulty,
    'language': language,
    'observation': observation,
    'explanation': explanation,
    'example': example,
    'questions': questions.map((q) => q.toJson()).toList(),
    'followUp': followUp.map((q) => q.toJson()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
    'ready': ready,
    'skillIds': skillIds,
    'sourceNote': sourceNote,
    'prerequisite': prerequisite,
    'teachingNotes': teachingNotes,
  };
  factory TeachingPack.fromJson(Map<String, dynamic> j) => TeachingPack(
    id: j['id'] as String,
    module: Map<String, dynamic>.from(j['module'] as Map? ?? {}),
    templateId: j['templateId'] as String,
    title: j['title'] as String,
    topic: j['topic'] as String,
    difficulty: j['difficulty'] as String,
    language: j['language'] as String,
    observation: j['observation'] as String,
    explanation: j['explanation'] as String,
    example: j['example'] as String,
    teachingNotes: j['teachingNotes'] as String? ?? '',
    questions: (j['questions'] as List)
        .map((q) => PracticeItem.fromJson(Map<String, dynamic>.from(q as Map)))
        .toList(),
    followUp: (j['followUp'] as List)
        .map((q) => PracticeItem.fromJson(Map<String, dynamic>.from(q as Map)))
        .toList(),
    updatedAt: DateTime.parse(j['updatedAt'] as String),
    ready: j['ready'] == true,
    skillIds: List<String>.from(j['skillIds'] as List? ?? []),
    sourceNote: j['sourceNote'] as String? ?? '',
    prerequisite: j['prerequisite'] == true,
  );
}

class ClassPupil {
  const ClassPupil({required this.id, required this.name});
  final String id, name;
  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory ClassPupil.fromJson(Map<String, dynamic> j) =>
      ClassPupil(id: j['id'] as String, name: j['name'] as String);
}

class TeachingClass {
  const TeachingClass({
    required this.id,
    required this.name,
    required this.pupils,
    this.sample = false,
    this.settings,
  });
  final String id, name;
  final List<ClassPupil> pupils;
  final bool sample;
  final SchoolSettings? settings;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'pupils': pupils.map((p) => p.toJson()).toList(),
    'sample': sample,
    'settings': settings?.toJson(),
  };
  factory TeachingClass.fromJson(Map<String, dynamic> j) => TeachingClass(
    id: j['id'] as String,
    name: j['name'] as String,
    pupils: (j['pupils'] as List)
        .map((p) => ClassPupil.fromJson(Map<String, dynamic>.from(p as Map)))
        .toList(),
    sample: j['sample'] == true,
    settings: j['settings'] == null
        ? null
        : SchoolSettings.fromJson(
            Map<String, dynamic>.from(j['settings'] as Map),
          ),
  );
}

class TeachingGroup {
  const TeachingGroup({
    required this.id,
    required this.classId,
    required this.name,
    required this.pupilIds,
    required this.observation,
    this.skillId,
    this.assessmentId,
  });
  final String id, classId, name, observation;
  final List<String> pupilIds;
  final String? skillId, assessmentId;
  Map<String, dynamic> toJson() => {
    'id': id,
    'classId': classId,
    'name': name,
    'pupilIds': pupilIds,
    'observation': observation,
    'skillId': skillId,
    'assessmentId': assessmentId,
  };
  factory TeachingGroup.fromJson(Map<String, dynamic> j) => TeachingGroup(
    id: j['id'] as String,
    classId: j['classId'] as String,
    name: j['name'] as String,
    pupilIds: List<String>.from(j['pupilIds'] as List),
    observation: j['observation'] as String,
    skillId: j['skillId'] as String?,
    assessmentId: j['assessmentId'] as String?,
  );
}

enum PupilOutcome {
  notChecked('Not checked'),
  needsSupport('Needs support'),
  improving('Improving'),
  ready('Ready for next step');

  const PupilOutcome(this.label);
  final String label;
}

class FollowUpCheck {
  const FollowUpCheck({
    required this.at,
    required this.outcomes,
    required this.note,
  });
  final DateTime at;
  final Map<String, PupilOutcome> outcomes;
  final String note;
  Map<String, dynamic> toJson() => {
    'at': at.toIso8601String(),
    'note': note,
    'outcomes': outcomes.map((k, v) => MapEntry(k, v.name)),
  };
  factory FollowUpCheck.fromJson(Map<String, dynamic> j) => FollowUpCheck(
    at: DateTime.parse(j['at'] as String),
    note: j['note'] as String,
    outcomes: Map<String, dynamic>.from(j['outcomes'] as Map).map(
      (k, v) => MapEntry(
        k,
        PupilOutcome.values.firstWhere(
          (o) => o.name == v,
          orElse: () => PupilOutcome.notChecked,
        ),
      ),
    ),
  );
}

class TeachingIntervention {
  const TeachingIntervention({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.className,
    required this.observation,
    required this.pupils,
    required this.pack,
    required this.createdAt,
    this.assessmentId,
    this.skillId,
    this.deliveredAt,
    this.dueAt,
    this.checks = const [],
    this.classId,
    this.assignmentKind = 'pack',
    this.cycle = const {},
  });
  final String id, groupId, groupName, className, observation;
  final String? classId;
  final String assignmentKind;
  final Map<String, dynamic> cycle;
  bool get isWholeClass => groupId.isEmpty && classId != null;
  // Preserve the teaching target even when the live group is edited later.
  final String? assessmentId, skillId;
  // Snapshots preserve who received which materials when a group/pack changes.
  final List<ClassPupil> pupils;
  final TeachingPack pack;
  final DateTime createdAt;
  final DateTime? deliveredAt, dueAt;
  final List<FollowUpCheck> checks;

  bool get needsFollowUp => deliveredAt != null && checks.isEmpty;
  PupilOutcome outcomeFor(String pupilId) {
    for (final check in checks.reversed) {
      final outcome = check.outcomes[pupilId];
      if (outcome != null && outcome != PupilOutcome.notChecked) return outcome;
    }
    return PupilOutcome.notChecked;
  }

  DateTime? checkedAt(String pupilId) {
    for (final check in checks.reversed) {
      if (check.outcomes[pupilId] != null &&
          check.outcomes[pupilId] != PupilOutcome.notChecked) {
        return check.at;
      }
    }
    return null;
  }

  int get checkedCount =>
      pupils.where((p) => outcomeFor(p.id) != PupilOutcome.notChecked).length;
  TeachingIntervention copyWith({
    DateTime? deliveredAt,
    DateTime? dueAt,
    List<FollowUpCheck>? checks,
    Map<String, dynamic>? cycle,
    String? assessmentId,
  }) => TeachingIntervention(
    id: id,
    groupId: groupId,
    classId: classId,
    assignmentKind: assignmentKind,
    groupName: groupName,
    className: className,
    observation: observation,
    pupils: pupils,
    pack: pack,
    createdAt: createdAt,
    assessmentId: assessmentId ?? this.assessmentId,
    cycle: cycle ?? this.cycle,
    skillId: skillId,
    deliveredAt: deliveredAt ?? this.deliveredAt,
    dueAt: dueAt ?? this.dueAt,
    checks: checks ?? this.checks,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'cycle': cycle,
    'groupId': groupId,
    'classId': classId,
    'assignmentKind': assignmentKind,
    'groupName': groupName,
    'className': className,
    'observation': observation,
    'pupils': pupils.map((p) => p.toJson()).toList(),
    'pack': pack.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'assessmentId': assessmentId,
    'skillId': skillId,
    'deliveredAt': deliveredAt?.toIso8601String(),
    'dueAt': dueAt?.toIso8601String(),
    'checks': checks.map((c) => c.toJson()).toList(),
  };
  factory TeachingIntervention.fromJson(
    Map<String, dynamic> j,
  ) => TeachingIntervention(
    id: j['id'] as String,
    cycle: Map<String, dynamic>.from(j['cycle'] as Map? ?? {}),
    groupId: j['groupId'] as String,
    classId: j['classId'] as String?,
    assignmentKind: j['assignmentKind'] as String? ?? 'pack',
    groupName: j['groupName'] as String,
    className: j['className'] as String,
    observation: j['observation'] as String,
    pupils: (j['pupils'] as List)
        .map((p) => ClassPupil.fromJson(Map<String, dynamic>.from(p as Map)))
        .toList(),
    pack: TeachingPack.fromJson(Map<String, dynamic>.from(j['pack'] as Map)),
    createdAt: DateTime.parse(j['createdAt'] as String),
    assessmentId: j['assessmentId'] as String?,
    skillId: j['skillId'] as String?,
    deliveredAt: DateTime.tryParse(j['deliveredAt'] as String? ?? ''),
    dueAt: DateTime.tryParse(j['dueAt'] as String? ?? ''),
    checks: (j['checks'] as List)
        .map((c) => FollowUpCheck.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList(),
  );
}

/// A full class and a selected study group are different assignment audiences.
class TeachingTarget {
  const TeachingTarget({required this.classId, this.groupId});
  final String classId;
  final String? groupId;
}

String materialBookmarkKey(TeachingPack pack, [int? questionIndex]) =>
    '${pack.templateId == 'custom' ? pack.id : pack.templateId}|${pack.language}|${questionIndex ?? 'material'}';

class MaterialBookmark {
  const MaterialBookmark({
    required this.key,
    required this.pack,
    this.questionIndex,
  });
  final String key;
  final TeachingPack pack;
  final int? questionIndex;
  Map<String, dynamic> toJson() => {
    'key': key,
    'pack': pack.toJson(),
    'questionIndex': questionIndex,
  };
  factory MaterialBookmark.fromJson(Map<String, dynamic> j) => MaterialBookmark(
    key: j['key'] as String,
    pack: TeachingPack.fromJson(Map<String, dynamic>.from(j['pack'] as Map)),
    questionIndex: j['questionIndex'] as int?,
  );
}

class TeacherProfile {
  const TeacherProfile({
    required this.name,
    required this.email,
    required this.school,
    this.phone = '',
    this.subject = 'Mathematics',
    this.year = 'Year 6',
    this.experience = '',
    this.qualification = '',
    this.bio = '',
    this.demo = false,
  });
  final String name,
      email,
      school,
      phone,
      subject,
      year,
      experience,
      qualification,
      bio;
  final bool demo;
  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'school': school,
    'phone': phone,
    'subject': subject,
    'year': year,
    'experience': experience,
    'qualification': qualification,
    'bio': bio,
    'demo': demo,
  };
  factory TeacherProfile.fromJson(Map<String, dynamic> j) => TeacherProfile(
    name: j['name'] as String? ?? '',
    email: j['email'] as String? ?? '',
    school: j['school'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    subject: j['subject'] as String? ?? 'Mathematics',
    year: j['year'] as String? ?? 'Year 6',
    experience: j['experience'] as String? ?? '',
    qualification: j['qualification'] as String? ?? '',
    bio: j['bio'] as String? ?? '',
    demo: j['demo'] == true,
  );
}
