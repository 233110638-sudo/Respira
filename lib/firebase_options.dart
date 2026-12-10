// Configuración de Firebase para el proyecto respira-ed56d.
// Datos tomados de la app web registrada en la consola de Firebase.
// Para Android o iOS se puede regenerar con:
//   flutterfire configure --project=respira-ed56d
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError(
      'Firebase solo está configurado para web. '
      'Ejecuta flutterfire configure para agregar otras plataformas.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA0tJFLQsjY6ytzxeZ6xKregy8mro-JCoY',
    appId: '1:757661748138:web:f41df1ec0ac15b49e4b9d3',
    messagingSenderId: '757661748138',
    projectId: 'respira-ed56d',
    authDomain: 'respira-ed56d.firebaseapp.com',
    storageBucket: 'respira-ed56d.firebasestorage.app',
    measurementId: 'G-BTW4SJ6PM6',
  );
}
