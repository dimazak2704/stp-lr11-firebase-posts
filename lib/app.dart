import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';

import 'data/auth_repository.dart';
import 'data/image_storage.dart';
import 'data/posts_repository.dart';
import 'screens/auth_gate.dart';

class PostsApp extends StatelessWidget {
  const PostsApp({
    super.key,
    this.auth,
    this.posts,
    this.images,
  });

  // Для тестів можна підставити фейкові репозиторії.
  final AuthRepository? auth;
  final PostsRepository? posts;
  final ImageStorage? images;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Записи',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E6B52)),
      ),
      home: AuthGate(
        auth: auth ?? AuthRepository(FirebaseAuth.instance),
        posts: posts ?? PostsRepository(FirebaseFirestore.instance),
        images: images ?? ImageStorage(FirebaseStorage.instance),
      ),
    );
  }
}
