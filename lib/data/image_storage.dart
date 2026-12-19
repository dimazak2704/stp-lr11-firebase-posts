import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

/// Завантажене фото: посилання для показу і шлях для видалення.
class UploadedImage {
  const UploadedImage({required this.url, required this.path});

  final String url;
  final String path;
}

/// Робота з фото записів у Firebase Storage.
class ImageStorage {
  ImageStorage(this._storage);

  final FirebaseStorage _storage;

  /// Починає завантаження у `users/{uid}/posts/`.
  /// UploadTask одночасно і Future, і джерело snapshotEvents.
  UploadTask upload(File file, {required String uid}) {
    final name = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref('users/$uid/posts/$name');
    return ref.putFile(
      file,
      SettableMetadata(contentType: 'image/jpeg'),
    );
  }

  /// Після успішного завантаження отримуємо downloadURL.
  Future<UploadedImage> finish(UploadTask task) async {
    final snapshot = await task;
    final url = await snapshot.ref.getDownloadURL();
    return UploadedImage(url: url, path: snapshot.ref.fullPath);
  }

  /// Видаляє старе фото. Якщо файлу вже немає, це не помилка.
  Future<void> delete(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }
}

/// Частка завантаженого від 0 до 1.
double uploadProgress(TaskSnapshot snapshot) {
  if (snapshot.totalBytes <= 0) return 0;
  return snapshot.bytesTransferred / snapshot.totalBytes;
}
