import 'package:cloud_firestore/cloud_firestore.dart';

class KnowledgeBaseArticle {
  const KnowledgeBaseArticle({
    this.id,
    required this.topic,
    required this.title,
    required this.eyebrow,
    required this.body,
    required this.realWorldContext,
    this.yearLevel = 6,
    this.iconName = 'school',
  });

  final String? id;
  final String topic;
  final String title;
  final String eyebrow;
  final String body;
  final String realWorldContext;
  final int yearLevel;
  final String iconName;

  factory KnowledgeBaseArticle.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    return KnowledgeBaseArticle(
      id: snapshot.id,
      topic: data['topic'] as String? ?? '',
      title: data['title'] as String? ?? '',
      eyebrow: data['eyebrow'] as String? ?? '',
      body: data['body'] as String? ?? '',
      realWorldContext: data['realWorldContext'] as String? ?? '',
      yearLevel: data['yearLevel'] as int? ?? 6,
      iconName: data['iconName'] as String? ?? 'school',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'topic': topic,
        'title': title,
        'eyebrow': eyebrow,
        'body': body,
        'realWorldContext': realWorldContext,
        'yearLevel': yearLevel,
        'iconName': iconName,
      };
}
