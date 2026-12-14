import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'teaching_models.dart';
import '../assessment/assessment_models.dart';
import '../assessment/curriculum_catalog.dart';
import '../assessment/evidence_repository.dart';
import 'demo_data.dart';
import '../mastery/tp_models.dart';
import '../mastery/tp_curriculum.dart';
import '../assessment/review_coordinator.dart';
import '../assessment/combined_marking_coordinator.dart';

class TeachingStore extends ChangeNotifier {
  TeachingStore({
    this.scope = 'guest',
    this.includeDemoData = false,
    this.cloudBacked = false,
    Future<String?> Function()? read,
    Future<void> Function(String)? write,
  }) {
    if (read != null && write != null) {
      _read = read;
      _write = write;
      return;
    }
    final preferences = SharedPreferencesAsync();
    final key = 'teachvision.teaching.v1.$scope';
    _read = read ?? () => preferences.getString(key);
    _write = write ?? (value) => preferences.setString(key, value);
  }
  final String scope;
  final bool includeDemoData;
  final bool cloudBacked;
  String? syncNotice;
  int demoDataVersion = 0;
  bool get hasDemoData =>
      classes.any((c) => c.id.startsWith(teachingDemoPrefix));
  bool? _demoView;
  bool isDemoClass(String id) => id.startsWith(teachingDemoPrefix);
  bool get hasTeacherRecords => classes.any((c) => !isDemoClass(c.id));
  bool get showDemoRecords => _demoView ?? (!hasTeacherRecords && hasDemoData);
  bool visibleClass(String id) => isDemoClass(id) == showDemoRecords;
  bool visibleIntervention(TeachingIntervention i) => visibleClass(
    i.classId ??
        groups.where((g) => g.id == i.groupId).firstOrNull?.classId ??
        (i.id.startsWith(teachingDemoPrefix) ? i.id : i.groupId),
  );
  void setDemoView(bool value) {
    _demoView = value;
    _changed();
  }

