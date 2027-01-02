import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';

enum JoinProblem { badCode, expired, full }

class JoinException implements Exception {
  const JoinException(this.problem);
  final JoinProblem problem;
}

/// The session isn't open on this device, for example after a page refresh.
class SessionNotFoundException implements Exception {
  const SessionNotFoundException();
}

class LocationDeniedException implements Exception {
  const LocationDeniedException();
}

/// Google doesn't know the place the host typed.
class PlaceNotFoundException implements Exception {
  const PlaceNotFoundException();
}

/// The backend or Google couldn't do what was asked.
class LoadException implements Exception {
  const LoadException(this.problem);
  final LoadProblem problem;
}

abstract interface class SessionRepository {
  /// Returns the new session's ID. This and [updateSettings] throw [PlaceNotFoundException],
  /// [LocationDeniedException] or [LoadException].
  Future<String> create({required SessionSettings settings, String? name});

  /// Returns the session's ID, or throws [JoinException] or [LoadException].
  Future<String> join({required String code, String? name});

  /// The current state, then every change. Fails with [SessionNotFoundException].
  Stream<Session> watch(String sessionId);

  /// Host only. If the guest is already in, this starts a new deck.
  Future<void> updateSettings(
    String sessionId, {
    required SessionSettings settings,
    String? name,
  });

  /// Builds the deck again after [SessionPhase.failed].
  Future<void> retryDeck(String sessionId);

  Future<void> swipe(String sessionId, String placeId, {required bool liked});

  /// Takes back the last swipe if [Session.canUndo] allows it.
  Future<void> undo(String sessionId);

  Future<void> setFinished(String sessionId, {required bool finished});

  Future<void> leave(String sessionId);
}

abstract interface class RestaurantRepository {
  /// Fresh details for the session's deck. They may not be stored. Places that have closed since
  /// are left out. Throws [LoadException].
  Future<List<Restaurant>> getCards(String sessionId, List<String> placeIds);

  /// Where to load a photo from. Live calls are billed, so ask only for photos being shown.
  Future<Uri> photoUri(PlacePhoto photo);
}

abstract interface class LocationRepository {
  /// Asks for permission if needed. Throws [LocationDeniedException].
  Future<void> ensureAllowed();
}
