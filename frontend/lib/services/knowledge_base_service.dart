import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/knowledge_base_article.dart';

class KnowledgeBaseService {
  final _col = FirebaseFirestore.instance.collection('knowledge_base');

  Stream<List<KnowledgeBaseArticle>> watchArticles({String? topic}) {
    Query<Map<String, dynamic>> query = _col.orderBy('topic');
    if (topic != null && topic.isNotEmpty) {
      query = query.where('topic', isEqualTo: topic);
    }
    return query.snapshots().map(
          (snap) => snap.docs
              .map((d) => KnowledgeBaseArticle.fromSnapshot(d))
              .toList(),
        );
  }

  Future<List<KnowledgeBaseArticle>> search(String keyword) async {
    final snap = await _col.get();
    final lower = keyword.toLowerCase();
    return snap.docs
        .map((d) => KnowledgeBaseArticle.fromSnapshot(d))
        .where(
          (a) =>
              a.title.toLowerCase().contains(lower) ||
              a.topic.toLowerCase().contains(lower) ||
              a.body.toLowerCase().contains(lower),
        )
        .toList();
  }
}
