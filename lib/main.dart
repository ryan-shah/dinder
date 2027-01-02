import 'package:dinder/app.dart';
import 'package:dinder/app_config.dart';
import 'package:dinder/data/live/firebase_setup.dart';
import 'package:dinder/data/live/live_overrides.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  if (!demoMode) await setUpFirebase();
  runApp(
    ProviderScope(
      overrides: demoMode ? const [] : liveOverrides(),
      child: const DinderApp(),
    ),
  );
}
