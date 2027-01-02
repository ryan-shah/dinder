import 'package:dinder/data/fake/demo_options.dart';
import 'package:dinder/data/fake/fake_repositories.dart';
import 'package:dinder/data/fake/fake_restaurants.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/session.dart';
import 'package:flutter_test/flutter_test.dart';

const Duration _joinAndDeal = Duration(seconds: 6);
const Duration _partnerSwipe = Duration(milliseconds: 2500);

final List<FakeSessionRepository> _open = <FakeSessionRepository>[];

/// Uses the fake clock from [testWidgets] to drive the simulated partner, then stops the partner.
void _partnerTest(String name, WidgetTesterCallback body) {
  testWidgets(name, (WidgetTester tester) async {
    await body(tester);
    for (final FakeSessionRepository repository in _open) {
      repository.dispose();
    }
    _open.clear();
  });
}

class _Harness {
  _Harness(this.tester, {this.options = const DemoOptions()}) {
    repository = FakeSessionRepository(() => options);
    _open.add(repository);
  }

  final WidgetTester tester;
  DemoOptions options;
  late final FakeSessionRepository repository;
  late String id;
  late Session session;

  Future<void> host([
    SessionSettings settings = const SessionSettings(),
  ]) async {
    id = await repository.create(settings: settings, name: 'Alex');
    repository.watch(id).listen((Session s) => session = s);
    await tester.pump(_joinAndDeal);
  }

  Future<void> swipe({required bool liked}) async {
    await repository.swipe(id, session.currentPlaceId!, liked: liked);
    await tester.pump();
  }

  /// Lets the partner swipe [count] cards.
  Future<void> partnerSwipes(int count) => tester.pump(_partnerSwipe * count);
}

