import 'dart:async';
import 'dart:math';

import 'package:dinder/data/fake/demo_options.dart';
import 'package:dinder/data/fake/fake_restaurants.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';

const int _deckSize = 20;
const int _swipesBeforeLeaving = 6;

class FakeLocationRepository implements LocationRepository {
  const FakeLocationRepository(this._options);

  final DemoOptions Function() _options;

  @override
  Future<void> ensureAllowed() async {
    if (_options().locationDenied) throw const LocationDeniedException();
  }
}

class FakeRestaurantRepository implements RestaurantRepository {
  const FakeRestaurantRepository({
    this.delay = const Duration(milliseconds: 900),
  });

  final Duration delay;

  @override
  Future<List<Restaurant>> getCards(
    String sessionId,
    List<String> placeIds,
  ) async {
    await Future<void>.delayed(delay);
    final Map<String, Restaurant> byId = <String, Restaurant>{
      for (final FakePlace p in fakePlaces) p.restaurant.id: p.restaurant,
    };
    return <Restaurant>[for (final String id in placeIds) ?byId[id]];
  }

  @override
  Future<Uri> photoUri(PlacePhoto photo) async =>
      Uri(scheme: 'asset', path: 'assets/demo/${photo.id}.png');
}

/// Sessions in memory, with a simulated partner who swipes on a timer.
class FakeSessionRepository implements SessionRepository {
  FakeSessionRepository(
    this._options, {
    this.joinDelay = const Duration(seconds: 4),
    this.deckDelay = const Duration(seconds: 2),
    this.swipeInterval = const Duration(milliseconds: 2500),
    this.slowSwipeInterval = const Duration(seconds: 12),
    this.hostFixDelay = const Duration(seconds: 6),
  });

  final DemoOptions Function() _options;
  final Duration joinDelay;
  final Duration deckDelay;
  final Duration swipeInterval;
  final Duration slowSwipeInterval;

  /// How long the simulated host takes to change settings that found nothing.
  final Duration hostFixDelay;
  final Random _random = Random();
  final Map<String, _Room> _rooms = <String, _Room>{};

  @override
  Future<String> create({
    required SessionSettings settings,
    String? name,
  }) async {
    final _Room room = _open(
      Session(
        id: _newCode(),
        code: _newCode(),
        role: SessionRole.host,
        settings: settings,
        myName: name,
      ),
    );
    room.timer = Timer(joinDelay, () {
      room.update(
        (Session s) => s.copyWith(partner: const Partner(name: 'Sam')),
      );
      _buildDeck(room);
    });
    return room.session.id;
  }

  @override
  Future<String> join({required String code, String? name}) async {
    final JoinProblem? problem = switch (code) {
      DemoCodes.unknown => JoinProblem.badCode,
      DemoCodes.expired => JoinProblem.expired,
      DemoCodes.full => JoinProblem.full,
      _ => null,
    };
    if (problem != null) throw JoinException(problem);
    final _Room room = _open(
      Session(
        id: _newCode(),
        code: code,
        role: SessionRole.guest,
        settings: const SessionSettings(),
        myName: name,
        partner: const Partner(name: 'Alex'),
      ),
    );
    _buildDeck(room);
    return room.session.id;
  }

  @override
  Stream<Session> watch(String sessionId) {
    final _Room? room = _rooms[sessionId];
    if (room == null) {
      return Stream<Session>.error(const SessionNotFoundException());
    }
    return Stream<Session>.multi((MultiStreamController<Session> out) {
      out.add(room.session);
      final StreamSubscription<Session> sub = room.changes.stream.listen(
        out.add,
        onDone: out.close,
      );
      out.onCancel = sub.cancel;
    });
  }

  @override
  Future<void> updateSettings(
    String sessionId, {
    required SessionSettings settings,
    String? name,
  }) async {
    final _Room room = _room(sessionId);
    room.update(
      (Session s) => s.copyWith(settings: settings, myName: () => name),
    );
    if (room.session.partner != null) _buildDeck(room);
  }

  @override
  Future<void> retryDeck(String sessionId) async =>
      _buildDeck(_room(sessionId));

  @override
  Future<void> swipe(
    String sessionId,
    String placeId, {
    required bool liked,
  }) async {
    final _Room room = _room(sessionId);
    if (room.session.swipes.containsKey(placeId)) return;
    room.update(
      (Session s) => s.copyWith(
        swipes: <String, bool>{...s.swipes, placeId: liked},
        lastSwipedId: () => placeId,
      ),
    );
    _findMatches(room);
  }

  @override
  Future<void> undo(String sessionId) async {
    final _Room room = _room(sessionId);
    if (!room.session.canUndo) return;
    room.update(
      (Session s) => s.copyWith(
        swipes: <String, bool>{...s.swipes}..remove(s.lastSwipedId),
        lastSwipedId: () => null,
      ),
    );
  }

