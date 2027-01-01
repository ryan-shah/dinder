import 'package:dinder/ui/theme/app_colors.dart';
import 'package:dinder/ui/theme/app_text_theme.dart';
import 'package:dinder/ui/theme/tokens.dart';
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(lightColorScheme, DinderColors.light);

  static ThemeData dark() => _build(darkColorScheme, DinderColors.dark);

  static ThemeData _build(ColorScheme scheme, DinderColors colors) {
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.groundShared,
      fontFamily: bodyFont,
      textTheme: appTextTheme,
      extensions: <ThemeExtension<dynamic>>[colors],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: const StadiumBorder(),
          textStyle: appTextTheme.labelLarge,
        ),
      ),
    );
  }
}
