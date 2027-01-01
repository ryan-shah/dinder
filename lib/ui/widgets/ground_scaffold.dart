import 'package:dinder/ui/theme/theme.dart';
import 'package:flutter/material.dart';

/// Whose screen it is. Dark theme uses the same night color for all three.
enum Ground { shared, host, guest }

/// A scaffold on one of the grounds, with text colored to suit it.
class GroundScaffold extends StatelessWidget {
  const GroundScaffold({required this.ground, required this.child, super.key});

  final Ground ground;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DinderColors colors = DinderColors.of(context);
    final (Color background, Color foreground) = switch (ground) {
      Ground.shared => (colors.groundShared, colors.onGroundShared),
      Ground.host => (colors.groundHost, colors.onGroundHost),
      Ground.guest => (colors.groundGuest, colors.onGroundGuest),
    };
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          bodyColor: foreground,
          displayColor: foreground,
        ),
      ),
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(child: child),
      ),
    );
  }
}
