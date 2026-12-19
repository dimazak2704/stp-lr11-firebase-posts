import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../data/auth_repository.dart';
import '../data/image_storage.dart';
import '../data/posts_repository.dart';
import 'posts_screen.dart';
import 'sign_in_screen.dart';

/// Показує вхід або список записів залежно від стану автентифікації.
class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.auth,
    required this.posts,
    required this.images,
  });

  final AuthRepository auth;
  final PostsRepository posts;
  final ImageStorage images;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) return SignInScreen(auth: auth);
        return PostsScreen(
          user: user,
          auth: auth,
          posts: posts,
          images: images,
        );
      },
    );
  }
}
