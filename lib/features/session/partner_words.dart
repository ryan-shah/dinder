import 'package:dinder/domain/session.dart';

/// Sentences about the partner that still read well when they gave no name.
extension PartnerWords on Session {
  /// "Sam is" or "They’re".
  String get partnerIs =>
      partner?.name == null ? 'They’re' : '${partner!.name} is';

  String get partnerLeft =>
      partner?.name == null ? 'They left' : '${partner!.name} left';

  /// "You and Sam both" or "You both".
  String get youBoth =>
      partner?.name == null ? 'You both' : 'You and ${partner!.name} both';
}

String matchCount(int count) => count == 1 ? '1 match' : '$count matches';
