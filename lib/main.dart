import 'package:dinder/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    for (final (String font, String file) in const <(String, String)>[
      ('Bowlby One', 'assets/fonts/BowlbyOne-OFL.txt'),
      ('Figtree', 'assets/fonts/Figtree-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks(<String>[
        font,
      ], await rootBundle.loadString(file));
    }
  });
  runApp(const ProviderScope(child: DinderApp()));
}
