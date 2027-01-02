import 'package:dinder/app.dart';
import 'package:dinder/data/fake/fake_repositories.dart';
import 'package:dinder/data/providers.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Returns cards for [open] only, and counts the calls that would be billed.
class _SomeClosed implements RestaurantRepository {
  _SomeClosed(this.open);

  final List<String> open;
  final List<String> photosAskedFor = <String>[];

  @override
  Future<List<Restaurant>> getCards(String sessionId, List<String> placeIds) =>
      const FakeRestaurantRepository(
        delay: Duration.zero,
      ).getCards(sessionId, open);

  @override
  Future<Uri> photoUri(PlacePhoto photo) {
    photosAskedFor.add(photo.id);
    return const FakeRestaurantRepository().photoUri(photo);
  }
}

class _OneSession implements SessionRepository {
  const _OneSession(this.session);

  final Session session;

  @override
  Stream<Session> watch(String sessionId) => Stream<Session>.value(session);

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

/// Nothing moves while the cards load, so settling alone returns too early.
Future<void> _cardsLoad(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 30));
  await tester.pumpAndSettle();
}

Future<void> _show(
  WidgetTester tester,
  _SomeClosed places, {
  bool finished = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        restaurantRepositoryProvider.overrideWithValue(places),
        sessionRepositoryProvider.overrideWithValue(
          _OneSession(
            Session(
              id: 's',
              code: 'FGW7KM',
              role: SessionRole.host,
              settings: const SessionSettings(),
              partner: const Partner(name: 'Sam'),
              phase: SessionPhase.ready,
              placeIds: const <String>['p01', 'p02', 'p03'],
              matchIds: finished
                  ? const <String>['p01', 'p02']
                  : const <String>[],
              finished: finished,
            ),
          ),
        ),
      ],
      child: const DinderApp(),
    ),
  );
  ProviderScope.containerOf(
    tester.element(find.byType(DinderApp)),
  ).read(routerProvider).go(AppRoutes.session('s'));
  await _cardsLoad(tester);
}

void main() {
  testWidgets('a place that closed drops out of the deck', (
    WidgetTester tester,
  ) async {
    await _show(tester, _SomeClosed(<String>['p02', 'p03']));
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('Halfmoon Noodle House'), findsOneWidget);
  });

  testWidgets('a match that closed drops out of the list', (
    WidgetTester tester,
  ) async {
    await _show(tester, _SomeClosed(<String>['p02', 'p03']), finished: true);
    expect(find.text('Halfmoon Noodle House'), findsOneWidget);
    expect(find.text('Marigold Canteen'), findsNothing);
  });

  testWidgets('a deck with nothing left says so', (WidgetTester tester) async {
    await _show(tester, _SomeClosed(<String>[]));
    expect(find.text('Nothing on the menu'), findsOneWidget);
  });

  testWidgets('a photo is asked for once, however often it shows', (
    WidgetTester tester,
  ) async {
    final _SomeClosed places = _SomeClosed(<String>['p01', 'p02', 'p03']);
    await _show(tester, places);
    final GoRouterGo go = ProviderScope.containerOf(
      tester.element(find.byType(DinderApp)),
    ).read(routerProvider).go;
    go(AppRoutes.home);
    await tester.pumpAndSettle();
    go(AppRoutes.session('s'));
    await _cardsLoad(tester);
    expect(places.photosAskedFor, isNotEmpty);
    expect(places.photosAskedFor.toSet().length, places.photosAskedFor.length);
  });
}

typedef GoRouterGo = void Function(String location, {Object? extra});
