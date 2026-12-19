import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../data/auth_repository.dart';
import '../data/image_storage.dart';
import '../data/post.dart';
import '../data/posts_repository.dart';
import '../widgets/post_card.dart';
import 'post_form_screen.dart';

/// Список записів, що оновлюється з Firestore в реальному часі.
class PostsScreen extends StatelessWidget {
  const PostsScreen({
    super.key,
    required this.user,
    required this.auth,
    required this.posts,
    required this.images,
  });

  final User user;
  final AuthRepository auth;
  final PostsRepository posts;
  final ImageStorage images;

  void _openForm(BuildContext context, [Post? post]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PostFormScreen(
          user: user,
          posts: posts,
          images: images,
          post: post,
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, Post post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити запис?'),
        content: Text('«${post.title}» буде видалено разом із фото.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await posts.deletePost(post.id);
      if (post.imagePath != null) await images.delete(post.imagePath!);
      messenger.showSnackBar(
        SnackBar(content: Text('Запис «${post.title}» видалено')),
      );
    } on FirebaseException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(firebaseMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Записи'),
            Text(
              user.email ?? '',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Вийти',
            onPressed: auth.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Post>>(
        stream: posts.watchPosts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _Message(
              icon: Icons.error_outline,
              text: 'Не вдалося завантажити записи.\n'
                  '${firebaseMessage(snapshot.error!)}',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!.docs.map((doc) => doc.data()).toList();
          if (items.isEmpty) {
            return const _Message(
              icon: Icons.note_add_outlined,
              text: 'Записів ще немає.\nНатисніть «Новий запис».',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final post = items[index];
              final mine = post.ownerId == user.uid;
              return PostCard(
                post: post,
                mine: mine,
                onEdit: mine ? () => _openForm(context, post) : null,
                onDelete: mine ? () => _delete(context, post) : null,
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Новий запис'),
      ),
    );
  }
}

/// Текст помилки Firebase для користувача.
String firebaseMessage(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' || 'unauthorized' =>
        'Немає прав: змінювати запис може лише його автор.',
      'unavailable' => 'Сервер недоступний. Перевірте інтернет.',
      _ => 'Помилка Firebase (${error.code}).',
    };
  }
  return 'Невідома помилка: $error';
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
