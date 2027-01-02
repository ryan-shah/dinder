import 'package:flutter/material.dart';

/// Small decorative colors from the mockups in `designs/ui/html` that have no token.
@immutable
class DetailColors {
  const DetailColors._({
    required this.pill,
    required this.progressTrack,
    required this.progressTrackOnShared,
    required this.cardBack,
    required this.cardBackPlate,
    required this.skeleton,
    required this.ghostButton,
    required this.joinPlate,
    required this.otherPlate,
    required this.emptyPlate,
  });

  static const DetailColors _light = DetailColors._(
    pill: Color(0xFF0E1650),
    progressTrack: Color(0xFFFFFFFF),
    progressTrackOnShared: Color(0xFF5063DD),
    cardBack: Color(0xFFFFF3C2),
    cardBackPlate: Color(0xFFF6DC7E),
    skeleton: Color(0xFFE3E7FB),
    ghostButton: Color(0xFFFFF3C2),
    joinPlate: Color(0xFFFF8A6B),
    otherPlate: Color(0xFF1F35C7),
    emptyPlate: Color(0xFFFFFFFF),
  );

  static const DetailColors _dark = DetailColors._(
    pill: Color(0xFF18225C),
    progressTrack: Color(0xFF2C3880),
    progressTrackOnShared: Color(0xFF2C3880),
    cardBack: Color(0xFF121B4C),
    cardBackPlate: Color(0xFF1D2864),
    skeleton: Color(0xFF2C3880),
    ghostButton: Color(0xFF18225C),
    joinPlate: Color(0xFFF34E35),
    otherPlate: Color(0xFF8C9BFF),
    emptyPlate: Color(0xFFDFE4FF),
  );

  /// Cutlery, faces and ring lines, which stay navy in both themes.
  static const Color ink = Color(0xFF0E1650);
  static const Color crumb = Color(0xFFC98F2B);
  static const Color skeletonMark = Color(0xFF7F8CD6);

  /// Background of the Done button. Its text is white.
  final Color pill;
  final Color progressTrack;
  final Color progressTrackOnShared;
  final Color cardBack;
  final Color cardBackPlate;
  final Color skeleton;
  final Color ghostButton;
  final Color joinPlate;

  /// A stranger's plate, on the "Table's full" screen.
  final Color otherPlate;
  final Color emptyPlate;

  static DetailColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}
