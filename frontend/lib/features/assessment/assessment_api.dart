import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../app_environment.dart';
import 'assessment_models.dart';
import 'evidence_repository.dart';
import 'review_progress.dart';

Future<(bool, String, List<ScanFinding>)> analyseAssessment(
  ClassAssessment exam,
  PupilResult result,
  String scope,
  EvidenceRepository files, {
  String? token,
  void Function(ReviewPhase)? onPhase,
  http.Client? client,
}) async {
  final clock = Stopwatch()..start();
  void timing(String stage, [int? bytes]) => developer.log(
    '$stage elapsed_ms=${clock.elapsedMilliseconds}${bytes == null ? '' : ' bytes=$bytes'}',
    name: 'teachvision.review.client',
  );
  onPhase?.call(ReviewPhase.preparing);
  if (!exam.setupComplete || !exam.hasPaper || !exam.hasScheme) {
    throw StateError(
      'Attach the question paper and answer scheme first. / Lampirkan kertas soalan dan skema jawapan dahulu.',
    );
  }
  final request = http.MultipartRequest(
    'POST',
    Uri.parse('${AppEnvironment.current.backendUrl}/review-assessment/'),
  );
  request.fields.addAll({
    'language': exam.settings.language,
    'school_type': exam.settings.schoolType,
    'paper_text': exam.paperText,
    'scheme_text': exam.schemeText,
  });
  if (token == null && Firebase.apps.isNotEmpty) {
    token = await FirebaseAuth.instance.currentUser?.getIdToken();
  }
  if (token != null) request.headers['Authorization'] = 'Bearer $token';
  timing('authentication_ready');
  var totalBytes = 0;
  for (final (field, refs) in [
    ('paper', [if (exam.paper != null) exam.paper!]),
    ('scheme', [if (exam.scheme != null) exam.scheme!]),
    ('pages', result.files),
  ]) {
    for (final ref in refs) {
      final bytes = await files.get(scope, ref.id);
      if (bytes == null) {
        throw StateError(
          'An attachment is unavailable on this device. Attach it again. / Lampirkan semula fail yang tiada.',
        );
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          field,
          bytes,
          filename: ref.name,
          contentType: MediaType.parse(ref.mime),
        ),
      );
      totalBytes += bytes.length;
    }
  }
  timing('attachments_ready', totalBytes);
  onPhase?.call(ReviewPhase.waiting);
  final transport = client ?? http.Client();
  late final http.Response response;
  try {
    final stream = await transport
        .send(request)
        .timeout(const Duration(seconds: 100));
    timing('response_headers');
    response = await http.Response.fromStream(
      stream,
    ).timeout(const Duration(seconds: 100));
    timing('response_body');
  } finally {
    if (client == null) transport.close();
  }
  if (response.statusCode != 200) {
    throw StateError(switch (response.statusCode) {
      401 =>
        'Sign in again before AI review. Saved files remain available. / Log masuk semula sebelum semakan AI. Fail kekal disimpan.',
      400 || 413 || 422 =>
        'Check the paper, scheme and pupil images: 1–8 images, at most 10 MB each and 25 MB combined. / Semak kertas, skema dan imej: 1–8 imej, maksimum 10 MB setiap fail dan 25 MB keseluruhan.',
      429 =>
        'AI is busy or its quota is unavailable. Retry later using saved files. / AI sibuk atau kuota tidak tersedia. Cuba semula kemudian dengan fail tersimpan.',
      _ =>
        'AI review unavailable (${response.statusCode}). Saved files can be retried. / Semakan AI tidak tersedia. Fail tersimpan boleh dicuba semula.',
    });
  }
  onPhase?.call(ReviewPhase.checking);
  final decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Invalid review response.');
  }
  final body = decoded;
  if (body['readable'] is! bool ||
      body['summary'] is! String ||
      body['findings'] is! List) {
    throw const FormatException('Invalid review response.');
  }
  final findings = (body['findings'] as List)
      .map((f) => ScanFinding.fromJson(Map<String, dynamic>.from(f as Map)))
      .toList();
  timing('response_checked');
  return (
    body['readable'] == true,
    body['summary'] as String? ?? '',
    body['readable'] == true ? findings : <ScanFinding>[],
  );
}
