import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dinder/app.dart';
import 'package:dinder/data/fake/demo_options.dart';
import 'package:dinder/data/fake/fake_repositories.dart';
import 'package:dinder/data/fake/fake_restaurants.dart';
import 'package:dinder/data/providers.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Opens every screen at four sizes and fails if anything overflows. To save pictures for comparing
// with designs/ui/png, set DINDER_SHOTS to a folder:
//   DINDER_SHOTS=/some/folder flutter test test/features/every_screen_test.dart

final String? _shots = Platform.environment['DINDER_SHOTS'];

/// Shows one session, then [next] if there is one.
class _FixedSession implements SessionRepository {
  const _FixedSession(this.session, this.next);

  final Session session;
  final Session? next;

  @override
  Stream<Session> watch(String sessionId) =>
      Stream<Session>.multi((MultiStreamController<Session> out) async {
        out.add(session);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (next != null) out.add(next!);
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _NeverLoads implements RestaurantRepository {
  const _NeverLoads();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Completer<List<Restaurant>>().future;
}

class _FailsToLoad implements RestaurantRepository {
  const _FailsToLoad();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<List<Restaurant>>.error(Exception('offline'));
}

/// Fails the way the live repositories do.
class _RateLimited implements RestaurantRepository {
  const _RateLimited({this.photosOnly = false});

  final bool photosOnly;

  @override
  Future<List<Restaurant>> getCards(String sessionId, List<String> placeIds) =>
      photosOnly
      ? const FakeRestaurantRepository(
          delay: Duration.zero,
        ).getCards(sessionId, placeIds)
      : Future<List<Restaurant>>.error(
          const LoadException(LoadProblem.dailyLimit),
        );

  @override
  Future<Uri> photoUri(PlacePhoto photo) =>
      Future<Uri>.error(const LoadException(LoadProblem.dailyLimit));
}

class _CannotStart implements SessionRepository {
  const _CannotStart(this.error);

  final Exception error;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<String>.error(error);
}

final List<String> _deck = <String>[
  for (final FakePlace p in fakePlaces.take(20)) p.restaurant.id,
];

Session _session({
  SessionPhase phase = SessionPhase.ready,
  SessionRole role = SessionRole.host,
  Partner partner = const Partner(name: 'Sam'),
  int swiped = 1,
  List<String> matches = const <String>[],
  bool finished = false,
  LoadProblem? problem,
}) => Session(
  id: 's',
  code: 'FGW7KM',
  role: role,
  settings: const SessionSettings(),
  partner: phase == SessionPhase.waiting ? null : partner,
  phase: phase,
  placeIds: phase == SessionPhase.ready ? _deck : const <String>[],
  swipes: <String, bool>{for (final String id in _deck.take(swiped)) id: true},
  matchIds: matches,
  finished: finished,
  problem: problem,
);

const Partner _done = Partner(name: 'Sam', finished: true);
const Partner _gone = Partner(name: 'Sam', left: true);

typedef _Act = Future<void> Function(WidgetTester tester);

class _Case {
  const _Case(
    this.name, {
    this.session,
    this.next,
    this.places = const FakeRestaurantRepository(delay: Duration.zero),
    this.location,
    this.options = const DemoOptions(),
    this.act,
    this.sessions,
    this.shows,
  });

  final String name;
  final Session? session;
  final Session? next;
  final RestaurantRepository places;
  final String? location;
  final DemoOptions options;
  final _Act? act;
  final SessionRepository? sessions;

  /// Text that must be on screen at the end.
  final String? shows;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

_Act _join(String code) => (WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, code);
  await _tap(tester, find.text('Join'));
};

final List<_Case> _cases = <_Case>[
  const _Case('Home', location: '/'),
  _Case(
    'DemoSheet',
    location: '/',
    act: (WidgetTester t) => _tap(t, find.textContaining('Demo with')),
  ),
  const _Case('Setup', location: '/host'),
  _Case(
    'SetupPlace',
    location: '/host',
    act: (WidgetTester t) => _tap(t, find.text('Change')),
  ),
  _Case(
    'SetupDenied',
    location: '/host',
    options: const DemoOptions(locationDenied: true),
    act: (WidgetTester t) => _tap(t, find.text('Create session')),
  ),
  const _Case('Join', location: '/join/FGW7KM'),
  _Case('JoinBad', location: '/join', act: _join(DemoCodes.unknown)),
  _Case('JoinExpired', location: '/join', act: _join(DemoCodes.expired)),
  _Case('JoinFull', location: '/join', act: _join(DemoCodes.full)),
  const _Case('NoSession', location: '/session/gone'),
  _Case('Lobby', session: _session(phase: SessionPhase.waiting)),
  _Case('Connected', session: _session(phase: SessionPhase.building)),
  _Case('NoResults', session: _session(phase: SessionPhase.noPlaces)),
  _Case(
    'NoResultsGuest',
    session: _session(
      phase: SessionPhase.noPlaces,
      role: SessionRole.guest,
      partner: const Partner(name: 'Alex'),
    ),
  ),
  _Case('Swipe', session: _session()),
  _Case('Loading', session: _session(), places: const _NeverLoads()),
  _Case('LoadFailed', session: _session(), places: const _FailsToLoad()),
  _Case(
    'RateLimitedDeck',
    session: _session(
      phase: SessionPhase.failed,
      problem: LoadProblem.dailyLimit,
    ),
    shows: 'We’ve hit today’s limit',
  ),
  _Case(
    'RateLimitedBusy',
    session: _session(phase: SessionPhase.failed, problem: LoadProblem.busy),
    shows: 'Give it a minute',
  ),
  _Case(
    'RateLimitedCards',
    session: _session(),
    places: const _RateLimited(),
    shows: 'We’ve hit today’s limit',
  ),
  _Case(
    'RateLimitedPhoto',
    session: _session(),
    places: const _RateLimited(photosOnly: true),
    shows: 'HN',
  ),
  _Case(
    'SetupUnknownPlace',
    location: '/host',
    sessions: const _CannotStart(PlaceNotFoundException()),
    act: (WidgetTester t) => _tap(t, find.text('Create session')),
    shows: 'We can’t find that place',
  ),
  _Case(
    'SetupRateLimited',
    location: '/host',
    sessions: const _CannotStart(LoadException(LoadProblem.dailyLimit)),
    act: (WidgetTester t) => _tap(t, find.text('Create session')),
    shows: 'We’ve hit today’s limit',
  ),
  _Case(
    'JoinFailed',
    location: '/join',
    sessions: const _CannotStart(LoadException(LoadProblem.unavailable)),
    act: _join('FGW7KM'),
    shows: 'We couldn’t reach the table',
  ),
  _Case(
    'Match',
    session: _session(swiped: 2),
    next: _session(swiped: 2, matches: <String>['p01', 'p02']),
  ),
  _Case(
    'MatchLastAsGuest',
    session: _session(swiped: 20, role: SessionRole.guest),
    next: _session(
      swiped: 20,
      role: SessionRole.guest,
      partner: const Partner(name: 'Maximiliana-Josephin'),
      matches: <String>['p05'],
      finished: true,
    ),
  ),
  _Case('NoPhoto', session: _session(swiped: 2)),
  _Case('PoorPhoto', session: _session(swiped: 3)),
  _Case('LongName', session: _session(swiped: 4)),
  _Case('FewFacts', session: _session(swiped: 8)),
  _Case(
    'SwipeLike',
    session: _session(),
    act: (WidgetTester t) async {
      final TestGesture drag = await t.startGesture(
        t.getCenter(find.text('Halfmoon Noodle House')),
      );
      await drag.moveBy(const Offset(30, 0));
      await drag.moveBy(const Offset(80, 0));
      await t.pump();
    },
  ),
  _Case(
    'Offline',
    session: _session(),
    options: const DemoOptions(offline: true),
  ),
  _Case(
    'Details',
    session: _session(),
    act: (WidgetTester t) async {
      // Wide screens show details on the card instead.
      if (find.text('More photos').evaluate().isNotEmpty) {
        await _tap(t, find.text('More photos'));
      } else {
        await _tap(t, find.text('Halfmoon Noodle House'));
      }
    },
  ),
  _Case(
    'MatchesMid',
    session: _session(
      swiped: 7,
      matches: <String>['p02', 'p01'],
      finished: true,
    ),
  ),
  _Case('NoneYet', session: _session(swiped: 7, finished: true)),
  _Case(
    'MatchesLive',
    session: _session(
      swiped: 20,
      matches: <String>['p02', 'p14'],
      finished: true,
    ),
  ),
  _Case(
    'Matches',
    session: _session(
      swiped: 20,
      partner: _done,
      matches: <String>['p02', 'p01', 'p03', 'p05'],
      finished: true,
    ),
  ),
  _Case(
    'MatchDetails',
    session: _session(
      swiped: 20,
      partner: _done,
      matches: <String>['p02'],
      finished: true,
    ),
    act: (WidgetTester t) => _tap(t, find.text('Halfmoon Noodle House')),
  ),
  _Case('Waiting', session: _session(swiped: 20, finished: true)),
  _Case(
    'WaitingAsGuest',
    session: _session(role: SessionRole.guest, swiped: 20, finished: true),
  ),
  _Case(
    'NoMatches',
    session: _session(swiped: 20, partner: _done, finished: true),
  ),
  _Case(
    'PartnerLeft',
    session: _session(
      swiped: 7,
      partner: _gone,
      matches: <String>['p01', 'p02', 'p04'],
    ),
  ),
  _Case('PartnerLeftNone', session: _session(swiped: 7, partner: _gone)),
  _Case(
    'PartnerLeftNoneAsGuest',
    session: _session(role: SessionRole.guest, swiped: 7, partner: _gone),
  ),
  _Case(
    'WideMatches',
    session: _session(swiped: 7, matches: <String>['p01', 'p03']),
  ),
];

void main() {
  for (final (String label, Size size, Brightness brightness, double text)
      in <(String, Size, Brightness, double)>[
        ('Light', const Size(390, 844), Brightness.light, 1),
        ('Dark', const Size(390, 844), Brightness.dark, 1),
        ('Small', const Size(320, 568), Brightness.light, 1.3),
        ('Wide', const Size(1280, 800), Brightness.light, 1),
      ]) {
    group(label, () {
      for (final _Case c in _cases) {
        testWidgets(c.name, (WidgetTester tester) async {
          tester.view
            ..physicalSize = size
            ..devicePixelRatio = 1;
          tester.platformDispatcher
            ..platformBrightnessTestValue = brightness
            ..textScaleFactorTestValue = text
            // Otherwise the connected screen's progress bar never settles.
            ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
              disableAnimations: true,
            );
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          final GlobalKey shot = GlobalKey();
          final ProviderContainer container = ProviderContainer(
            overrides: [
              if (c.sessions case final SessionRepository sessions)
                sessionRepositoryProvider.overrideWithValue(sessions),
              if (c.session != null)
                sessionRepositoryProvider.overrideWithValue(
                  _FixedSession(c.session!, c.next),
                ),
              restaurantRepositoryProvider.overrideWithValue(c.places),
            ],
          );
          container.read(demoOptionsProvider.notifier).set(c.options);
          container
              .read(routerProvider)
              .go(c.location ?? AppRoutes.session('s'));
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: RepaintBoundary(key: shot, child: const DinderApp()),
            ),
          );
          await tester.pumpAndSettle();
          // Nothing moves while the cards load, so wait for them.
          await tester.pump(const Duration(milliseconds: 30));
          await tester.pumpAndSettle();
          await c.act?.call(tester);

          if (_shots case final String folder) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 250)),
            );
            await tester.pump();
            await tester.runAsync(() async {
              final ui.Image image =
                  await (shot.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage();
              final ByteData png = (await image.toByteData(
                format: ui.ImageByteFormat.png,
              ))!;
              await File(
                '$folder/${c.name}$label.png',
              ).writeAsBytes(png.buffer.asUint8List());
            });
          }
          expect(tester.takeException(), isNull);
          if (c.shows case final String text) {
            expect(find.textContaining(text), findsOneWidget);
          }
          await tester.pumpWidget(const SizedBox());
          container.dispose();
          await tester.pump();
        });
      }
    });
  }
}
