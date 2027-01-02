import 'package:dinder/app.dart';
import 'package:dinder/data/fake/demo_options.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Plays the app with the fakes it ships with. The simulated partner is Sam, who swipes every 2.5
// seconds and likes the 1st, 2nd and 4th places.

const Duration _partnerSwipe = Duration(milliseconds: 2500);

void _flowTest(
  String name,
  Future<void> Function(WidgetTester tester, ProviderContainer container)
  body, {
  DemoOptions options = const DemoOptions(),
  Size size = const Size(390, 844),
}) {
  testWidgets(name, (WidgetTester tester) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ProviderContainer container = ProviderContainer();
    container.read(demoOptionsProvider.notifier).set(options);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const DinderApp()),
    );
    await tester.pumpAndSettle();
    await body(tester, container);
    // Stops the partner, whose timer would outlive the test.
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump();
  });
}

/// Lets time pass in frames. `pumpAndSettle` would hang on the moving progress bar.
Future<void> _wait(WidgetTester tester, Duration time) async {
  const Duration frame = Duration(milliseconds: 50);
  for (Duration t = Duration.zero; t < time; t += frame) {
    await tester.pump(frame);
  }
}

/// Lets a swipe and the change of card play out.
Future<void> _settle(WidgetTester tester) =>
    _wait(tester, const Duration(milliseconds: 700));

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await _settle(tester);
}

Future<void> _startHosting(WidgetTester tester) async {
  await _tap(tester, 'Host a session');
  await _tap(tester, 'Create session');
  expect(find.text('Save them a seat'), findsOneWidget);
  await _wait(tester, const Duration(seconds: 4));
  expect(find.text('You’re both in!'), findsOneWidget);
  await _wait(tester, const Duration(milliseconds: 3000));
  expect(find.text('1 of 20'), findsOneWidget);
}

Future<void> _swipe(WidgetTester tester, String button) async {
  await tester.tap(find.byTooltip(button));
  await _settle(tester);
}

