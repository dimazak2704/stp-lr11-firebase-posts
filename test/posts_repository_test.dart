import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_posts_app/data/posts_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late PostsRepository repo;

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = PostsRepository(db);
  });

  test('addPost записує ownerId, обрізає пробіли і ставить час', () async {
    final id = await repo.addPost(
      ownerId: 'uid-a',
      ownerEmail: 'a@example.com',
      title: '  Перший запис ',
      text: 'Текст',
      imageUrl: 'http://x/1.jpg',
      imagePath: 'users/uid-a/posts/1.jpg',
    );

    final data = (await db.collection('posts').doc(id).get()).data()!;
    expect(data['ownerId'], 'uid-a');
    expect(data['title'], 'Перший запис');
    expect(data['imagePath'], 'users/uid-a/posts/1.jpg');
    expect(data['createdAt'], isNotNull);
  });

  test('watchPosts віддає нові записи першими і реагує на зміни', () async {
    final stream = repo.watchPosts();
    await repo.addPost(
        ownerId: 'a', ownerEmail: 'a@x', title: 'Старий', text: '');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final id = await repo.addPost(
        ownerId: 'b', ownerEmail: 'b@x', title: 'Новий', text: '');

    var titles = (await stream.first).docs.map((d) => d.data().title);
    expect(titles, ['Новий', 'Старий']);

    await repo.updatePost(id, title: 'Новий (змінено)', text: 'ок');
    titles = (await stream.first).docs.map((d) => d.data().title);
    expect(titles.first, 'Новий (змінено)');

    await repo.deletePost(id);
    titles = (await stream.first).docs.map((d) => d.data().title);
    expect(titles, ['Старий']);
  });

  test('updatePost не змінює ownerId', () async {
    final id = await repo.addPost(
        ownerId: 'uid-a', ownerEmail: 'a@x', title: 'A', text: '');

    await repo.updatePost(id, title: 'B', text: 'C');

    final data = (await db.collection('posts').doc(id).get()).data()!;
    expect(data['ownerId'], 'uid-a');
    expect(data['title'], 'B');
  });
}
