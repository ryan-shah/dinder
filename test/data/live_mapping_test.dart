import 'package:dinder/data/live/live_api.dart';
import 'package:dinder/data/live/live_restaurant_repository.dart';
import 'package:dinder/data/live/live_session_repository.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:flutter_test/flutter_test.dart';

Session _read({
  String me = 'host',
  Map<String, Object?> doc = const <String, Object?>{},
  Map<String, Object?> partner = const <String, Object?>{},
  String? lastSwipedId,
}) => sessionFrom(
  id: 's',
  me: me,
  doc: <String, dynamic>{
    'code': 'FGW7KM',
    'hostUid': 'host',
    'guestUid': 'guest',
    'status': 'ready',
    'problem': null,
    'deck': 2,
    'placeIds': <Object?>['a', 'b'],
    'settings': <Object?, Object?>{
      'typedPlace': null,
      'radiusMiles': 3,
      'cuisines': <Object?>['Thai'],
      'priceLevels': <Object?>[1],
      'openNow': true,
    },
    ...doc,
  },
  members: <String, Map<String, dynamic>>{
    'host': <String, dynamic>{'name': 'Alex', 'finishedDeck': 2},
    'guest': <String, dynamic>{'name': 'Sam', 'finishedDeck': 1, ...partner},
  },
  swipes: <Map<String, dynamic>>[
    <String, dynamic>{'deck': 1, 'placeId': 'b', 'liked': true},
    <String, dynamic>{'deck': 2, 'placeId': 'a', 'liked': false},
  ],
  matches: <Map<String, dynamic>>[
    <String, dynamic>{'deck': 1, 'placeId': 'a'},
    <String, dynamic>{'deck': 2, 'placeId': 'b'},
  ],
  lastSwipedId: lastSwipedId,
);

void main() {
  test('only the current deck counts', () {
    final Session s = _read();
    expect(s.swipes, <String, bool>{'a': false});
    expect(s.matchIds, <String>['b']);
    expect(s.finished, isTrue);
    expect(s.partner!.finished, isFalse);
    expect(s.settings.cuisines, <String>{'Thai'});
  });

  test('each member sees the other as the partner', () {
    expect(_read().role, SessionRole.host);
    expect(_read().partnerName, 'Sam');
    expect(_read(me: 'guest').role, SessionRole.guest);
    expect(_read(me: 'guest').partnerName, 'Alex');
    expect(
      _read(partner: <String, Object?>{'leftAt': 1}).partner!.left,
      isTrue,
    );
    expect(_read(doc: <String, Object?>{'guestUid': null}).partner, isNull);
  });

  test('a rate-limited deck says so', () {
    final Session s = _read(
      doc: <String, Object?>{'status': 'failed', 'problem': 'dailyLimit'},
    );
    expect(s.phase, SessionPhase.failed);
    expect(s.problem, LoadProblem.dailyLimit);
  });

  test('repeats are skipped, and real changes are not', () {
    expect(sameSession(_read(), _read()), isTrue);
    expect(sameSession(_read(), _read(lastSwipedId: 'a')), isFalse);
    expect(
      sameSession(
        _read(),
        _read(partner: <String, Object?>{'finishedDeck': 2}),
      ),
      isFalse,
    );
    expect(
      sameSession(_read(), _read(doc: <String, Object?>{'status': 'building'})),
      isFalse,
    );
  });

  test('backend reasons become the app’s own errors', () {
    expect((errorFor('full') as JoinException).problem, JoinProblem.full);
    expect(errorFor('placeNotFound'), isA<PlaceNotFoundException>());
    expect((errorFor('busy') as LoadException).problem, LoadProblem.busy);
    expect((errorFor(null) as LoadException).problem, LoadProblem.unavailable);
  });

  test('a card with only the required fields is fine', () {
    final Restaurant r = restaurantFrom(<String, dynamic>{
      'id': 'a',
      'name': 'Copper Fig',
      'mapsUri': 'https://maps.example/a',
      'directionsUri': 'https://maps.example/b',
      'rating': 4,
      'photos': <Object?>[
        <Object?, Object?>{
          'id': 'places/a/photos/b',
          'author': 'Dana R.',
          'sourceUri': 'https://maps.example/c',
        },
      ],
    });
    expect(r.rating, 4.0);
    expect(r.cuisine, isNull);
    expect(r.photos.single.author, 'Dana R.');
  });
}
