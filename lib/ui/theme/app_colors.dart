import 'package:flutter/material.dart';

/// Colors from `designs/ui/tokens.json`. `test/ui/theme_test.dart` keeps them in step.
const ColorScheme lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF1F35C7),
  onPrimary: Color(0xFFFFFFFF),
  secondary: Color(0xFFFFD84D),
  onSecondary: Color(0xFF0E1650),
  tertiary: Color(0xFFF34E35),
  onTertiary: Color(0xFF0E1650),
  error: Color(0xFFF34E35),
  onError: Color(0xFF0E1650),
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF0E1650),
  onSurfaceVariant: Color(0xFF4A5180),
  surfaceContainerHigh: Color(0xFFE8EBFF),
  surfaceContainerHighest: Color(0xFFEEF0FF),
  outline: Color(0xFF6B74AD),
  outlineVariant: Color(0xFFE8EBFF),
  inverseSurface: Color(0xFF0E1650),
  onInverseSurface: Color(0xFFFFFFFF),
);

const ColorScheme darkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFFFD84D),
  onPrimary: Color(0xFF0E1650),
  secondary: Color(0xFF4A60F0),
  onSecondary: Color(0xFFFFFFFF),
  tertiary: Color(0xFFF34E35),
  onTertiary: Color(0xFF0E1650),
  error: Color(0xFFF34E35),
  onError: Color(0xFF0E1650),
  surface: Color(0xFF18225C),
  onSurface: Color(0xFFFFFFFF),
  onSurfaceVariant: Color(0xFFBCC5F2),
  surfaceContainerHigh: Color(0xFF2C3880),
  surfaceContainerHighest: Color(0xFF0A1038),
  outline: Color(0xFF7F8CD6),
  outlineVariant: Color(0xFF2C3880),
  inverseSurface: Color(0xFFFFFFFF),
  onInverseSurface: Color(0xFF0E1650),
);

/// Screen grounds, plates and actions that [ColorScheme] can't express.
@immutable
class DinderColors extends ThemeExtension<DinderColors> {
  const DinderColors({
    required this.groundShared,
    required this.onGroundShared,
    required this.groundHost,
    required this.onGroundHost,
    required this.groundGuest,
    required this.onGroundGuest,
    required this.plateHost,
    required this.plateGuest,
    required this.plateOverlap,
    required this.plateRim,
    required this.nope,
    required this.onNope,
    required this.like,
    required this.onLike,
    required this.actionOnShared,
    required this.onActionOnShared,
    required this.actionOnColor,
    required this.onActionOnColor,
    required this.secondaryAction,
    required this.onSecondaryAction,
  });

  static const DinderColors light = DinderColors(
    groundShared: Color(0xFF1F35C7),
    onGroundShared: Color(0xFFFFFFFF),
    groundHost: Color(0xFFFFD84D),
    onGroundHost: Color(0xFF0E1650),
    groundGuest: Color(0xFFF34E35),
    onGroundGuest: Color(0xFF0E1650),
    plateHost: Color(0xFFFFD84D),
    plateGuest: Color(0xFFF34E35),
    plateOverlap: Color(0xFFFFFFFF),
    plateRim: Color(0xFF1F35C7),
    nope: Color(0xFF0E1650),
    onNope: Color(0xFFFFFFFF),
    like: Color(0xFF1F35C7),
    onLike: Color(0xFFFFFFFF),
    actionOnShared: Color(0xFFFFD84D),
    onActionOnShared: Color(0xFF0E1650),
    actionOnColor: Color(0xFF0E1650),
    onActionOnColor: Color(0xFFFFFFFF),
    secondaryAction: Color(0xFFFFFFFF),
    onSecondaryAction: Color(0xFF0E1650),
  );

  static const DinderColors dark = DinderColors(
    groundShared: Color(0xFF0A1038),
    onGroundShared: Color(0xFFFFFFFF),
    groundHost: Color(0xFF0A1038),
    onGroundHost: Color(0xFFFFFFFF),
    groundGuest: Color(0xFF0A1038),
    onGroundGuest: Color(0xFFFFFFFF),
    plateHost: Color(0xFFFFD84D),
    plateGuest: Color(0xFFF34E35),
    plateOverlap: Color(0xFFFFFFFF),
    plateRim: Color(0xFF4A60F0),
    nope: Color(0xFF2C3880),
    onNope: Color(0xFFFFFFFF),
    like: Color(0xFFFFD84D),
    onLike: Color(0xFF0E1650),
    actionOnShared: Color(0xFFFFD84D),
    onActionOnShared: Color(0xFF0E1650),
    actionOnColor: Color(0xFFFFD84D),
    onActionOnColor: Color(0xFF0E1650),
    secondaryAction: Color(0xFF18225C),
    onSecondaryAction: Color(0xFFFFFFFF),
  );

