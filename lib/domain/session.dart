import 'package:flutter/foundation.dart';

const int maxNameLength = 20;
const int sessionCodeLength = 6;
const int minRadiusMiles = 1;
const int maxRadiusMiles = 15;

const List<String> cuisineChoices = <String>[
  'Noodles',
  'Pizza',
  'Mexican',
  'Indian',
  'Sushi',
  'Burgers',
  'Thai',
  'Vegetarian',
];

/// What the host asked for. An empty set means anything goes.
@immutable
class SessionSettings {
  const SessionSettings({
    this.typedPlace,
    this.radiusMiles = 2,
    this.cuisines = const <String>{},
    this.priceLevels = const <int>{},
    this.openNow = true,
  });

  /// Null means the host's current location.
  final String? typedPlace;
  final int radiusMiles;
  final Set<String> cuisines;
  final Set<int> priceLevels;
  final bool openNow;
}

enum SessionRole { host, guest }

enum SessionPhase {
  /// The host is waiting for a guest.
  waiting,

  /// Both are in and the places are being found.
  building,

  /// There is a deck to swipe.
  ready,

  /// No place fits the settings.
  noPlaces,

  /// The places couldn't be found. [Session.problem] says why.
  failed,
}

/// Why places couldn't be loaded.
enum LoadProblem {
  /// Google won't answer any more today.
  dailyLimit,

  /// Google is refusing calls for the moment.
  busy,

  /// Anything else, such as no connection.
  unavailable,
}

@immutable
class Partner {
  const Partner({this.name, this.finished = false, this.left = false});

  final String? name;
  final bool finished;

  /// Tapped "Leave session". Closing the app or losing signal doesn't count.
  final bool left;

  Partner copyWith({bool? finished, bool? left}) => Partner(
    name: name,
    finished: finished ?? this.finished,
    left: left ?? this.left,
  );
}

/// A session as one member sees it. A partner's swipes are never included.
@immutable
class Session {
  const Session({
    required this.id,
    required this.code,
    required this.role,
    required this.settings,
    this.myName,
    this.partner,
    this.phase = SessionPhase.waiting,
    this.placeIds = const <String>[],
    this.swipes = const <String, bool>{},
    this.lastSwipedId,
    this.matchIds = const <String>[],
    this.finished = false,
    this.problem,
  });

  final String id;
  final String code;
  final SessionRole role;
  final SessionSettings settings;
  final String? myName;
  final Partner? partner;
  final SessionPhase phase;

  /// The deck, in the same order for both people.
  final List<String> placeIds;

  /// My swipes: place ID to liked.
  final Map<String, bool> swipes;

  /// The swipe that undo would take back.
  final String? lastSwipedId;

  /// Oldest first.
  final List<String> matchIds;

  /// I tapped Done or reached the end of the deck.
  final bool finished;

  /// Set when [phase] is [SessionPhase.failed].
  final LoadProblem? problem;

  String get partnerName => partner?.name ?? 'Them';

  int get placesLeft => _unswiped.length;

  Iterable<String> get _unswiped =>
      placeIds.where((String id) => !swipes.containsKey(id));

  String? get currentPlaceId => _unswiped.firstOrNull;

  String? get nextPlaceId => _unswiped.skip(1).firstOrNull;

  /// Only the last swipe can be undone, and not once it has made a match.
  bool get canUndo => lastSwipedId != null && !matchIds.contains(lastSwipedId);

  /// They left before finishing, so there can be no new matches.
  bool get partnerLeftEarly =>
      partner != null && partner!.left && !partner!.finished;

  Session copyWith({
    SessionSettings? settings,
    String? Function()? myName,
    Partner? partner,
    SessionPhase? phase,
    List<String>? placeIds,
    Map<String, bool>? swipes,
    String? Function()? lastSwipedId,
    List<String>? matchIds,
    bool? finished,
    LoadProblem? Function()? problem,
  }) => Session(
    id: id,
    code: code,
    role: role,
    settings: settings ?? this.settings,
    myName: myName == null ? this.myName : myName(),
    partner: partner ?? this.partner,
    phase: phase ?? this.phase,
    placeIds: placeIds ?? this.placeIds,
    swipes: swipes ?? this.swipes,
    lastSwipedId: lastSwipedId == null ? this.lastSwipedId : lastSwipedId(),
    matchIds: matchIds ?? this.matchIds,
    finished: finished ?? this.finished,
    problem: problem == null ? this.problem : problem(),
  );
}

/// Trims a typed name and caps its length. Blank becomes null.
String? cleanName(String typed) {
  final String trimmed = typed.trim();
  if (trimmed.isEmpty) return null;
  return String.fromCharCodes(trimmed.runes.take(maxNameLength)).trim();
}
