import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Solo web. En Android se lee de android/app/google-services.json. Estos
/// datos no son secretos: acaban dentro de la propia web.
class DefaultFirebaseOptions {
  static FirebaseOptions? get currentPlatform => kIsWeb ? web : null;

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyDMrknNNJn8I1Fs8oaDu29DYj-HWcquxDE',
    authDomain: 'lifter-63e9e.firebaseapp.com',
    projectId: 'lifter-63e9e',
    storageBucket: 'lifter-63e9e.firebasestorage.app',
    messagingSenderId: '606937997717',
    appId: '1:606937997717:web:8c4a247acff7889815569c',
  );
}
