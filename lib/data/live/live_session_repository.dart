import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dinder/data/live/live_api.dart';
import 'package:dinder/data/live/live_location_repository.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/session.dart';
import 'package:flutter/foundation.dart';

typedef _Json = Map<String, dynamic>;

/// Sessions in Firestore. Cloud Functions do anything that touches both people; swiping, finishing
/// and leaving are written straight to Firestore, which keeps them while offline and sends them later.
class LiveSessionRepository implements SessionRepository {
  LiveSessionRepository(this._db, this._api, this._location);

  final FirebaseFirestore _db;
  final LiveApi _api;
  final LiveLocationRepository _location;

  /// True while the open session can't reach the server.
  final ValueNotifier<bool> offline = ValueNotifier<bool>(false);

  /// What each open session last looked like, for writes that depend on it.
  final Map<String, _Latest> _latest = <String, _Latest>{};

  DocumentReference<_Json> _session(String id) =>
      _db.collection('sessions').doc(id);

  @override
  Future<String> create({
    required SessionSettings settings,
    String? name,
  }) async {
    final _Json answer = await _api.call(
      'createSession',
      await _settingsInput(settings, name),
    );
    return answer['sessionId'] as String;
  }

  @override
  Future<String> join({required String code, String? name}) async {
    final _Json answer = await _api.call('joinSession', <String, Object?>{
      'code': code,
      'name': name,
    });
    return answer['sessionId'] as String;
  }

  @override
  Future<void> updateSettings(
    String sessionId, {
    required SessionSettings settings,
    String? name,
  }) async => _api.call('updateSettings', <String, Object?>{
    'sessionId': sessionId,
    ...await _settingsInput(settings, name),
  });

  Future<Map<String, Object?>> _settingsInput(
    SessionSettings settings,
    String? name,
  ) async {
    final ({double lat, double lng})? at = settings.typedPlace == null
        ? await _location.current()
        : null;
    return <String, Object?>{
      'name': name,
      'settings': <String, Object?>{
        'typedPlace': settings.typedPlace,
        'radiusMiles': settings.radiusMiles,
        'cuisines': settings.cuisines.toList(),
        'priceLevels': settings.priceLevels.toList(),
        'openNow': settings.openNow,
      },
      if (at != null)
        'location': <String, double>{'lat': at.lat, 'lng': at.lng},
    };
  }

  @override
  Future<void> retryDeck(String sessionId) =>
      _api.call('retryDeck', <String, Object?>{'sessionId': sessionId});

  @override
  Stream<Session> watch(String sessionId) {
    final List<StreamSubscription<Object?>> subs =
        <StreamSubscription<Object?>>[];
    late final StreamController<Session> out;

    Future<void> start() async {
      final String me = await _api.uid();
      if (!out.hasListener) return;
      final DocumentReference<_Json> ref = _session(sessionId);
      final _Latest latest = _latest[sessionId] = _Latest(me);

      void listen<T>(Stream<T> changes, void Function(T) read) => subs.add(
        changes.listen(
          (T change) {
            read(change);
            final Session? session = latest.session(sessionId);
            if (session != null) out.add(session);
          },
          onError: (Object _) => out.addError(const SessionNotFoundException()),
        ),
      );

      listen(ref.snapshots(includeMetadataChanges: true), (
        DocumentSnapshot<_Json> doc,
      ) {
        offline.value = doc.metadata.isFromCache;
        if (doc.exists) {
          latest.doc = doc.data();
        } else if (!doc.metadata.isFromCache) {
          out.addError(const SessionNotFoundException());
        }
      });
      listen(ref.collection('members').snapshots(), (
        QuerySnapshot<_Json> members,
      ) {
        latest.members = <String, _Json>{
          for (final QueryDocumentSnapshot<_Json> m in members.docs)
            m.id: m.data(),
        };
      });
      listen(ref.collection('swipes').where('uid', isEqualTo: me).snapshots(), (
        QuerySnapshot<_Json> swipes,
      ) {
        latest.swipes = <_Json>[
          for (final QueryDocumentSnapshot<_Json> s in swipes.docs) s.data(),
        ];
      });
      listen(ref.collection('matches').orderBy('createdAt').snapshots(), (
        QuerySnapshot<_Json> matches,
      ) {
        latest.matches = <_Json>[
          for (final QueryDocumentSnapshot<_Json> m in matches.docs) m.data(),
        ];
      });
    }

    out = StreamController<Session>(
      onListen: () => start().catchError(
        (Object _) => out.addError(const SessionNotFoundException()),
      ),
      onCancel: () async {
        offline.value = false;
        for (final StreamSubscription<Object?> sub in subs) {
          await sub.cancel();
        }
        unawaited(out.close());
      },
    );
    return out.stream.distinct(sameSession);
  }

  // These return at once: a Firestore write only completes when the server answers, which never
  // happens while offline. The open snapshots show the change right away.

  @override
  Future<void> swipe(
    String sessionId,
    String placeId, {
    required bool liked,
  }) async {
    final _Latest latest = _open(sessionId);
    final int deck = latest.deck;
    latest.lastSwipedId = placeId;
    _send(
      _swipe(sessionId, latest, placeId).set(<String, Object?>{
        'uid': latest.me,
        'deck': deck,
        'placeId': placeId,
        'liked': liked,
        'expiresAt': latest.doc!['expiresAt'],
      }),
    );
  }

  @override
  Future<void> undo(String sessionId) async {
    final _Latest latest = _open(sessionId);
    final Session? session = latest.session(sessionId);
    if (session == null || !session.canUndo) return;
    latest.lastSwipedId = null;
    _send(_swipe(sessionId, latest, session.lastSwipedId!).delete());
  }