  @override
  Future<void> setFinished(String sessionId, {required bool finished}) async =>
      _room(sessionId).update((Session s) => s.copyWith(finished: finished));

  @override
  Future<void> leave(String sessionId) async =>
      _rooms.remove(sessionId)?.close();

  void dispose() {
    for (final _Room room in _rooms.values) {
      room.close();
    }
    _rooms.clear();
  }

  _Room _open(Session session) => _rooms[session.id] = _Room(session);

  _Room _room(String id) =>
      _rooms[id] ?? (throw const SessionNotFoundException());

  /// Leaves out 0, 1, I, L and O, which are easy to misread.
  String _newCode() {
    const String alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    return String.fromCharCodes(<int>[
      for (int i = 0; i < sessionCodeLength; i++)
        alphabet.codeUnitAt(_random.nextInt(alphabet.length)),
    ]);
  }

  void _buildDeck(_Room room, {bool hostFixedIt = false}) {
    room.timer?.cancel();
    room.partnerSwipes.clear();
    room.update(
      (Session s) => s.copyWith(
        phase: SessionPhase.building,
        placeIds: const <String>[],
        swipes: const <String, bool>{},
        lastSwipedId: () => null,
        matchIds: const <String>[],
        finished: false,
        problem: () => null,
      ),
    );
    room.timer = Timer(deckDelay, () {
      if (_options().rateLimited) {
        room.update(
          (Session s) => s.copyWith(
            phase: SessionPhase.failed,
            problem: () => LoadProblem.dailyLimit,
          ),
        );
        return;
      }
      final List<String> ids = _options().noPlaces && !hostFixedIt
          ? const <String>[]
          : <String>[
              for (final FakePlace p in fakePlaces)
                if (_fits(p, room.session.settings)) p.restaurant.id,
            ].take(_deckSize).toList();
      room.update(
        (Session s) => s.copyWith(
          phase: ids.isEmpty ? SessionPhase.noPlaces : SessionPhase.ready,
          placeIds: ids,
        ),
      );
      if (ids.isNotEmpty) {
        room.timer = Timer.periodic(
          _options().partner == PartnerStyle.slow
              ? slowSwipeInterval
              : swipeInterval,
          (_) => _partnerSwipes(room),
        );
      } else if (room.session.role == SessionRole.guest) {
        room.timer = Timer(
          hostFixDelay,
          () => _buildDeck(room, hostFixedIt: true),
        );
      }
    });
  }

  bool _fits(FakePlace p, SessionSettings s) =>
      (p.restaurant.distanceMiles ?? 0) <= s.radiusMiles &&
      (s.cuisines.isEmpty || s.cuisines.contains(p.restaurant.cuisine)) &&
      (s.priceLevels.isEmpty ||
          s.priceLevels.contains(p.restaurant.priceLevel)) &&
      (!s.openNow || p.open);

  void _partnerSwipes(_Room room) {
    final DemoOptions options = _options();
    if (options.offline) return;
    final List<String> deck = room.session.placeIds;
    final String id = deck[room.partnerSwipes.length];
    room.partnerSwipes[id] =
        options.partner != PartnerStyle.likesNothing &&
        fakePlaces
            .firstWhere((FakePlace p) => p.restaurant.id == id)
            .partnerLikes;
    _findMatches(room);

    final bool leaves =
        options.partner == PartnerStyle.leavesPartway &&
        room.partnerSwipes.length == _swipesBeforeLeaving;
    final bool finishes = room.partnerSwipes.length == deck.length;
    if (!leaves && !finishes) return;
    room.timer?.cancel();
    room.update(
      (Session s) => s.copyWith(
        partner: s.partner!.copyWith(finished: finishes, left: leaves),
      ),
    );
  }

  /// Nothing syncs while offline. The next swipe by either person catches up.
  void _findMatches(_Room room) {
    if (_options().offline) return;
    final Session s = room.session;
    final List<String> fresh = <String>[
      for (final String id in s.placeIds)
        if (s.swipes[id] == true &&
            room.partnerSwipes[id] == true &&
            !s.matchIds.contains(id))
          id,
    ];
    if (fresh.isEmpty) return;
    room.update(
      (Session s) => s.copyWith(matchIds: <String>[...s.matchIds, ...fresh]),
    );
  }
}

class _Room {
  _Room(this.session);

  Session session;
  final StreamController<Session> changes =
      StreamController<Session>.broadcast();
  final Map<String, bool> partnerSwipes = <String, bool>{};
  Timer? timer;

  void update(Session Function(Session) change) {
    session = change(session);
    changes.add(session);
  }

  void close() {
    timer?.cancel();
    changes.close();
  }
}
