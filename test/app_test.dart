import 'package:dinder/app.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Color? _background(WidgetTester tester) =>
    tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor;

Future<void> _open(WidgetTester tester, String location) async {
  await tester.pumpWidget(const ProviderScope(child: DinderApp()));
  ProviderScope.containerOf(
    tester.element(find.byType(DinderApp)),
  ).read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home leads to host and back', (WidgetTester tester) async {
    await _open(tester, AppRoutes.home);
    expect(find.text('Dinder'), findsOneWidget);
    expect(_background(tester), DinderColors.light.groundShared);

    await tester.tap(find.text('Host a session'));
    await tester.pumpAndSettle();
    expect(_background(tester), DinderColors.light.groundHost);

    await tester.tap(find.text('Back to start'));
    await tester.pumpAndSettle();
    expect(find.text('I have a code'), findsOneWidget);
  });

  testWidgets('an invite link opens join with its code', (
    WidgetTester tester,
  ) async {
    await _open(tester, '/join/K7QM2X');
    expect(find.text('Join K7QM2X'), findsOneWidget);
    expect(_background(tester), DinderColors.light.groundGuest);
  });

  testWidgets('an unknown link offers a way home', (WidgetTester tester) async {
    await _open(tester, '/nowhere');
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Back to start'));
    await tester.pumpAndSettle();
    expect(find.text('Host a session'), findsOneWidget);
  });

  testWidgets('status bar icons suit the ground', (WidgetTester tester) async {
    await _open(tester, AppRoutes.home);
    expect(SystemChrome.latestStyle, SystemUiOverlayStyle.light);
    await _open(tester, AppRoutes.host);
    expect(SystemChrome.latestStyle, SystemUiOverlayStyle.dark);
  });

  testWidgets('follows the system dark theme', (WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _open(tester, AppRoutes.host);
    expect(_background(tester), DinderColors.dark.groundHost);
    expect(
      tester
          .renderObject<RenderParagraph>(find.text('Host a session'))
          .text
          .style
          ?.color,
      DinderColors.dark.onGroundHost,
    );
  });
}
