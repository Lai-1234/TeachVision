import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../../app_environment.dart';

class CloudTransport {
  CloudTransport(this.uid, {http.Client? client})
    : client = client ?? http.Client();
  final String uid;
  final http.Client client;
  Future<Map<String, String>> headers() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid || user.isAnonymous) {
      throw StateError('Sign in with your teacher account.');
    }
    return {
      'Authorization': 'Bearer ${await user.getIdToken()}',
      'Content-Type': 'application/json',
    };
  }

  Uri uri(String path) =>
      Uri.parse('${AppEnvironment.current.backendUrl}$path');
  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final h = await headers();
    final response =
        await (body == null
                ? client.get(uri(path), headers: h)
                : client.post(uri(path), headers: h, body: jsonEncode(body)))
            .timeout(const Duration(seconds: 120));
    check(response.statusCode);
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  static void check(int code) {
    if (code >= 200 && code < 300) return;
    throw StateError(switch (code) {
      401 => 'Sign in again. Your local copy is preserved.',
      409 =>
        'Another device saved newer work. Reload to recover; your local copy is preserved.',
      413 =>
        'This file or workspace is too large. Your existing records are unchanged.',
      _ =>
        'Online save or download failed ($code). Your local copy is preserved. Retry.',
    });
  }
}
