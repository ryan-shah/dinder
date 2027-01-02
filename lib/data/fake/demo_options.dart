import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the simulated partner behaves.
enum PartnerStyle {
  swipesAlong('Swipes along'),
  slow('Takes ages'),
  likesNothing('Likes nothing'),
  leavesPartway('Leaves partway');

  const PartnerStyle(this.label);
  final String label;
}

/// Switches for reaching every screen without a backend.
@immutable
class DemoOptions {
  const DemoOptions({
    this.partner = PartnerStyle.swipesAlong,
    this.locationDenied = false,
    this.offline = false,
    this.noPlaces = false,
    this.rateLimited = false,
  });

  final PartnerStyle partner;
  final bool locationDenied;
  final bool offline;
  final bool noPlaces;

  /// Google won't find any more places today.
  final bool rateLimited;

  DemoOptions copyWith({
    PartnerStyle? partner,
    bool? locationDenied,
    bool? offline,
    bool? noPlaces,
    bool? rateLimited,
  }) => DemoOptions(
    partner: partner ?? this.partner,
    locationDenied: locationDenied ?? this.locationDenied,
    offline: offline ?? this.offline,
    noPlaces: noPlaces ?? this.noPlaces,
    rateLimited: rateLimited ?? this.rateLimited,
  );
}

class DemoOptionsNotifier extends Notifier<DemoOptions> {
  @override
  DemoOptions build() => const DemoOptions();

  void set(DemoOptions options) => state = options;
}

final NotifierProvider<DemoOptionsNotifier, DemoOptions> demoOptionsProvider =
    NotifierProvider<DemoOptionsNotifier, DemoOptions>(DemoOptionsNotifier.new);

/// Codes that fail on purpose. Any other well-formed code joins.
abstract final class DemoCodes {
  static const String unknown = 'NOPE22';
  static const String expired = 'GONE22';
  static const String full = 'FULL22';
}