  final Color groundShared;
  final Color onGroundShared;
  final Color groundHost;
  final Color onGroundHost;
  final Color groundGuest;
  final Color onGroundGuest;
  final Color plateHost;
  final Color plateGuest;
  final Color plateOverlap;
  final Color plateRim;
  final Color nope;
  final Color onNope;
  final Color like;
  final Color onLike;
  final Color actionOnShared;
  final Color onActionOnShared;
  final Color actionOnColor;
  final Color onActionOnColor;
  final Color secondaryAction;
  final Color onSecondaryAction;

  static DinderColors of(BuildContext context) =>
      Theme.of(context).extension<DinderColors>()!;

  @override
  DinderColors copyWith({
    Color? groundShared,
    Color? onGroundShared,
    Color? groundHost,
    Color? onGroundHost,
    Color? groundGuest,
    Color? onGroundGuest,
    Color? plateHost,
    Color? plateGuest,
    Color? plateOverlap,
    Color? plateRim,
    Color? nope,
    Color? onNope,
    Color? like,
    Color? onLike,
    Color? actionOnShared,
    Color? onActionOnShared,
    Color? actionOnColor,
    Color? onActionOnColor,
    Color? secondaryAction,
    Color? onSecondaryAction,
  }) {
    return DinderColors(
      groundShared: groundShared ?? this.groundShared,
      onGroundShared: onGroundShared ?? this.onGroundShared,
      groundHost: groundHost ?? this.groundHost,
      onGroundHost: onGroundHost ?? this.onGroundHost,
      groundGuest: groundGuest ?? this.groundGuest,
      onGroundGuest: onGroundGuest ?? this.onGroundGuest,
      plateHost: plateHost ?? this.plateHost,
      plateGuest: plateGuest ?? this.plateGuest,
      plateOverlap: plateOverlap ?? this.plateOverlap,
      plateRim: plateRim ?? this.plateRim,
      nope: nope ?? this.nope,
      onNope: onNope ?? this.onNope,
      like: like ?? this.like,
      onLike: onLike ?? this.onLike,
      actionOnShared: actionOnShared ?? this.actionOnShared,
      onActionOnShared: onActionOnShared ?? this.onActionOnShared,
      actionOnColor: actionOnColor ?? this.actionOnColor,
      onActionOnColor: onActionOnColor ?? this.onActionOnColor,
      secondaryAction: secondaryAction ?? this.secondaryAction,
      onSecondaryAction: onSecondaryAction ?? this.onSecondaryAction,
    );
  }

  @override
  DinderColors lerp(DinderColors? other, double t) {
    if (other == null) return this;
    return DinderColors(
      groundShared: Color.lerp(groundShared, other.groundShared, t)!,
      onGroundShared: Color.lerp(onGroundShared, other.onGroundShared, t)!,
      groundHost: Color.lerp(groundHost, other.groundHost, t)!,
      onGroundHost: Color.lerp(onGroundHost, other.onGroundHost, t)!,
      groundGuest: Color.lerp(groundGuest, other.groundGuest, t)!,
      onGroundGuest: Color.lerp(onGroundGuest, other.onGroundGuest, t)!,
      plateHost: Color.lerp(plateHost, other.plateHost, t)!,
      plateGuest: Color.lerp(plateGuest, other.plateGuest, t)!,
      plateOverlap: Color.lerp(plateOverlap, other.plateOverlap, t)!,
      plateRim: Color.lerp(plateRim, other.plateRim, t)!,
      nope: Color.lerp(nope, other.nope, t)!,
      onNope: Color.lerp(onNope, other.onNope, t)!,
      like: Color.lerp(like, other.like, t)!,
      onLike: Color.lerp(onLike, other.onLike, t)!,
      actionOnShared: Color.lerp(actionOnShared, other.actionOnShared, t)!,
      onActionOnShared: Color.lerp(
        onActionOnShared,
        other.onActionOnShared,
        t,
      )!,
      actionOnColor: Color.lerp(actionOnColor, other.actionOnColor, t)!,
      onActionOnColor: Color.lerp(onActionOnColor, other.onActionOnColor, t)!,
      secondaryAction: Color.lerp(secondaryAction, other.secondaryAction, t)!,
      onSecondaryAction: Color.lerp(
        onSecondaryAction,
        other.onSecondaryAction,
        t,
      )!,
    );
  }
}
