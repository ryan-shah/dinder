import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dinder/app_config.dart';
import 'package:dinder/data/live/firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Call once before the app starts, unless it runs as a demo.
Future<void> setUpFirebase() async {
  await Firebase.initializeApp(
    options: emulatorHost.isEmpty ? firebaseOptions : emulatorOptions,
  );
  if (emulatorHost.isEmpty) return;
  await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
  FirebaseFunctions.instance.useFunctionsEmulator(emulatorHost, 5001);
}