  @override
  Future<void> setFinished(String sessionId, {required bool finished}) async {
    final _Latest latest = _open(sessionId);
    _updateMe(sessionId, latest, <String, Object?>{
      'finishedDeck': finished ? latest.deck : 0,
    });
  }

  @override
  Future<void> leave(String sessionId) async {
    final _Latest? latest = _latest.remove(sessionId);
    if (latest == null) return;
    _updateMe(sessionId, latest, <String, Object?>{
      'leftAt': FieldValue.serverTimestamp(),
    });
  }

  _Latest _open(String id) =>
      _latest[id] ?? (throw const SessionNotFoundException());

  DocumentReference<_Json> _swipe(String id, _Latest latest, String placeId) =>
      _session(
        id,
      ).collection('swipes').doc('${latest.me}_${latest.deck}_$placeId');

  void _updateMe(String id, _Latest latest, Map<String, Object?> change) =>
      _send(_session(id).collection('members').doc(latest.me).update(change));

  /// A refused write is rolled back by Firestore, and the screen follows.
  void _send(Future<void> write) => unawaited(
    write.catchError((Object e) => debugPrint('Write refused: $e')),
  );
}

/// The newest copy of everything a [Session] is made from.
class _Latest {
  _Latest(this.me);

  final String me;
  _Json? doc;
  Map<String, _Json>? members;
  List<_Json>? swipes;
  List<_Json>? matches;
  int _swipedDeck = 0;
  String? _lastSwipedId;

  int get deck => doc!['deck'] as int;

  /// Only swipes made since the app opened can be undone.
  String? get lastSwipedId => _swipedDeck == deck ? _lastSwipedId : null;
  set lastSwipedId(String? placeId) {
    _swipedDeck = deck;
    _lastSwipedId = placeId;
  }

  /// Null until every part has arrived.
  Session? session(String id) {
    final _Json? doc = this.doc;
    if (doc == null || members == null || swipes == null || matches == null) {
      return null;
    }
    return sessionFrom(
      id: id,
      me: me,
      doc: doc,
      members: members!,
      swipes: swipes!,
      matches: matches!,
      lastSwipedId: lastSwipedId,
    );
  }
}

/// Puts Firestore's documents together as one member sees them. Swipes, matches and "finished" from
/// an earlier deck don't count.
@visibleForTesting
Session sessionFrom({
  required String id,
  required String me,
  required Map<String, dynamic> doc,
  required Map<String, Map<String, dynamic>> members,
  required List<Map<String, dynamic>> swipes,
  required List<Map<String, dynamic>> matches,
  String? lastSwipedId,
}) {
  final int deck = doc['deck'] as int;
  final bool isHost = doc['hostUid'] == me;
  final Object? partnerUid = isHost ? doc['guestUid'] : doc['hostUid'];
  final _Json? partner = members[partnerUid];
  final _Json settings = plainMap(doc['settings']);
  bool finished(_Json? member) => deck > 0 && member?['finishedDeck'] == deck;

  return Session(
    id: id,
    code: doc['code'] as String,
    role: isHost ? SessionRole.host : SessionRole.guest,
    settings: SessionSettings(
      typedPlace: settings['typedPlace'] as String?,
      radiusMiles: settings['radiusMiles'] as int,
      cuisines: <String>{...(settings['cuisines'] as List<Object?>).cast()},
      priceLevels: <int>{...(settings['priceLevels'] as List<Object?>).cast()},
      openNow: settings['openNow'] as bool,
    ),
    myName: members[me]?['name'] as String?,
    // The guest's own document can arrive a moment after the session names them.
    partner: partnerUid == null
        ? null
        : Partner(
            name: partner?['name'] as String?,
            finished: finished(partner),
            left: partner?['leftAt'] != null,
          ),
    phase: switch (doc['status']) {
      'waiting' => SessionPhase.waiting,
      'ready' => SessionPhase.ready,
      'noPlaces' => SessionPhase.noPlaces,
      'failed' => SessionPhase.failed,
      _ => SessionPhase.building,
    },
    problem: doc['status'] == 'failed' ? problemFor(doc['problem']) : null,
    placeIds: (doc['placeIds'] as List<Object?>).cast<String>(),
    swipes: <String, bool>{
      for (final _Json s in swipes)
        if (s['deck'] == deck) s['placeId'] as String: s['liked'] as bool,
    },
    lastSwipedId: lastSwipedId,
    matchIds: <String>[
      for (final _Json m in matches)
        if (m['deck'] == deck) m['placeId'] as String,
    ],
    finished: finished(members[me]),
  );
}

/// Whether two states would show the same thing. Firestore repeats itself when only its own
/// bookkeeping changes.
@visibleForTesting
bool sameSession(Session a, Session b) =>
    a.phase == b.phase &&
    a.problem == b.problem &&
    a.myName == b.myName &&
    a.finished == b.finished &&
    a.lastSwipedId == b.lastSwipedId &&
    a.partner?.name == b.partner?.name &&
    a.partner?.finished == b.partner?.finished &&
    a.partner?.left == b.partner?.left &&
    (a.partner == null) == (b.partner == null) &&
    listEquals(a.placeIds, b.placeIds) &&
    listEquals(a.matchIds, b.matchIds) &&
    mapEquals(a.swipes, b.swipes) &&
    a.settings.typedPlace == b.settings.typedPlace &&
    a.settings.radiusMiles == b.settings.radiusMiles &&
    a.settings.openNow == b.settings.openNow &&
    setEquals(a.settings.cuisines, b.settings.cuisines) &&
    setEquals(a.settings.priceLevels, b.settings.priceLevels);
