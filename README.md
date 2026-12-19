# Записи з фото (Flutter + Firebase)

Лабораторна робота 11 з дисципліни «Сучасні технології проєктування».
Застосунок для Android: реєстрація й вхід через Firebase Authentication,
спільна стрічка записів у Cloud Firestore, фото до записів у Cloud Storage.

## Що вміє

- Реєстрація і вхід за email і паролем; стан входу відстежує `authStateChanges()`.
- Колекція `posts`: створення, читання в реальному часі (`StreamBuilder`),
  редагування й видалення. Змінювати й видаляти можна лише свої записи.
- Фото завантажується через `putFile()` з індикатором прогресу,
  а в документ записується `downloadURL`.
- Security Rules для Firestore (`firestore.rules`) і Storage (`storage.rules`).

## Firebase

| Сервіс | Де працює |
|---|---|
| Authentication (Email/Password) | проєкт `zakushniak-lr11`, тариф Spark |
| Cloud Firestore | проєкт `zakushniak-lr11`, регіон `eur3` |
| Cloud Storage | **локальний Firebase Emulator Suite** |

Cloud Storage для нових проєктів доступний лише на тарифі Blaze
(потрібна платіжна картка і передоплата), тому фото зберігаються
в емуляторі Storage на комп'ютері розробника. Код (`putFile`,
`snapshotEvents`, `getDownloadURL`) той самий, що й для хмари:
щоб перейти на справжній Storage, досить прибрати виклик
`useStorageEmulator` у `lib/main.dart`.

`lib/firebase_options.dart` містить публічну конфігурацію клієнта
(apiKey Firebase — це ідентифікатор проєкту, а не секрет; доступ до даних
обмежують Security Rules).

## Запуск

1. Flutter 3.50+, Android-емулятор.
2. Firebase CLI і JDK 25+ (вимога Emulator Suite):

   ```bash
   npm install -g firebase-tools
   firebase emulators:start --only storage
   ```

3. В іншому терміналі:

   ```bash
   flutter pub get
   flutter run -d emulator-5554
   ```

   Емулятор Android звертається до Mac за адресою `10.0.2.2`.
   Для фізичного пристрою передайте IP комп'ютера:
   `--dart-define=STORAGE_EMULATOR_HOST=192.168.x.x`.

## Правила безпеки

Опубліковано в консолі Firebase (Firestore → Rules), копія у `firestore.rules`.
Перевірка справжніми запитами від двох користувачів:

```bash
EMAIL_A=... PASSWORD_A=... EMAIL_B=... PASSWORD_B=... python3 tool/check_rules.py
```

## Тести

```bash
dart analyze
flutter test
```

Модульні тести використовують `fake_cloud_firestore`, `firebase_auth_mocks`
і `mocktail`, тож мережа й Firebase для них не потрібні.

## Структура

```
lib/
  main.dart                 ініціалізація Firebase і емулятора Storage
  app.dart                  MaterialApp, залежності
  firebase_options.dart     конфігурація проєкту
  data/auth_repository.dart вхід, реєстрація, вихід, помилки
  data/posts_repository.dart CRUD колекції posts
  data/image_storage.dart   завантаження фото у Storage
  data/post.dart            модель документа
  screens/                  вхід, список, форма
  widgets/post_card.dart    картка запису
```
