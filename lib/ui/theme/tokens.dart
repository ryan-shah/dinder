import 'package:flutter/animation.dart';

// Layout and motion values from `designs/ui/tokens.json`.

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadii {
  static const double field = 18;
  static const double panel = 32;
  static const double card = 36;
  static const double pill = 999;
}

abstract final class AppSizes {
  static const double minTouchTarget = 44;
  static const double buttonHeight = 62;
  static const double swipeButton = 88;
  static const double swipeButtonActive = 100;
  static const double undoButton = 56;
  static const double cardPlate = 306;
  static const double cardPlateRim = 14;
  static const double listPlate = 88;
  static const double listPlateRim = 5;
  static const double wideBreakpoint = 1000;
}

abstract final class AppMotion {
  static const Duration page = Duration(milliseconds: 250);
  static const Duration progress = Duration(milliseconds: 200);
  static const Duration swipeExit = Duration(milliseconds: 220);
  static const Curve swipeExitCurve = Curves.easeOut;
  static const Duration swipeCancel = Duration(milliseconds: 260);
  static const Curve swipeCancelCurve = Curves.easeOutBack;
  static const double swipeThreshold = 0.3;
  static const double swipeMaxRotationDegrees = 9;
  static const double stampStart = 0.1;
  static const Duration matchPlates = Duration(milliseconds: 450);
  static const Curve matchPlatesCurve = Curves.easeOutCubic;
  static const Duration matchPhoto = Duration(milliseconds: 200);
  static const Duration reducedMotionFade = Duration(milliseconds: 120);
}
