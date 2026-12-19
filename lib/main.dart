import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'firebase_options.dart';

/// Адреса Mac з емулятора Android, де працює Firebase Storage Emulator.
const storageEmulatorHost = String.fromEnvironment(
  'STORAGE_EMULATOR_HOST',
  defaultValue: '10.0.2.2',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Без initializeApp жоден сервіс Firebase не знає, до якого проєкту
  // звертатися, і кидає [core/no-app].
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Cloud Storage на тарифі Spark недоступний, тому фото йдуть
  // у локальний емулятор Storage. Auth і Firestore — справжні, у хмарі.
  await FirebaseStorage.instance.useStorageEmulator(
    storageEmulatorHost,
    9199,
  );
  runApp(const PostsApp());
}
