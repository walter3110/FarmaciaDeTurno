// ARCHIVO PROVISORIO.
//
// Este archivo lo reemplaza automáticamente el comando:
//
//     flutterfire configure
//
// (ver README.md, paso "Conectar con Firebase"). Hasta que lo corras, la app
// muestra una pantalla avisando que falta configurar Firebase.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
    'Falta configurar Firebase: corré "flutterfire configure".',
  );
}
