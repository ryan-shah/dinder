import 'package:firebase_core/firebase_core.dart';

/// For the local emulators. Their `demo-` project can't reach anything real.
const FirebaseOptions emulatorOptions = FirebaseOptions(
  apiKey: 'demo',
  appId: '1:1:web:1',
  messagingSenderId: '1',
  projectId: 'demo-dinder',
);

/// Which Firebase project to use. Public by design: the security rules do the protecting.
FirebaseOptions get firebaseOptions =>
    throw UnimplementedError('The Firebase project is not connected yet.');
