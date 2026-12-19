import 'package:cloud_firestore/cloud_firestore.dart';

/// Запис у колекції posts.
class Post {
  const Post({
    required this.id,
    required this.title,
    required this.text,
    required this.ownerId,
    required this.ownerEmail,
    this.imageUrl,
    this.imagePath,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String text;
  final String ownerId;
  final String ownerEmail;
  final String? imageUrl; // downloadURL з Storage
  final String? imagePath; // шлях у Storage, щоб видалити файл
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Post.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, [
    SnapshotOptions? options,
  ]) {
    final data = doc.data()!;
    return Post(
      id: doc.id,
      title: data['title'] as String? ?? '',
      text: data['text'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      ownerEmail: data['ownerEmail'] as String? ?? '',
      imageUrl: data['imageUrl'] as String?,
      imagePath: data['imagePath'] as String?,
      // Поки сервер не поставив час, serverTimestamp() читається як null.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
