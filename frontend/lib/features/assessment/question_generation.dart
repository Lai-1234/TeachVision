import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import '../../app_environment.dart';
import '../teaching/teaching_store.dart';
import 'assessment_models.dart';
import 'curriculum_catalog.dart';

typedef AssessmentDraftGenerator =
    Future<GeneratedQuestionDraft> Function(
      TeachingStore store,
      ClassAssessment assessment,
      String prompt,
      int count,
      String format,
    );

String anonymiseGenerationText(TeachingStore store, String text) {
  var value = text;
  final names =
      {
          for (final c in store.classes)
            for (final p in c.pupils) p.name,
          store.currentTeacherName,
          if (store.teacherProfile != null) store.teacherProfile!.name,
        }.where((n) => n.trim().length >= 2).toList()
        ..sort((a, b) => b.length.compareTo(a.length));
  for (final name in names) {
    value = value.replaceAll(
      RegExp('\\b${RegExp.escape(name)}\\b', caseSensitive: false),
      '[name removed]',
    );
  }
  value = value.replaceAll(
    RegExp(r'[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}'),
    '[email removed]',
  );
  return value.replaceAll(RegExp(r'\+?\d[\d -]{6,}\d'), '[number removed]');
}

List<Map<String, dynamic>> generationNeeds(
  TeachingStore store,
  ClassAssessment target,
) {
  final audience = target.pupils.map((p) => p.id).toSet();
  final pupils = <String, Set<String>>{}, notes = <String, Set<String>>{};
  for (final exam in store.assessments.where(
    (a) => a.setupComplete && a.classId == target.classId,
  )) {
    for (final p in exam.pupils.where((p) => audience.contains(p.id))) {
      final result = exam.result(p.id);
      for (final need in result.needs) {
        if (curriculumSkill(need.skillId) == null ||
            (target.skillIds.isNotEmpty &&
                !target.skillIds.contains(need.skillId)) ||
            (need.origin == 'scan' &&
                (result.stage != ScanStage.reviewed ||
                    result.reviewedAt == null))) {
          continue;
        }
        pupils.putIfAbsent(need.skillId, () => {}).add(p.id);
        final note = anonymiseGenerationText(store, need.note).trim();
        if (note.isNotEmpty) {
          notes
              .putIfAbsent(need.skillId, () => {})
              .add(note.length > 500 ? note.substring(0, 500) : note);
        }
      }
    }
  }
  return [
    for (final e in pupils.entries)
      {
        'skillId': e.key,
        'pupilCount': e.value.length,
        'notes': (notes[e.key] ?? <String>{}).take(3).toList(),
      },
  ];
}

class GeneratedQuestion {
  GeneratedQuestion.fromJson(Map<String, dynamic> j)
    : stem = j['stem'] as String,
      kind = j['kind'] as String,
      options = List<String>.from(j['options'] as List)
          .map(
            (option) =>
                option.replaceFirst(RegExp(r'^\s*[A-Da-d][.)]\s*'), '').trim(),
          )
          .toList(),
      answer = j['answer'] as String,
      explanation = j['explanation'] as String,
      marks = j['marks'] as int,
      skillId = j['skillId'] as String;
  final String stem, kind, answer, explanation, skillId;
  final List<String> options;
  final int marks;
  Map<String, dynamic> toJson() => {
    'stem': stem,
    'kind': kind,
    'options': options,
    'answer': answer,
    'explanation': explanation,
    'marks': marks,
    'skillId': skillId,
  };
}

class GeneratedQuestionDraft {
  GeneratedQuestionDraft.fromJson(Map<String, dynamic> j)
    : title = j['title'] as String,
      rationale = j['rationale'] as String,
      questions = (j['questions'] as List)
          .map(
            (q) =>
                GeneratedQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
          )
          .toList();
  final String title, rationale;
  final List<GeneratedQuestion> questions;
  int get maximum => questions.fold(0, (sum, q) => sum + q.marks);
  Map<String, dynamic> toJson() => {
    'title': title,
    'rationale': rationale,
    'questions': questions.map((q) => q.toJson()).toList(),
  };
  String get paperText => [
    for (var i = 0; i < questions.length; i++)
      'Q${i + 1}. ${questions[i].stem} (${questions[i].marks})\n${[for (var n = 0; n < questions[i].options.length; n++) '${String.fromCharCode(65 + n)}. ${questions[i].options[n]}'].join('\n')}',
  ].join('\n\n');
  String get schemeText => [
    for (var i = 0; i < questions.length; i++)
      'Q${i + 1}. ${questions[i].answer}${questions[i].kind == 'objective' ? ' — ${questions[i].options[questions[i].answer.codeUnitAt(0) - 65]}' : ''}\n${questions[i].explanation}\nMarks: ${questions[i].marks}',
  ].join('\n\n');
}

Future<GeneratedQuestionDraft> generateAssessmentQuestions(
  TeachingStore store,
  ClassAssessment exam,
  String prompt,
  int count,
  String format, {
  http.Client? client,
}) async {
  final token = Firebase.apps.isEmpty
      ? null
      : await FirebaseAuth.instance.currentUser?.getIdToken();
  final transport = client ?? http.Client();
  try {
    final response = await transport
        .post(
          Uri.parse(
            '${AppEnvironment.current.backendUrl}/draft-assessment-questions/',
          ),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'prompt': anonymiseGenerationText(store, prompt),
            'count': count,
            'format': format,
            'language': exam.settings.language,
            'school_type': exam.settings.schoolType,
            'skillIds': exam.skillIds,
            'needs': generationNeeds(store, exam),
          }),
        )
        .timeout(const Duration(seconds: 120));
    if (response.statusCode != 200) {
      throw StateError(
        response.statusCode == 401
            ? store.text(
                'Sign in before generating a draft.',
                'Log masuk sebelum menjana draf.',
              )
            : store.text(
                'AI could not produce a complete draft. Your existing questions are unchanged. Retry explicitly.',
                'AI tidak dapat menghasilkan draf lengkap. Soalan sedia ada dikekalkan. Cuba semula apabila bersedia.',
              ),
      );
    }
    final draft = GeneratedQuestionDraft.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
    if (draft.questions.length != count) {
      throw const FormatException('Incomplete question draft.');
    }
    for (final q in draft.questions) {
      if (q.marks < 1 ||
          q.stem.trim().isEmpty ||
          q.answer.trim().isEmpty ||
          !['objective', 'subjective'].contains(q.kind) ||
          (q.kind == 'objective' &&
              (q.options.length != 4 ||
                  !['A', 'B', 'C', 'D'].contains(q.answer)))) {
        throw const FormatException('Invalid generated question.');
      }
    }
    return draft;
  } finally {
    if (client == null) transport.close();
  }
}
