import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_posts_app/app.dart';
import 'package:firebase_posts_app/data/auth_repository.dart';
import 'package:firebase_posts_app/data/image_storage.dart';
import 'package:firebase_posts_app/data/posts_repository.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _Storage extends Mock implements FirebaseStorage {}

void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    final posts = PostsRepository(db);
    await posts.addPost(
        ownerId: 'uid-a', ownerEmail: 'a@example.com',
        title: 'Запис користувача A', text: 'Текст A');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await posts.addPost(
        ownerId: 'uid-b', ownerEmail: 'b@example.com',
        title: 'Запис користувача B', text: 'Текст B');
  });

  Widget app(MockFirebaseAuth auth) => PostsApp(
        auth: AuthRepository(auth),
        posts: PostsRepository(db),
        images: ImageStorage(_Storage()),
      );

  testWidgets('без входу показується екран входу', (tester) async {
    await tester.pumpWidget(app(MockFirebaseAuth()));
    await tester.pumpAndSettle();

    expect(find.text('Записи з фото'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
  });

  testWidgets('реєстрація перевіряє, що паролі збігаються', (tester) async {
    await tester.pumpWidget(app(MockFirebaseAuth()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Реєстрація'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('email')), 'new@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'secret1');
    await tester.enterText(find.byKey(const Key('repeat')), 'secret2');
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();

    expect(find.text('Паролі не збігаються'), findsOneWidget);
  });

  testWidgets('після входу список з Firestore, кнопки лише на своєму',
      (tester) async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid-a', email: 'a@example.com'),
    );
    await tester.pumpWidget(app(auth));
    await tester.pumpAndSettle();

    expect(find.text('Запис користувача A'), findsOneWidget);
    expect(find.text('Запис користувача B'), findsOneWidget);
    expect(find.text('b@example.com · щойно'), findsNothing);
    // Редагувати й видаляти можна лише свій запис.
    expect(find.byTooltip('Редагувати'), findsOneWidget);
    expect(find.byTooltip('Видалити'), findsOneWidget);
  });

  testWidgets('новий документ з’являється без ручного оновлення',
      (tester) async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'uid-b', email: 'b@example.com'),
    );
    await tester.pumpWidget(app(auth));
    await tester.pumpAndSettle();

    await PostsRepository(db).addPost(
        ownerId: 'uid-a', ownerEmail: 'a@example.com',
        title: 'Щойно доданий', text: '');
    await tester.pumpAndSettle();

    expect(find.text('Щойно доданий'), findsOneWidget);
  });
}
