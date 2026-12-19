import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_posts_app/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

void main() {
  test('signUp створює користувача і authStateChanges його видає', () async {
    final auth = MockFirebaseAuth();
    final repo = AuthRepository(auth);
    // Підписуємось до дії: спершу null, потім користувач.
    final states = expectLater(
      repo.authStateChanges().map((u) => u?.email),
      emitsInOrder([null, 'student@example.com']),
    );

    final user = await repo.signUp(' student@example.com ', 'secret1');

    expect(user.email, 'student@example.com');
    await states;
  });

  test('signOut повертає null у authStateChanges', () async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'a', email: 'a@example.com'),
    );
    final repo = AuthRepository(auth);
    final states = expectLater(
      repo.authStateChanges().map((u) => u?.uid),
      emitsInOrder(['a', null]),
    );

    await repo.signOut();

    expect(repo.currentUser, isNull);
    await states;
  });

  test('FirebaseAuthException стає AuthFailure з текстом українською',
      () async {
    final auth = MockFirebaseAuth();
    whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
        .on(auth)
        .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
    final repo = AuthRepository(auth);

    expect(
      () => repo.signIn('a@example.com', 'wrong-pass'),
      throwsA(
        isA<AuthFailure>()
            .having((e) => e.code, 'code', 'invalid-credential')
            .having((e) => e.message, 'message',
                'Неправильний email або пароль.'),
      ),
    );
  });

  test('messageFor знає основні коди і не губить невідомі', () {
    expect(AuthRepository.messageFor('email-already-in-use'),
        'Користувач з таким email уже існує.');
    expect(AuthRepository.messageFor('weak-password'),
        contains('мінімум 6'));
    expect(AuthRepository.messageFor('something-new'),
        contains('something-new'));
  });
}
