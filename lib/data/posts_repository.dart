import 'package:cloud_firestore/cloud_firestore.dart';

import 'post.dart';

/// CRUD для колекції posts у Cloud Firestore.
class PostsRepository {
  PostsRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  /// Нові записи зверху. Firestore сам надсилає зміни в цей потік.
  Stream<QuerySnapshot<Post>> watchPosts() => _posts
      .orderBy('createdAt', descending: true)
      .withConverter<Post>(
        fromFirestore: Post.fromFirestore,
        toFirestore: (post, _) => throw UnsupportedError('read only'),
      )
      .snapshots();

  /// Новий документ. ownerId береться з входу, а не з форми.
  Future<String> addPost({
    required String ownerId,
    required String ownerEmail,
    required String title,
    required String text,
    String? imageUrl,
    String? imagePath,
  }) async {
    final doc = await _posts.add({
      'title': title.trim(),
      'text': text.trim(),
      'ownerId': ownerId,
      'ownerEmail': ownerEmail,
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Змінює лише текстові поля й фото; ownerId не чіпаємо.
  Future<void> updatePost(
    String id, {
    required String title,
    required String text,
    String? imageUrl,
    String? imagePath,
  }) {
    return _posts.doc(id).update({
      'title': title.trim(),
      'text': text.trim(),
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePost(String id) => _posts.doc(id).delete();
}