  late final Future<String?> Function() _read;
  late final Future<void> Function(String) _write;
  List<TeachingPack> packs = [];
  List<TeachingClass> classes = [];
  List<TeachingGroup> groups = [];
  List<TeachingIntervention> interventions = [];
  SchoolSettings settings = const SchoolSettings();
  List<ClassAssessment> assessments = [];
  TeacherProfile? teacherProfile;
  List<MaterialBookmark> bookmarks = [];
  List<TpJudgement> _tpJudgements = [];
  List<TpJudgement> get tpJudgements => List.unmodifiable(_tpJudgements);
  String currentTeacherName = '';
  int tutorialOfferVersion = 0;
  late final reviews = AssessmentReviewCoordinator(this, _changed);
  late final marking = CombinedMarkingCoordinator(this, _changed);
  bool _tpSaving = false;
  String text(String en, String ms) => settings.text(en, ms);
  bool loaded = false, saving = false;
  String? loadError, saveError;
  Future<void> _tail = Future.value();
  int _pending = 0;
  bool _disposed = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    try {
      final raw = await _read();
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['version'] != 1) {
          throw const FormatException('Unsupported workspace version.');
        }
        // Parse before applying, so an interrupted/invalid load never partially replaces data.
        final parsedPacks = (data['packs'] as List)
            .map(
              (p) => TeachingPack.fromJson(Map<String, dynamic>.from(p as Map)),
            )
            .toList();
        final parsedBookmarks = (data['bookmarks'] as List? ?? [])
            .map(
              (b) => MaterialBookmark.fromJson(
                Map<String, dynamic>.from(b as Map),
              ),
            )
            .toList();
        final parsedClasses = (data['classes'] as List)
            .map(
              (c) =>
                  TeachingClass.fromJson(Map<String, dynamic>.from(c as Map)),
            )
            .toList();
        final parsedGroups = (data['groups'] as List)
            .map(
              (g) =>
                  TeachingGroup.fromJson(Map<String, dynamic>.from(g as Map)),
            )
            .toList();
        final parsedInterventions = (data['interventions'] as List)
            .map(
              (i) => TeachingIntervention.fromJson(
                Map<String, dynamic>.from(i as Map),
              ),
            )
            .toList();
        final parsedAssessments = (data['assessments'] as List? ?? [])
            .map(
              (a) =>
                  ClassAssessment.fromJson(Map<String, dynamic>.from(a as Map)),
            )
            .toList();
        final parsedProfile = data['teacherProfile'] == null
            ? null
            : TeacherProfile.fromJson(
                Map<String, dynamic>.from(data['teacherProfile'] as Map),
              );
        final parsedTp = (data['tpJudgements'] as List? ?? [])
            .map(
              (j) => TpJudgement.fromJson(Map<String, dynamic>.from(j as Map)),
            )
            .toList();
        settings = SchoolSettings.fromJson(
          Map<String, dynamic>.from(data['settings'] as Map? ?? {}),
        );
        assessments = parsedAssessments
            .map(
              (a) => a.copyWith(
                results: a.results.map(
                  (k, r) => MapEntry(
                    k,
                    r.marking['state'] == 'working' ||
                            r.marking['state'] == 'queued'
                        ? r.copyWith(
                            stage: r.files.isEmpty ? r.stage : ScanStage.failed,
                            marking: {
                              ...r.marking,
                              'state': 'failed',
                              'error':
                                  'AI review was interrupted. Retry explicitly.',
                            },
                          )
                        : r.stage == ScanStage.analysing
                        ? r.copyWith(
                            stage: ScanStage.failed,
                            error:
                                'Analysis was interrupted. Retry with the saved files.',
                          )
                        : r,
                  ),
                ),
              ),
            )
            .toList();
        packs = parsedPacks;
        bookmarks = parsedBookmarks;
        classes = parsedClasses;
        groups = parsedGroups;
        interventions = parsedInterventions;
        teacherProfile = parsedProfile;
        _tpJudgements = parsedTp;
        demoDataVersion = data['demoDataVersion'] as int? ?? 0;
        tutorialOfferVersion = data['tutorialOfferVersion'] as int? ?? 0;
      }
      loadError = null;
      loaded = true;
      if (includeDemoData && demoDataVersion < teachingDemoVersion) {
        await addDemoData();
      }
    } catch (_) {
      loaded = false;
      loadError =
          'Your saved workspace could not be opened. Retry to keep the existing data safe.';
    }
    _changed();
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'tutorialOfferVersion': tutorialOfferVersion,
    'demoDataVersion': demoDataVersion,
    'packs': packs.map((p) => p.toJson()).toList(),
    'classes': classes.map((c) => c.toJson()).toList(),
    'groups': groups.map((g) => g.toJson()).toList(),
    'interventions': interventions.map((i) => i.toJson()).toList(),
    'settings': settings.toJson(),
    'assessments': assessments.map((a) => a.toJson()).toList(),
    'teacherProfile': teacherProfile?.toJson(),
    'bookmarks': bookmarks.map((b) => b.toJson()).toList(),
    'tpJudgements': _tpJudgements.map((j) => j.toJson()).toList(),
  };

  List<TpJudgement> tpHistory(String classId, String pupilId) => _tpJudgements
      .where((j) => j.classId == classId && j.pupilId == pupilId)
      .toList();

  List<TpJudgement> latestTp(String classId, String pupilId) {
    final seen = <String>{};
    return tpHistory(
      classId,
      pupilId,
    ).where((j) => seen.add(j.scopeKey)).toList();
  }

  /// Teacher judgements are append-only and never call scoreBand or change results.
  /// Publish the new judgement only after its complete snapshot is durable.
  Future<bool> recordTp({
    required String classId,
    required String pupilId,
    required TpScope tpScope,
    required int? level,
    required String descriptor,
    required String curriculumReference,
    required String reason,
    required String teacherName,
    required bool learningReviewed,
    String? topicCode,
    List<String> skillIds = const [],
    List<TpEvidence> evidence = const [],
  }) async {
    if (!loaded || loadError != null || _tpSaving) return false;
    final classroom = classById(classId);
    final pupil = classroom?.pupils.where((p) => p.id == pupilId).firstOrNull;
    if (pupil == null) throw ArgumentError('Select a pupil from this class.');
    if (level != null && (level < 1 || level > 6)) {
      throw ArgumentError('Choose TP1–TP6 or not yet determined.');
    }
    if (teacherName.trim().isEmpty ||
        reason.trim().isEmpty ||
        curriculumReference.trim().isEmpty) {
      throw ArgumentError(
        'Record the teacher, curriculum reference and reason.',
      );
    }
    if (tpScope == TpScope.overall) {
      throw ArgumentError(
        'Overall mathematics judgements are archived. Use an assessment skill group.',
      );
    }
    final topic = tpTopic(topicCode);
    if (tpScope == TpScope.topic &&
        (topic == null ||
            skillIds.any((id) => !topic.skills.any((s) => s.id == id)))) {
      throw ArgumentError(
        'Choose a topic and learning standards within that topic.',
      );
    }
    if (tpScope == TpScope.skillGroup) {
      throw ArgumentError(
        'Confirm assessment skill groups through the marking workflow.',
      );
    }
    if (tpScope == TpScope.overall &&
        (topicCode != null || skillIds.isNotEmpty)) {
      throw ArgumentError('Overall mathematics is a separate scope.');
    }
    if (level != null &&
        (!learningReviewed || descriptor.trim().isEmpty || evidence.isEmpty)) {
      throw ArgumentError(
        'Review the relevant learning, descriptor and evidence before recording a TP.',
      );
    }
    if (evidence.any(
          (e) =>
              e.id.isEmpty ||
              e.description.trim().isEmpty ||
              e.at.isAfter(DateTime.now()),
        ) ||
        evidence.map((e) => e.id).toSet().length != evidence.length) {
      throw ArgumentError(
        'Check the evidence descriptions, dates and duplicates.',
      );
    }
    _tpSaving = true;
    _pending++;
    saving = true;
    _changed();
    var succeeded = false;
    final operation = _tail.then((_) async {
      try {
        final sortedSkills = skillIds.toSet().toList()..sort();
        final key = tpScope == TpScope.overall
            ? 'overall'
            : 'topic:$topicCode:${sortedSkills.join(',')}';
        final previous = tpHistory(
          classId,
          pupilId,
        ).where((j) => j.scopeKey == key).firstOrNull;
        final record = TpJudgement(
          id: teachingId('tp'),
          classId: classId,
          pupilId: pupilId,
          pupilName: pupil.name,
          scope: tpScope,
          topicCode: topicCode,
          skillIds: sortedSkills,
          level: level,
          descriptor: descriptor.trim(),
          curriculumReference: curriculumReference.trim(),
          reason: reason.trim(),
          teacherId: scope,
          teacherName: teacherName.trim(),
          at: DateTime.now(),
          previousId: previous?.id,
          learningReviewed: learningReviewed,
          referenceVersion: tpReferenceVersion,
          evidence: evidence,
        );
        final updated = [record, ..._tpJudgements];
        await _write(
          jsonEncode({
            ...toJson(),
            'tpJudgements': updated.map((j) => j.toJson()).toList(),
          }),
        );
        _tpJudgements = updated;
        saveError = null;
        succeeded = true;
      } catch (_) {
        saveError =
            'TP was not saved. Your previous judgements are unchanged. Retry before closing.';
      }
    });
    _tail = operation;
    await operation;
    _tpSaving = false;
    _pending--;
    saving = _pending > 0;
    _changed();
    return succeeded;
  }

  Future<bool> confirmAssessmentJudgement(
    String examId,
    String pupilId, {
    required int? level,
    required List<int> acceptedNeeds,
    required String reason,
    required bool reviewed,
  }) async {
    final a = assessment(examId), r = assessment(examId).result(pupilId);
    final ai = r.marking['ai'] as Map?;
    if (!reviewed ||
        reason.trim().isEmpty ||
        ai == null ||
        r.marking['state'] != 'ready' ||
        ai['readable'] != true ||
        a.skillIds.isEmpty) {
      throw StateError('Review the AI draft and evidence before confirming.');
    }
    if (level != null && (level < 1 || level > 6)) {
      throw ArgumentError('Choose TP1–TP6 or not yet determined.');
    }
    if (a.band(pupilId) == ScoreBand.priority && r.files.isEmpty) {
      throw StateError('Attach pupil work below 40%.');
    }
    final candidates = List<Map<String, dynamic>>.from(
      (ai['needs'] as List).map((n) => Map<String, dynamic>.from(n as Map)),
    );
    if (acceptedNeeds.toSet().length != acceptedNeeds.length ||
        acceptedNeeds.any(
          (i) =>
              i < 0 ||
              i >= candidates.length ||
              !a.skillIds.contains(candidates[i]['skillId']),
        )) {
      throw ArgumentError('Check the selected learning needs.');
    }
    final stamp = DateTime.now();
    final needs = [
      ...r.needs.where(
        (n) => n.origin != 'scan' && n.origin != 'teacher-ai-confirmed',
      ),
      for (final i in acceptedNeeds)
        LearningNeed(
          skillId: candidates[i]['skillId'] as String,
          note: candidates[i]['note'] as String,
          evidence: candidates[i]['evidence'] as String,
          origin: r.files.isEmpty ? 'teacher-ai-confirmed' : 'scan',
        ),
    ];
    final result = r.copyWith(
      needs: needs,
      stage: ScanStage.reviewed,
      reviewedAt: stamp,
      reviewNote: reason.trim(),
      marking: {
        ...r.marking,
        'state': 'confirmed',
        'confirmedTp': level,
        'confirmedAt': stamp.toIso8601String(),
      },
      history: [
        ...r.history,
        {
          'at': stamp.toIso8601String(),
          'marks': r.marks,
          'status': r.status.name,
          'reviewNote': r.reviewNote,
          'needs': r.needs.map((n) => n.toJson()).toList(),
          'marking': r.marking,
        },
      ],
    );
    final skills = a.skillIds.toSet().toList()..sort();
    final key = 'assessment:${a.id}:${skills.join(',')}';
    final previous = tpHistory(
      a.classId,
      pupilId,
    ).where((j) => j.scopeKey == key).firstOrNull;
    final references = skills
        .map(curriculumSkill)
        .whereType<CurriculumSkill>()
        .map((s) => tpTopic(s.code.split('.').first)!.reference)
        .toSet()
        .join('; ');
    final record = TpJudgement(
      id: teachingId('tp'),
      classId: a.classId,
      pupilId: pupilId,
      pupilName: a.pupils.firstWhere((p) => p.id == pupilId).name,
      scope: TpScope.skillGroup,
      assessmentId: a.id,
      level: level,
      descriptor: ai['summary'] as String,
      curriculumReference: references,
      reason: reason.trim(),
      teacherId: scope,
      teacherName: currentTeacherName.isEmpty
          ? (teacherProfile?.name ?? 'Teacher')
          : currentTeacherName,
      at: stamp,
      learningReviewed: true,
      skillIds: skills,
      previousId: previous?.id,
      referenceVersion: tpReferenceVersion,
      evidence: [
        TpEvidence(
          id: teachingId('evidence'),
          kind: r.files.isEmpty
              ? TpEvidenceKind.observation
              : TpEvidenceKind.written,
          description:
              '${a.name}\n${r.marking['teacherNote'] ?? ''}\n${r.marking['correct']}/${r.marking['total']} correct; ${r.marks}/${a.maximum} marks.\n${jsonEncode(r.marking['checks'] ?? {})}\n${reason.trim()}',
          at: stamp,
          sourceId: a.id,
          attachmentIds: r.files.map((f) => f.id).toList(),
        ),
      ],
    );
    if (_tpSaving) return false;
    _tpSaving = true;
    _pending++;
    saving = true;
    _changed();
    var ok = false;
    final operation = _tail.then((_) async {
      final records = [record, ..._tpJudgements];
      final latest = assessment(examId);
      if (jsonEncode(latest.result(pupilId).toJson()) !=
          jsonEncode(r.toJson())) {
        return;
      }
      final updated = latest.copyWith(
        results: {...latest.results, pupilId: result},
      );
      final snapshot = {
        ...toJson(),
        'tpJudgements': records.map((j) => j.toJson()).toList(),
        'assessments': assessments
            .map((e) => (e.id == examId ? updated : e).toJson())
            .toList(),
      };
      try {
        await _write(jsonEncode(snapshot));
        _tpJudgements = records;
        assessments = assessments
            .map(
              (e) =>
                  e.id == examId &&
                      jsonEncode(e.result(pupilId).toJson()) ==
                          jsonEncode(r.toJson())
                  ? e.copyWith(results: {...e.results, pupilId: result})
                  : e,
            )
            .toList();
        saveError = null;
        ok = true;
      } catch (_) {
        saveError =
            'Judgement was not saved. Your previous records are unchanged. Retry.';
      }
    });
    _tail = operation;
    await operation;
    _tpSaving = false;
    _pending--;
    saving = _pending > 0;
    _changed();
    return ok;
  }

  /// Install a linked, fictional workspace once. Existing records and edits win.
  /// Store the actual sample pages before publishing their references in the UI.
  Future<bool> addDemoData({
    DateTime? now,
    EvidenceRepository? repository,
    Future<Uint8List> Function(String)? assetLoader,
  }) async {
    if (!loaded || loadError != null) return false;
    if (demoDataVersion >= teachingDemoVersion) return true;
    final assets = <String, Uint8List>{};
    for (final path in teachingDemoAssets) {
      assets[path] = assetLoader != null
          ? await assetLoader(path)
          : (await rootBundle.load(path)).buffer.asUint8List();
    }
    final demo = createTeachingDemo(
      now ?? DateTime.now(),
      assets.map((path, bytes) => MapEntry(path, bytes.length)),
    );
    final files = repository ?? createEvidenceRepository();
    for (final item in demo.evidence) {
      if (await files.get(scope, item.file.id) == null) {
        await files.put(scope, item.file.id, assets[item.asset]!);
      }
    }
    List<T> merge<T>(List<T> existing, List<T> added, String Function(T) key) {
      final keys = existing.map(key).toSet();
      return [...added.where((value) => keys.add(key(value))), ...existing];
    }

    classes = merge(classes, demo.classes, (c) => c.id);
    groups = merge(groups, demo.groups, (g) => g.id);
    packs = merge(packs, demo.packs, (p) => p.id);
    assessments = merge(assessments, demo.assessments, (a) => a.id);
    interventions = merge(interventions, demo.interventions, (i) => i.id);
    bookmarks = merge(bookmarks, demo.bookmarks, (b) => b.key);
    teacherProfile ??= demo.profile;
    demoDataVersion = teachingDemoVersion;
    return save();
  }

  Future<bool> putSettings(SchoolSettings value) {
    settings = value;
    return save();
  }

  Future<bool> putTeacherProfile(TeacherProfile value) {
    if (value.name.trim().isEmpty || value.school.trim().isEmpty) {
      throw ArgumentError('Enter your name and school.');
    }
    teacherProfile = value;
    return save();
  }

  bool isBookmarked(TeachingPack pack, [int? index]) =>
      bookmarks.any((b) => b.key == materialBookmarkKey(pack, index));
  Future<bool> toggleBookmark(TeachingPack pack, [int? index]) {
    if (index != null && (index < 0 || index >= pack.questions.length)) {
      throw ArgumentError('Unknown question.');
    }
    final key = materialBookmarkKey(pack, index);
    if (bookmarks.any((b) => b.key == key)) {
      bookmarks.removeWhere((b) => b.key == key);
    } else {
      bookmarks.insert(
        0,
        MaterialBookmark(
          key: key,
          pack: TeachingPack.fromJson(pack.toJson()),
          questionIndex: index,
        ),
      );
    }
    return save();
  }

  ClassAssessment assessment(String id) =>
      assessments.firstWhere((a) => a.id == id);
  Future<bool> completeAssessmentSetup(ClassAssessment value) {
    if (value.name.trim().isEmpty ||
        value.pupils.isEmpty ||
        value.dueAt == null ||
        !value.hasPaper ||
        !value.hasScheme) {
      throw StateError('Check the details, question paper and answer scheme.');
    }
    return putAssessment(
      value.copyWith(
        setupComplete: true,
        setupStep: value.setupFlowVersion >= 2 ? 2 : 3,
        completedAt: DateTime.now(),
      ),
    );
  }

  Future<bool> putAssessment(ClassAssessment value) {
    if (value.skillIds.any((id) => curriculumSkill(id) == null)) {
      throw ArgumentError('Choose known Year 6 learning standards.');
    }
    final existing = assessments.where((a) => a.id == value.id).firstOrNull;
    if (existing != null && existing.setupComplete) {
      final before = existing.toJson()
        ..remove('results')
        ..remove('dueAt')
        ..remove('guidance');
      final after = value.toJson()
        ..remove('results')
        ..remove('dueAt')
        ..remove('guidance');
      if (jsonEncode(before) != jsonEncode(after)) {
        throw StateError('Assessment setup is locked after confirmation.');
      }
    }
    ExactMark.parse(value.maximum);
    if (ExactMark.parse(value.maximum).isZero) {
      throw ArgumentError('Maximum must be positive.');
    }
    for (final r in value.results.values) {
      if (!value.pupils.any((p) => p.id == r.pupilId)) {
        throw ArgumentError('Unknown pupil.');
      }
      scoreBand(r.marks, value.maximum, r.status);
    }
    assessments.removeWhere((a) => a.id == value.id);
    assessments.insert(0, value);
    return save();
  }

  Future<bool> putResult(String examId, PupilResult value) {
    final exam = assessment(examId);
    if (!exam.setupComplete) {
      throw StateError('Complete assessment setup before recording results.');
    }
    return putAssessment(
      exam.copyWith(results: {...exam.results, value.pupilId: value}),
    );
  }

  /// One-time scope repair for older assessments saved before skills were required.
  Future<bool> setMissingAssessmentSkills(String examId, List<String> skills) {
    final a = assessment(examId);
    if (a.skillIds.isNotEmpty ||
        skills.isEmpty ||
        skills.any((id) => curriculumSkill(id) == null)) {
      throw StateError('The saved assessment scope cannot be replaced.');
    }
    assessments = assessments
        .map(
          (e) => e.id == examId
              ? e.copyWith(skillIds: skills.toSet().toList())
              : e,
        )
        .toList();
    return save();
  }

  /// Publish AI findings only after their snapshot has been saved successfully.
  Future<bool> persistAiResult(
    String examId,
    PupilResult value, {
    required bool Function() isCurrent,
  }) async {
    if (!loaded || loadError != null) return false;
    _pending++;
    saving = true;
    _changed();
    var ok = false;
    final operation = _tail.then((_) async {
      if (!isCurrent()) return;
      final exam = assessment(examId);
      final updated = exam.copyWith(
        results: {...exam.results, value.pupilId: value},
      );
      final snapshot = toJson();
      snapshot['assessments'] = assessments
          .map((a) => (a.id == examId ? updated : a).toJson())
          .toList();
      try {
        await _write(jsonEncode(snapshot));
        if (!isCurrent()) return;
        // Preserve unrelated edits made while the write was pending.
        final latest = assessment(examId);
        assessments = assessments
            .map(
              (a) => a.id == examId
                  ? latest.copyWith(
                      results: {
                        ...latest.results,
                        value.pupilId: latest
                            .result(value.pupilId)
                            .copyWith(
                              stage: value.stage,
                              findings: value.findings,
                              error: value.error,
                            ),
                      },
                    )
                  : a,
            )
            .toList();
        saveError = null;
        ok = true;
      } catch (_) {
        saveError =
            'AI results could not be saved. Keep this workspace open and retry saving. / Hasil AI tidak dapat disimpan. Kekalkan ruang kerja terbuka dan cuba simpan semula.';
      }
    });
    _tail = operation;
    await operation;
    _pending--;
    saving = _pending > 0;
    _changed();
    return ok;
  }

  Future<bool> reviewResult(
    String examId,
    String pupilId,
    List<ScanFinding> findings,
    String note,
  ) {
    final exam = assessment(examId),
        result = assessment(examId).result(pupilId);
    if (result.files.isEmpty ||
        ![
          ScanStage.awaitingReview,
          ScanStage.reviewed,
        ].contains(result.stage)) {
      throw StateError('A readable analysed scan is required.');
    }
    if (note.trim().isEmpty) {
      throw ArgumentError('Record the scope and decision.');
    }
    if (findings.any((f) => f.accepted && curriculumSkill(f.skillId) == null)) {
      throw ArgumentError('Select a skill for each accepted finding.');
    }
    final needs = [
      ...result.needs.where((n) => n.origin != 'scan'),
      for (final f in findings.where((f) => f.accepted))
        LearningNeed(
          skillId: f.skillId,
          note: f.interpretation,
          origin: 'scan',
          evidence: '${f.question}, page ${f.page}: ${f.observed}',
        ),
    ];
    return putResult(
      exam.id,
      result.copyWith(
        findings: findings,
        needs: needs,
        reviewNote: note.trim(),
        stage: ScanStage.reviewed,
        reviewedAt: DateTime.now(),
        error: '',
      ),
    );
  }

  Future<bool> save() async {
    if (!loaded || loadError != null) return false;
    _pending++;
    saving = true;
    _changed();
    // Serialize writes: an older autosave cannot finish after a newer edit.
    var succeeded = false;
    final operation = _tail.then((_) async {
      try {
        await _write(jsonEncode(toJson()));
        saveError = null;
        succeeded = true;
      } catch (_) {
        saveError = cloudBacked
            ? 'Changes are not saved online. Your local recovery copy is preserved. Retry, or reopen to resolve a device conflict.'
            : 'Changes are in memory but could not be saved on this device. Retry before closing.';
      }
    });
    _tail = operation;
    await operation;
    _pending--;
    saving = _pending > 0;
    _changed();
    return succeeded;
  }

  Future<bool> putPack(TeachingPack pack) {
    if (pack.ready && !pack.valid) {
      throw ArgumentError(
        'Complete all questions and answers before marking ready.',
      );
    }
    bookmarks = [
      for (final b in bookmarks)
        if (b.pack.id != pack.id)
          b
        else if (b.questionIndex == null ||
            b.questionIndex! < pack.questions.length)
          MaterialBookmark(
            key: b.key,
            pack: TeachingPack.fromJson(pack.toJson()),
            questionIndex: b.questionIndex,
          ),
    ];
    packs.removeWhere((p) => p.id == pack.id);
    packs.insert(0, pack);
    return save();
  }

  Future<bool> putClass(TeachingClass value) {
    classes.removeWhere((c) => c.id == value.id);
    classes.add(value);
    return save();
  }

  Future<bool> putGroup(TeachingGroup group) {
    final classroom = classById(group.classId);
    if (group.pupilIds.isEmpty ||
        classroom == null ||
        group.pupilIds.any((id) => !classroom.pupils.any((p) => p.id == id))) {
      throw ArgumentError('Select pupils from this class.');
    }
    groups.removeWhere((g) => g.id == group.id);
    groups.add(group);
    return save();
  }

  TeachingClass? classById(String id) {
    for (final value in classes) {
      if (value.id == id) return value;
    }
    return null;
  }

  TeachingIntervention assign(TeachingPack pack, TeachingGroup group) {
    return assignTo(
      pack,
      TeachingTarget(classId: group.classId, groupId: group.id),
    );
  }

  TeachingIntervention assignTo(
    TeachingPack pack,
    TeachingTarget target, {
    int? questionIndex,
  }) {
    if (!pack.ready || !pack.valid) {
      throw ArgumentError('Review and mark the pack ready first.');
    }
    final classroom = classById(target.classId);
    if (classroom == null) throw ArgumentError('Class not found.');
    final matching = groups.where(
      (g) => g.id == target.groupId && g.classId == target.classId,
    );
    if (target.groupId != null && matching.isEmpty) {
      throw ArgumentError('Study group not found in this class.');
    }
    final group = target.groupId == null ? null : matching.single;
    if (questionIndex != null &&
        (questionIndex < 0 || questionIndex >= pack.questions.length)) {
      throw ArgumentError('Choose a question from the material.');
    }
    final pupils = classroom.pupils
        .where((p) => group == null || group.pupilIds.contains(p.id))
        .toList();
    if (pupils.isEmpty) throw ArgumentError('This group has no pupils.');
    final selectedSkill = questionIndex == null
        ? null
        : (pack.questions[questionIndex].skillId ??
              (pack.skillIds.length == 1 ? pack.skillIds.single : null));
    final matchingFollowUp = selectedSkill == null
        ? pack.followUp
        : pack.followUp
              .where(
                (q) =>
                    q.skillId == selectedSkill ||
                    (q.skillId == null && pack.skillIds.length == 1),
              )
              .toList();
    final intervention = TeachingIntervention(
      id: teachingId('intervention'),
      groupId: group?.id ?? '',
      groupName: group?.name ?? classroom.name,
      classId: classroom.id,
      assignmentKind: questionIndex == null ? 'pack' : 'question',
      className: classroom.name,
      observation:
          group?.observation ??
          text('Whole-class teaching', 'Pengajaran seluruh kelas'),
      pupils: List.of(pupils),
      pack: TeachingPack.fromJson(
        (questionIndex == null
                ? pack
                : pack.copyWith(
                    title:
                        '${text('Question', 'Soalan')} ${questionIndex + 1} · ${pack.title}',
                    questions: [pack.questions[questionIndex]],
                    skillIds: [?selectedSkill],
                    followUp: matchingFollowUp.isEmpty
                        ? pack.followUp
                        : matchingFollowUp,
                    ready: true,
                  ))
            .toJson(),
      ),
      createdAt: DateTime.now(),
      assessmentId: group?.assessmentId,
      skillId: group?.skillId,
    );
    interventions.insert(0, intervention);
    return intervention;
  }

  Future<bool> savePackCycle(
    TeachingIntervention value, {
    ClassAssessment? assessment,
  }) async {
    final classroom = classById(value.classId ?? '');
    final existing = interventions.any((i) => i.id == value.id);
    if (classroom == null ||
        value.pupils.isEmpty ||
        (!existing &&
            value.pupils.any(
              (p) => !classroom.pupils.any((c) => c.id == p.id),
            ))) {
      throw ArgumentError('Check the class and pupil roster.');
    }
    if (assessment != null &&
        (assessment.classId != classroom.id ||
            assessment.skillIds.isEmpty ||
            assessment.skillIds.any((id) => curriculumSkill(id) == null))) {
      throw ArgumentError('Check the assessment skills.');
    }
    _pending++;
    saving = true;
    _changed();
    var ok = false;
    final operation = _tail.then((_) async {
      final previous = interventions.where((i) => i.id == value.id).firstOrNull;
      final records = [value, ...interventions.where((i) => i.id != value.id)];
      final exams = [...assessments];
      if (assessment != null && !exams.any((a) => a.id == assessment.id)) {
        exams.add(assessment);
      }
      final snapshot = {
        ...toJson(),
        'interventions': records.map((i) => i.toJson()).toList(),
        'assessments': exams.map((a) => a.toJson()).toList(),
      };
      try {
        await _write(jsonEncode(snapshot));
        // Preserve edits made while the write was pending.
        final current = interventions
            .where((i) => i.id == value.id)
            .firstOrNull;
        if (identical(current, previous)) {
          interventions.removeWhere((i) => i.id == value.id);
          interventions.insert(0, value);
        }
        if (assessment != null &&
            !assessments.any((a) => a.id == assessment.id)) {
          assessments.add(assessment);
        }
        saveError = null;
        ok = true;
      } catch (_) {
        saveError =
            'The teaching cycle could not be saved. Retry to preserve your changes.';
      }
    });
    _tail = operation;
    await operation;
    _pending--;
    saving = _pending > 0;
    _changed();
    return ok;
  }

  Future<bool> putIntervention(TeachingIntervention intervention) {
    interventions.removeWhere((i) => i.id == intervention.id);
    interventions.insert(0, intervention);
    return save();
  }

  Future<bool> addCheck(String id, FollowUpCheck check) {
    final current = interventions.firstWhere((i) => i.id == id);
    if (current.deliveredAt == null) {
      throw ArgumentError('Record teaching before a follow-up.');
    }
    final known = current.pupils.map((p) => p.id).toSet();
    final checked = check.outcomes.entries
        .where((e) => e.value != PupilOutcome.notChecked)
        .toList();
    if (checked.isEmpty || checked.any((e) => !known.contains(e.key))) {
      throw ArgumentError(
        'Record at least one pupil result from this intervention.',
      );
    }
    return putIntervention(
      current.copyWith(
        checks: [
          ...current.checks.where((existing) => existing.at != check.at),
          FollowUpCheck(
            at: check.at,
            outcomes: Map.fromEntries(checked),
            note: check.note,
          ),
        ],
      ),
    );
  }

  Future<void> addSampleClass() async {
    if (classes.any((c) => c.id == 'sample-class')) return;
    await putClass(
      TeachingClass(
        id: 'sample-class',
        name: 'Sample class - Year 6',
        sample: true,
        pupils: List.generate(
          6,
          (i) =>
              ClassPupil(id: 'sample-pupil-$i', name: 'Sample pupil ${i + 1}'),
        ),
      ),
    );
  }

  Future<ClassAssessment> addSampleAssessment() async {
    if (assessments.any((a) => a.id == 'sample-assessment')) {
      return assessment('sample-assessment');
    }
    await addSampleClass();
    final c = classById('sample-class')!;
    final results = <String, PupilResult>{};
    const marks = ['19', '15', '28', '30', '40'];
    for (var i = 0; i < c.pupils.length; i++) {
      final needs = <LearningNeed>[];
      if (i == 2) {
        needs.add(
          LearningNeed(
            skillId: 'MY-MATH-Y6-KSSR2017-SP2.1.1',
            note: text(
              'Demo observation: needs a fraction-division model.',
              'Pemerhatian contoh: memerlukan model bahagi pecahan.',
            ),
          ),
        );
      }
      if (i == 3) {
        needs.add(
          LearningNeed(
            skillId: 'MY-MATH-Y6-KSSR2017-SP2.3.3',
            note: text(
              'Demo observation: needs to identify the 100% reference quantity.',
              'Pemerhatian contoh: perlu mengenal pasti kuantiti rujukan 100%.',
            ),
          ),
        );
      }
      results[c.pupils[i].id] = PupilResult(
        pupilId: c.pupils[i].id,
        marks: i < marks.length ? marks[i] : null,
        status: i < marks.length ? ResultStatus.marked : ResultStatus.unmarked,
        needs: needs,
        origin: 'sample',
      );
    }
    final a = ClassAssessment(
      id: 'sample-assessment',
      classId: c.id,
      name: text(
        'Sample assessment - demo data',
        'Pentaksiran contoh - data demonstrasi',
      ),
      maximum: '50',
      pupils: List.of(c.pupils),
      settings: settings,
      createdAt: DateTime.now(),
      results: results,
    );
    await putAssessment(a);
    return a;
  }
}
