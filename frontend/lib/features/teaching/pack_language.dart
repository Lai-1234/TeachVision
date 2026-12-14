import 'dart:convert';
import 'cloud_transport.dart';
import 'pack_library.dart';
import 'teaching_models.dart';
import 'teaching_store.dart';
import 'pack_generation.dart';
import 'package:flutter/material.dart';

final _languageCopies = <String, Future<TeachingPack>>{};

Future<TeachingPack> packInLanguage(
  TeachingStore store,
  TeachingPack original,
  String language, {
  PackGenerator? translator,
}) {
  if (translator != null) {
    return _prepareLanguage(store, original, language, translator: translator);
  }
  final key = '${store.scope}:$language:${jsonEncode(original.toJson())}';
  if (_languageCopies.length > 100) _languageCopies.clear();
  return _languageCopies.putIfAbsent(
    key,
    () =>
        _prepareLanguage(store, original, language).catchError((Object error) {
          _languageCopies.remove(key);
          throw error;
        }),
  );
}

class PackTitle extends StatelessWidget {
  const PackTitle({super.key, required this.store, required this.pack});
  final TeachingStore store;
  final TeachingPack pack;
  @override
  Widget build(BuildContext context) => FutureBuilder<TeachingPack>(
    future: packInLanguage(store, pack, store.settings.language),
    builder: (context, value) => Text(
      value.data?.title ?? store.text('Teaching pack', 'Pek pengajaran'),
    ),
  );
}

/// Produces a display copy. Assigned evidence and original snapshots are untouched.
Future<TeachingPack> _prepareLanguage(
  TeachingStore store,
  TeachingPack original,
  String language, {
  PackGenerator? translator,
}) async {
  final ms = language == 'ms';
  if ((original.language == 'Bahasa Melayu') == ms &&
      original.module['editionVersion'] == 3) {
    return original;
  }
  if (original.module['origin'] == 'authored-year6-library' &&
      original.module['editedAt'] == null) {
    final library = await loadYearSixPackLibrary(language: language);
    final source = (library['packs'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((p) => p['code'] == original.module['libraryCode']);
    final edition = authoredYearSixPack(source);
    return TeachingPack.fromJson({
      ...edition.toJson(),
      'id': original.id,
      'ready': original.ready,
      'updatedAt': original.updatedAt.toIso8601String(),
      'module': {...original.module, ...edition.module},
    });
  }
  if ((original.language == 'Bahasa Melayu') == ms) return original;
  final json =
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>;
  final entries = <(List<Object>, String)>[];
  const fields = {
    'title',
    'body',
    'prompt',
    'answer',
    'description',
    'caption',
    'labels',
    'scope',
    'source',
    'preparation',
    'supportGuide',
    'goal',
    'idea',
    'remember',
    'question',
    'steps',
    'explanation',
    'example',
    'teachingNotes',
    'sourceNote',
    'topic',
    'difficulty',
    'supportHint',
    'deliverable',
  };
  void collect(dynamic value, List<Object> path) {
    if (value is Map) {
      for (final key in value.keys) {
        if (fields.contains(key) || value[key] is Map || value[key] is List) {
          // Requests, saved pupil context and prior language editions are never sent.
          if (!['teacherRequest', 'languageEditions'].contains(key)) {
            collect(value[key], [...path, key as String]);
          }
        }
      }
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        collect(value[i], [...path, i]);
      }
    } else if (value is String && value.trim().isNotEmpty) {
      entries.add((path, value));
    }
  }

  // Only teaching content is selected, never the surrounding account/workspace.
  for (final key in [
    'title',
    'topic',
    'difficulty',
    'explanation',
    'example',
    'teachingNotes',
    'questions',
    'followUp',
    'sourceNote',
  ]) {
    collect(json[key], [key]);
  }
  for (final key in [
    'components',
    'reader',
    'supportGuide',
    'preparation',
    'sourceScope',
  ]) {
    collect((json['module'] as Map)[key], ['module', key]);
  }
  final request = {
    'language': ms ? 'ms' : 'en',
    'strings': entries.map((e) => e.$2).toList(),
  };
  Map<String, dynamic> result;
  if (translator != null) {
    result = await translator(request);
  } else {
    final transport = CloudTransport(store.scope);
    try {
      result = await transport.request(
        '/translate-teaching-pack/',
        body: request,
      );
    } finally {
      transport.client.close();
    }
  }
  final translated = List<String>.from(result['strings'] as List);
  if (translated.length != entries.length ||
      translated.any((s) => s.trim().isEmpty)) {
    throw StateError('Incomplete language edition');
  }
  final numbers = RegExp(r'\d+(?:[.,]\d+)*');
  for (var i = 0; i < entries.length; i++) {
    if (jsonEncode(
          numbers.allMatches(entries[i].$2).map((m) => m[0]).toList(),
        ) !=
        jsonEncode(
          numbers.allMatches(translated[i]).map((m) => m[0]).toList(),
        )) {
      throw StateError('Translation changed numerical content');
    }
    dynamic parent = json;
    for (final key in entries[i].$1.take(entries[i].$1.length - 1)) {
      parent = parent[key];
    }
    parent[entries[i].$1.last] = translated[i];
  }
  // Untranslated text baked into old images is replaced by structured models.
  for (final component in (json['module']['components'] as List? ?? [])) {
    component.remove('illustrations');
    component.remove('visualSketch');
  }
  json['language'] = ms ? 'Bahasa Melayu' : 'English';
  return TeachingPack.fromJson(json);
}
