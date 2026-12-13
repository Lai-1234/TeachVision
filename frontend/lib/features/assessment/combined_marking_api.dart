import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../app_environment.dart';
import '../teaching/teaching_store.dart';
import 'question_generation.dart';
import 'assessment_models.dart';
import 'evidence_repository.dart';

typedef CombinedMarkingRunner =
    Future<Map<String, dynamic>> Function(
      TeachingStore store,
      ClassAssessment exam,
      PupilResult? pupil,
      EvidenceRepository files,
    );

Future<Map<String, dynamic>> requestCombinedMarking(
  TeachingStore store,
  ClassAssessment a,
  PupilResult? r,
  EvidenceRepository files,
) async {
  final request = http.MultipartRequest(
    'POST',
    Uri.parse(
      '${AppEnvironment.current.backendUrl}/${r == null ? 'assessment-guidance' : 'combined-marking'}/',
    ),
  );
  final token = Firebase.apps.isEmpty
      ? null
      : await FirebaseAuth.instance.currentUser?.getIdToken();
  if (token != null) request.headers['Authorization'] = 'Bearer $token';
  request.fields.addAll({
    'skill_ids': jsonEncode(a.skillIds),
    'language': a.settings.language,
    'paper_text': anonymiseGenerationText(store, a.paperText),
    'scheme_text': anonymiseGenerationText(store, a.schemeText),
  });
  if (r != null) {
    request.fields.addAll({
      'teacher_note': anonymiseGenerationText(
        store,
        r.marking['teacherNote'] as String? ?? '',
      ),
      'marks': r.marks ?? '',
      'maximum': a.maximum,
      'correct': '${r.marking['correct']}',
      'question_count': '${r.marking['total']}',
      'checks': jsonEncode(r.marking['checks'] ?? {}),
    });
  }
  for (final (field, refs) in [
    ('paper', [if (a.paper != null) a.paper!]),
    ('scheme', [if (a.scheme != null) a.scheme!]),
    ('pages', r?.files ?? <EvidenceFile>[]),
  ]) {
    for (final ref in refs) {
      final bytes = await files.get(store.scope, ref.id);
      if (bytes == null) {
        throw StateError('An attachment is missing. Attach it again.');
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          field,
          bytes,
          filename: ref.name,
          contentType: MediaType.parse(ref.mime),
        ),
      );
    }
  }
  final client = http.Client();
  try {
    final streamed = await client
        .send(request)
        .timeout(const Duration(seconds: 120));
    final response = await http.Response.fromStream(
      streamed,
    ).timeout(const Duration(seconds: 120));
    if (response.statusCode != 200) {
      throw StateError(
        response.statusCode == 401
            ? 'Sign in before using AI.'
            : 'AI could not complete this draft. Your saved work is preserved. Retry explicitly.',
      );
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  } finally {
    client.close();
  }
}
