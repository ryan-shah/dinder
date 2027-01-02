import 'dart:convert';
import 'dart:io';

import 'package:dinder/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Dart theme is written out by hand, so check it against the design tokens.
void main() {
  final Map<String, dynamic> tokens =
      jsonDecode(File('designs/ui/tokens.json').readAsStringSync())
          as Map<String, dynamic>;

  String hex(Color color) =>
      '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  for (final (String mode, ThemeData theme) in <(String, ThemeData)>[
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    test('$mode colors match tokens.json', () {
      final ColorScheme s = theme.colorScheme;
      final DinderColors e = theme.extension<DinderColors>()!;
      expect(theme.brightness.name, mode);
      expect(<String, String>{
        'primary': hex(s.primary),
        'onPrimary': hex(s.onPrimary),
        'secondary': hex(s.secondary),
        'onSecondary': hex(s.onSecondary),
        'tertiary': hex(s.tertiary),
        'onTertiary': hex(s.onTertiary),
        'error': hex(s.error),
        'onError': hex(s.onError),
        'surface': hex(s.surface),
        'onSurface': hex(s.onSurface),
        'onSurfaceVariant': hex(s.onSurfaceVariant),
        'surfaceContainerHigh': hex(s.surfaceContainerHigh),
        'surfaceContainerHighest': hex(s.surfaceContainerHighest),
        'outline': hex(s.outline),
        'outlineVariant': hex(s.outlineVariant),
        'inverseSurface': hex(s.inverseSurface),
        'onInverseSurface': hex(s.onInverseSurface),
      }, (tokens['colorScheme'] as Map<String, dynamic>)[mode]);
      expect(<String, String>{
        'groundShared': hex(e.groundShared),
        'onGroundShared': hex(e.onGroundShared),
        'groundHost': hex(e.groundHost),
        'onGroundHost': hex(e.onGroundHost),
        'groundGuest': hex(e.groundGuest),
        'onGroundGuest': hex(e.onGroundGuest),
        'plateHost': hex(e.plateHost),
        'plateGuest': hex(e.plateGuest),
        'plateOverlap': hex(e.plateOverlap),
        'plateRim': hex(e.plateRim),
        'nope': hex(e.nope),
        'onNope': hex(e.onNope),
        'like': hex(e.like),
        'onLike': hex(e.onLike),
        'actionOnShared': hex(e.actionOnShared),
        'onActionOnShared': hex(e.onActionOnShared),
        'actionOnColor': hex(e.actionOnColor),
        'onActionOnColor': hex(e.onActionOnColor),
        'secondaryAction': hex(e.secondaryAction),
        'onSecondaryAction': hex(e.onSecondaryAction),
      }, (tokens['themeExtension'] as Map<String, dynamic>)[mode]);
    });
  }

  test('type scale matches tokens.json', () {
    final TextTheme t = AppTheme.light().textTheme;
    final Map<String, dynamic> type = tokens['type'] as Map<String, dynamic>;
    final Map<String, dynamic> families =
        type['families'] as Map<String, dynamic>;
    final Map<String, TextStyle?> styles = <String, TextStyle?>{
      'displayLarge': t.displayLarge,
      'headlineLarge': t.headlineLarge,
      'headlineMedium': t.headlineMedium,
      'headlineSmall': t.headlineSmall,
      'titleLarge': t.titleLarge,
      'titleMedium': t.titleMedium,
      'titleSmall': t.titleSmall,
      'bodyLarge': t.bodyLarge,
      'bodyMedium': t.bodyMedium,
      'bodySmall': t.bodySmall,
      'labelLarge': t.labelLarge,
      'labelMedium': t.labelMedium,
      'labelSmall': t.labelSmall,
    };
    expect(<String>{...styles.keys, 'families'}, type.keys.toSet());
    styles.forEach((String name, TextStyle? style) {
      final Map<String, dynamic> token = type[name] as Map<String, dynamic>;
      expect(style!.fontFamily, families[token['family']], reason: name);
      expect(style.fontSize, token['size'], reason: name);
      expect(style.height, token['height'], reason: name);
      expect(style.fontWeight!.value, token['weight'], reason: name);
    });
  });

  test('layout and motion match tokens.json', () {
    expect(<String, num>{
      'xs': AppSpacing.xs,
      'sm': AppSpacing.sm,
      'md': AppSpacing.md,
      'lg': AppSpacing.lg,
      'xl': AppSpacing.xl,
      'xxl': AppSpacing.xxl,
    }, tokens['spacing']);
    expect(<String, num>{
      'field': AppRadii.field,
      'panel': AppRadii.panel,
      'card': AppRadii.card,
      'pill': AppRadii.pill,
    }, tokens['radii']);
    expect(<String, num>{
      'minTouchTarget': AppSizes.minTouchTarget,
      'buttonHeight': AppSizes.buttonHeight,
      'swipeButton': AppSizes.swipeButton,
      'swipeButtonActive': AppSizes.swipeButtonActive,
      'undoButton': AppSizes.undoButton,
      'cardPlate': AppSizes.cardPlate,
      'cardPlateRim': AppSizes.cardPlateRim,
      'listPlate': AppSizes.listPlate,
      'listPlateRim': AppSizes.listPlateRim,
      'wideBreakpoint': AppSizes.wideBreakpoint,
    }, tokens['sizes']);
    const Map<String, Curve> curves = <String, Curve>{
      'easeOut': Curves.easeOut,
      'easeOutBack': Curves.easeOutBack,
      'easeOutCubic': Curves.easeOutCubic,
    };
    final Map<String, dynamic> motion =
        tokens['motion'] as Map<String, dynamic>;
    expect(
      <String, Object?>{
        'pageMs': AppMotion.page.inMilliseconds,
        'progressMs': AppMotion.progress.inMilliseconds,
        'swipeExitMs': AppMotion.swipeExit.inMilliseconds,
        'swipeExitCurve': AppMotion.swipeExitCurve,
        'swipeCancelMs': AppMotion.swipeCancel.inMilliseconds,
        'swipeCancelCurve': AppMotion.swipeCancelCurve,
        'swipeThreshold': AppMotion.swipeThreshold,
        'swipeMaxRotationDegrees': AppMotion.swipeMaxRotationDegrees,
        'stampStart': AppMotion.stampStart,
        'matchPlatesMs': AppMotion.matchPlates.inMilliseconds,
        'matchPlatesCurve': AppMotion.matchPlatesCurve,
        'matchPhotoMs': AppMotion.matchPhoto.inMilliseconds,
        'reducedMotionFadeMs': AppMotion.reducedMotionFade.inMilliseconds,
      },
      <String, Object?>{
        for (final MapEntry<String, dynamic> e in motion.entries)
          e.key: curves[e.value] ?? e.value,
      },
    );
  });
}
