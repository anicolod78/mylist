// Configurazione Firebase del progetto "mylist-3da01".
//
// Scritta a mano dai valori di google-services.json (equivale all'output di
// `flutterfire configure` per Android). Le chiavi qui sono chiavi CLIENT
// pubbliche: sono pensate per stare dentro l'app.
//
// Per abilitare anche il Web: registra un'app Web su Firebase e sostituisci il
// blocco `web` con i valori forniti dalla console.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'Piattaforma ${defaultTargetPlatform.name} non configurata su Firebase.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDHhhOG1M7EuvakgdC7sH_rT1XYJirG2ww',
    appId: '1:895845438360:android:025d44b886d8fc29df11ed',
    messagingSenderId: '895845438360',
    projectId: 'mylist-3da01',
    storageBucket: 'mylist-3da01.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBrEV3WMQlIL9Ka4DeLyXWv-Dj5OsN19kw',
    appId: '1:895845438360:web:360e49126481150edf11ed',
    messagingSenderId: '895845438360',
    projectId: 'mylist-3da01',
    authDomain: 'mylist-3da01.firebaseapp.com',
    storageBucket: 'mylist-3da01.firebasestorage.app',
  );
}
