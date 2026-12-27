// Compile-only Firebase options for GitHub Actions.
// This file contains placeholder values, not live project credentials.
// CI copies it to lib/firebase_options.dart only when a developer-generated
// local configuration is absent. Never use it to run the application.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'CI_ONLY_NOT_A_REAL_KEY',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'vetaware-ai-a4',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'CI_ONLY_NOT_A_REAL_KEY',
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'vetaware-ai-a4',
  );
}
