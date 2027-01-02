import 'package:dinder/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Whose screen it is. Dark theme uses the same night color for all three.
enum Ground { shared, host, guest }

/// A scaffold on one of the grounds, with text and main buttons colored to suit it.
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
    final bool darkGround =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark;
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          bodyColor: foreground,
          displayColor: foreground,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: theme.filledButtonTheme.style!.copyWith(
            backgroundColor: WidgetStatePropertyAll<Color>(
              ground == Ground.shared
                  ? colors.actionOnShared
                  : colors.actionOnColor,
            ),
            foregroundColor: WidgetStatePropertyAll<Color>(
              ground == Ground.shared
                  ? colors.onActionOnShared
                  : colors.onActionOnColor,
            ),
          ),
        ),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        // Status bar icons must suit the ground, not the light or dark theme.
        value: darkGround
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: background,
          body: SafeArea(child: child),
        ),
      ),
    );
  }
}
