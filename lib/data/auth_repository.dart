import 'package:firebase_auth/firebase_auth.dart';

/// Помилка входу чи реєстрації з текстом для користувача.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AuthFailure($code): $message';
}

/// Обгортка над FirebaseAuth: екрани не знають про Firebase напряму.
class AuthRepository {
  AuthRepository(this._auth);

  final FirebaseAuth _auth;

  /// Видає користувача після входу і null після виходу.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<User> signUp(String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential.user!;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e.code), code: e.code);
    }
  }

  Future<User> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential.user!;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e.code), code: e.code);
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Переклад кодів FirebaseAuthException на зрозумілі повідомлення.
  static String messageFor(String code) => switch (code) {
    'invalid-email' => 'Неправильний формат email.',
    'email-already-in-use' => 'Користувач з таким email уже існує.',
    'weak-password' => 'Пароль занадто простий: мінімум 6 символів.',
    // Новий Firebase не каже, що саме не так: email чи пароль.
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Неправильний email або пароль.',
    'user-disabled' => 'Цей обліковий запис заблоковано.',
    'too-many-requests' => 'Забагато спроб. Спробуйте пізніше.',
    'network-request-failed' => 'Немає з’єднання з інтернетом.',
    _ => 'Не вдалося виконати вхід ($code).',
  };
}