void main() {
  _flowTest('dragging a card likes, nopes or springs back', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);

    await tester.drag(find.text('Marigold Canteen'), const Offset(60, 0));
    await _settle(tester);
    expect(find.text('1 of 20'), findsOneWidget);

    await tester.drag(find.text('Marigold Canteen'), const Offset(-200, 0));
    await _settle(tester);
    expect(find.text('2 of 20'), findsOneWidget);
    expect(find.text('Halfmoon Noodle House'), findsOneWidget);

    await tester.drag(find.text('Halfmoon Noodle House'), const Offset(200, 0));
    await _settle(tester);
    expect(find.text('3 of 20'), findsOneWidget);
  });

  _flowTest('undo brings the last card back once', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);
    await _swipe(tester, 'Nope');
    expect(find.text('2 of 20'), findsOneWidget);

    await _swipe(tester, 'Undo last swipe');
    expect(find.text('1 of 20'), findsOneWidget);
    expect(find.text('Marigold Canteen'), findsOneWidget);
    expect(find.text('Nope undone. Have another look.'), findsOneWidget);

    await _swipe(tester, 'Undo last swipe');
    expect(find.text('1 of 20'), findsOneWidget);
    await _swipe(tester, 'Nope');
    expect(find.textContaining('undone'), findsNothing);
  });

  _flowTest('a match pops up, then shows in the list', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);
    await _swipe(tester, 'Like');
    await _wait(tester, _partnerSwipe);
    expect(find.text('You matched!'), findsOneWidget);
    expect(find.text('You and Sam both said yes.'), findsOneWidget);
    expect(find.text('Marigold Canteen'), findsOneWidget);

    await _tap(tester, 'Keep swiping');
    expect(find.text('2 of 20'), findsOneWidget);
    // A matched swipe can't be undone.
    await _swipe(tester, 'Undo last swipe');
    expect(find.text('2 of 20'), findsOneWidget);

    await _swipe(tester, 'Like');
    await _wait(tester, _partnerSwipe);
    await _tap(tester, 'See both matches');
    expect(find.text('2 matches'), findsOneWidget);
    expect(find.text('So far, with 18 places left.'), findsOneWidget);
    expect(find.text('Sam is still swiping. More may appear.'), findsOneWidget);
  });

  _flowTest('Done can be taken back while places are left', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);
    await _swipe(tester, 'Nope');
    await _tap(tester, 'Done');
    expect(find.text('No matches yet'), findsOneWidget);
    await _tap(tester, 'Back to swiping');
    expect(find.text('2 of 20'), findsOneWidget);
  });

  _flowTest(
    'no shared likes ends without a match',
    (WidgetTester tester, ProviderContainer container) async {
      await _startHosting(tester);
      for (int i = 0; i < 20; i++) {
        await _swipe(tester, 'Like');
      }
      expect(find.text('You finished first'), findsOneWidget);
      await _wait(tester, _partnerSwipe * 20);
      expect(find.text('No overlap this time'), findsOneWidget);
      await _tap(tester, 'Back to home');
      expect(find.text('Host a session'), findsOneWidget);
    },
    options: const DemoOptions(partner: PartnerStyle.likesNothing),
  );

  _flowTest('the match list keeps updating after the last card', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);
    for (int i = 0; i < 20; i++) {
      await _swipe(tester, 'Like');
      if (find.text('Keep swiping').evaluate().isNotEmpty) {
        await _tap(tester, 'Keep swiping');
      }
    }
    expect(find.text('You’ve seen every place.'), findsOneWidget);
    await _wait(tester, _partnerSwipe * 20);
    expect(find.text('9 matches'), findsOneWidget);
    expect(
      find.text('You and Sam both finished. Who’s hungry?'),
      findsOneWidget,
    );
    expect(find.text('You matched!'), findsNothing);
  });

  _flowTest(
    'a partner who leaves ends the swiping',
    (WidgetTester tester, ProviderContainer container) async {
      await _startHosting(tester);
      await _swipe(tester, 'Nope');
      await _wait(tester, _partnerSwipe * 6);
      expect(find.text('Sam left'), findsOneWidget);
      await _tap(tester, 'Host a new session');
      expect(find.text('Set the table'), findsOneWidget);
    },
    options: const DemoOptions(partner: PartnerStyle.leavesPartway),
  );

  _flowTest(
    'a host who finds nothing can change settings',
    (WidgetTester tester, ProviderContainer container) async {
      await _tap(tester, 'Host a session');
      await _tap(tester, 'Create session');
      await _wait(tester, const Duration(seconds: 7));
      expect(find.text('Nothing on the menu'), findsOneWidget);
      container.read(demoOptionsProvider.notifier).set(const DemoOptions());
      await _tap(tester, 'Change settings');
      await _tap(tester, 'Thai');
      await _tap(tester, 'Save settings');
      await _wait(tester, const Duration(seconds: 4));
      expect(find.text('1 of 2'), findsOneWidget);
    },
    options: const DemoOptions(noPlaces: true),
  );

  _flowTest('a guest joins from an invite link', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    container.read(routerProvider).go('/join/fgw7km');
    await _settle(tester);
    expect(find.text('FGW7KM'), findsOneWidget);
    await _tap(tester, 'Join');
    expect(find.text('You’re both in!'), findsOneWidget);
    await _wait(tester, const Duration(seconds: 3));
    expect(find.text('1 of 20'), findsOneWidget);
  });

  _flowTest('details open and can be swiped from', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);
    await _tap(tester, 'Marigold Canteen');
    expect(find.text('40 Foundry Lane'), findsOneWidget);
    await tester.tap(find.byTooltip('Close details'));
    await _settle(tester);
    expect(find.text('1 of 20'), findsOneWidget);
    await _tap(tester, 'Marigold Canteen');
    await _swipe(tester, 'Nope');
    expect(find.text('2 of 20'), findsOneWidget);
  });

  _flowTest('system back closes details, then asks before leaving', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);
    await _tap(tester, 'Marigold Canteen');
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('1 of 20'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    await _tap(tester, 'Leave session');
    expect(find.text('I have a code'), findsOneWidget);
  });

  _flowTest('arrow keys and Z work on a wide screen', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _startHosting(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await _settle(tester);
    expect(find.text('2 of 20'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await _settle(tester);
    expect(find.text('1 of 20'), findsOneWidget);
    // Sam likes this one too.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await _wait(tester, _partnerSwipe);
    await _tap(tester, 'Keep swiping');
    // Beside the card.
    expect(find.text('1 match'), findsOneWidget);
  }, size: const Size(1280, 900));

  _flowTest('settings survive editing from the lobby', (
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await _tap(tester, 'Host a session');
    await tester.enterText(find.byType(TextField).first, '  Alex ');
    await _tap(tester, 'Pizza');
    await _tap(tester, 'Create session');
    await tester.tap(find.byTooltip('Edit settings'));
    await _settle(tester);
    expect(find.text('Alex'), findsOneWidget);
    await _tap(tester, 'Save settings');
    await _wait(tester, const Duration(seconds: 7));
    expect(find.text('1 of 2'), findsOneWidget);
  });

  _flowTest(
    'the daily limit shows its own screen, with no retry',
    (WidgetTester tester, ProviderContainer container) async {
      await _tap(tester, 'Host a session');
      await _tap(tester, 'Create session');
      await _wait(tester, const Duration(seconds: 7));
      expect(find.text('Kitchen’s closed'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      await _tap(tester, 'Leave session');
      expect(find.text('I have a code'), findsOneWidget);
    },
    options: const DemoOptions(rateLimited: true),
  );
}