void main() {
  _partnerTest('the guest joins and both get a deck', (
    WidgetTester tester,
  ) async {
    final _Harness h = _Harness(tester);
    h.id = await h.repository.create(settings: const SessionSettings());
    h.repository.watch(h.id).listen((Session s) => h.session = s);
    await tester.pump();
    expect(h.session.phase, SessionPhase.waiting);
    expect(h.session.code, matches(RegExp(r'^[A-Z2-9]{6}$')));

    await tester.pump(const Duration(seconds: 4));
    expect(h.session.partnerName, 'Sam');
    expect(h.session.phase, SessionPhase.building);

    await tester.pump(const Duration(seconds: 2));
    expect(h.session.phase, SessionPhase.ready);
    expect(h.session.placeIds, hasLength(20));
  });

  _partnerTest('a match appears whoever likes the place first', (
    WidgetTester tester,
  ) async {
    final _Harness h = _Harness(tester);
    await h.host();

    await h.swipe(liked: true);
    expect(h.session.matchIds, isEmpty);
    await h.partnerSwipes(1);
    expect(h.session.matchIds, <String>['p01']);

    await h.partnerSwipes(1);
    await h.swipe(liked: true);
    expect(h.session.matchIds, <String>['p01', 'p02']);
  });

  _partnerTest('a nope never matches', (WidgetTester tester) async {
    final _Harness h = _Harness(tester);
    await h.host();
    await h.swipe(liked: false);
    await h.partnerSwipes(1);
    expect(h.session.matchIds, isEmpty);
  });

  _partnerTest('undo takes back one swipe, and never a match', (
    WidgetTester tester,
  ) async {
    final _Harness h = _Harness(tester);
    await h.host();
    await h.swipe(liked: false);
    await h.swipe(liked: false);
    await h.repository.undo(h.id);
    await tester.pump();
    expect(h.session.currentPlaceId, 'p02');
    expect(h.session.canUndo, isFalse);
    await h.repository.undo(h.id);
    await tester.pump();
    expect(h.session.swipes, hasLength(1));

    await h.swipe(liked: true);
    expect(h.session.canUndo, isTrue);
    await h.partnerSwipes(2);
    expect(h.session.matchIds, <String>['p02']);
    expect(h.session.canUndo, isFalse);
    await h.repository.undo(h.id);
    await tester.pump();
    expect(h.session.swipes, hasLength(2));
  });

  _partnerTest('a repeated swipe is ignored', (WidgetTester tester) async {
    final _Harness h = _Harness(tester);
    await h.host();
    await h.repository.swipe(h.id, 'p01', liked: false);
    await h.repository.swipe(h.id, 'p01', liked: true);
    await tester.pump();
    expect(h.session.swipes, <String, bool>{'p01': false});
  });

  _partnerTest('offline swipes match after reconnecting', (
    WidgetTester tester,
  ) async {
    final _Harness h = _Harness(tester);
    await h.host();
    h.options = const DemoOptions(offline: true);
    await h.swipe(liked: true);
    await h.partnerSwipes(3);
    expect(h.session.matchIds, isEmpty);
    h.options = const DemoOptions();
    await h.partnerSwipes(1);
    expect(h.session.matchIds, <String>['p01']);
  });

  _partnerTest('the partner can finish, or leave early', (
    WidgetTester tester,
  ) async {
    final _Harness h = _Harness(tester);
    await h.host();
    await h.partnerSwipes(20);
    expect(h.session.partner!.finished, isTrue);
    expect(h.session.partnerLeftEarly, isFalse);

    final _Harness early = _Harness(
      tester,
      options: const DemoOptions(partner: PartnerStyle.leavesPartway),
    );
    await early.host();
    await early.partnerSwipes(6);
    expect(early.session.partnerLeftEarly, isTrue);
  });

  _partnerTest('settings filter the deck, and can find nothing', (
    WidgetTester tester,
  ) async {
    final _Harness h = _Harness(tester);
    await h.host(
      const SessionSettings(
        cuisines: <String>{'Thai', 'Pizza'},
        priceLevels: <int>{2},
      ),
    );
    expect(h.session.placeIds, <String>['p05', 'p06', 'p15']);

    await h.repository.updateSettings(
      h.id,
      settings: const SessionSettings(
        cuisines: <String>{'Thai'},
        priceLevels: <int>{4},
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(h.session.phase, SessionPhase.noPlaces);
  });

  _partnerTest('a guest who found nothing waits for the host to fix it', (
    WidgetTester tester,
  ) async {
    final _Harness h = _Harness(
      tester,
      options: const DemoOptions(noPlaces: true),
    );
    h.id = await h.repository.join(code: 'ABC234');
    h.repository.watch(h.id).listen((Session s) => h.session = s);
    await tester.pump(const Duration(seconds: 2));
    expect(h.session.phase, SessionPhase.noPlaces);
    await tester.pump(const Duration(seconds: 8));
    expect(h.session.phase, SessionPhase.ready);
  });

  test('test codes fail, and missing sessions are reported', () async {
    final FakeSessionRepository repository = FakeSessionRepository(
      () => const DemoOptions(),
    );
    addTearDown(repository.dispose);
    for (final (String code, JoinProblem problem) in <(String, JoinProblem)>[
      (DemoCodes.unknown, JoinProblem.badCode),
      (DemoCodes.expired, JoinProblem.expired),
      (DemoCodes.full, JoinProblem.full),
    ]) {
      await expectLater(
        repository.join(code: code),
        throwsA(
          isA<JoinException>().having(
            (JoinException e) => e.problem,
            'problem',
            problem,
          ),
        ),
      );
    }
    await expectLater(
      repository.watch('gone'),
      emitsError(isA<SessionNotFoundException>()),
    );
  });

  test('names are trimmed and capped', () {
    expect(cleanName('  Sam '), 'Sam');
    expect(cleanName('   '), isNull);
    expect(cleanName('a' * 30), 'a' * 20);
  });

  test('fake places cover the awkward cases', () {
    final Iterable<String> names = fakePlaces.map(
      (FakePlace p) => p.restaurant.name,
    );
    expect(names.where((String n) => n.length >= 50), hasLength(2));
    final Map<String, String> initials = <String, String>{
      for (final FakePlace p in fakePlaces)
        p.restaurant.name: p.restaurant.initials,
    };
    expect(initials['The Copper Fig'], 'CF');
    expect(initials['Basil & Bicycle'], 'BB');
    expect(initials['Dot’s'], 'D');
  });
}
