import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/session.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Signs in when needed and calls Cloud Functions, turning their errors into the app's own.
class LiveApi {
  LiveApi(this._auth, this._functions);

  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;
  Future<String>? _signingIn;

  /// This device's anonymous user. Firebase keeps it between visits.
  Future<String> uid() async {
    // On the web, the saved user arrives with the first event.
    final User? saved =
        _auth.currentUser ?? await _auth.authStateChanges().first;
    if (saved != null) return saved.uid;
    try {
      return await (_signingIn ??= _auth.signInAnonymously().then(
        (UserCredential c) => c.user!.uid,
      ));
    } finally {
      _signingIn = null;
    }
  }

  Future<Map<String, dynamic>> call(
    String name,
    Map<String, Object?> input,
  ) async {
    try {
      await uid();
      final HttpsCallableResult<dynamic> result = await _functions
          .httpsCallable(
            name,
            options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
          )
          .call<dynamic>(input);
      return plainMap(result.data);
    } on FirebaseFunctionsException catch (e) {
      final Object? details = e.details;
      throw errorFor(details is Map ? details['reason'] : null);
    } on FirebaseException {
      throw const LoadException(LoadProblem.unavailable);
    }
  }
}

/// Android and the web hand back maps of different types.
Map<String, dynamic> plainMap(Object? data) =>
    Map<String, dynamic>.from(data! as Map<Object?, Object?>);

Exception errorFor(Object? reason) => switch (reason) {
  'badCode' => const JoinException(JoinProblem.badCode),
  'expired' => const JoinException(JoinProblem.expired),
  'full' => const JoinException(JoinProblem.full),
  'noSession' => const SessionNotFoundException(),
  'placeNotFound' => const PlaceNotFoundException(),
  _ => LoadException(problemFor(reason)),
};

LoadProblem problemFor(Object? reason) => switch (reason) {
  'dailyLimit' => LoadProblem.dailyLimit,
  'busy' => LoadProblem.busy,
  _ => LoadProblem.unavailable,
};
