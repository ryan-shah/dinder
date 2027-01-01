import 'package:flutter/material.dart';

const String displayFont = 'Bowlby One';
const String bodyFont = 'Figtree';

/// Type scale from `designs/ui/tokens.json`. Letter spacing is set to zero so the
/// Material defaults don't leak in.
const TextTheme appTextTheme = TextTheme(
  displayLarge: TextStyle(
    fontFamily: displayFont,
    fontSize: 62,
    height: 1.0,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  ),
  headlineLarge: TextStyle(
    fontFamily: displayFont,
    fontSize: 44,
    height: 1.06,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  ),
  headlineMedium: TextStyle(
    fontFamily: displayFont,
    fontSize: 40,
    height: 1.06,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  ),
  headlineSmall: TextStyle(
    fontFamily: displayFont,
    fontSize: 36,
    height: 1.06,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  ),
  titleLarge: TextStyle(
    fontFamily: displayFont,
    fontSize: 28,
    height: 1.06,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  ),
  titleMedium: TextStyle(
    fontFamily: displayFont,
    fontSize: 25,
    height: 1.12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  ),
  titleSmall: TextStyle(
    fontFamily: displayFont,
    fontSize: 19,
    height: 1.12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  ),
  bodyLarge: TextStyle(
    fontFamily: bodyFont,
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  ),
  bodyMedium: TextStyle(
    fontFamily: bodyFont,
    fontSize: 17,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  ),
  bodySmall: TextStyle(
    fontFamily: bodyFont,
    fontSize: 13,
    height: 1.38,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  ),
  labelLarge: TextStyle(
    fontFamily: bodyFont,
    fontSize: 19,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
  ),
  labelMedium: TextStyle(
    fontFamily: bodyFont,
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
  ),
  labelSmall: TextStyle(
    fontFamily: bodyFont,
    fontSize: 15,
    height: 1.33,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  ),
);
