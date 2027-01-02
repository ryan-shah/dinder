import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app's real fonts. The test default is square blocks, which overflow where real text
/// fits.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final List<dynamic> families =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final dynamic family in families) {
    final FontLoader loader = FontLoader(family['family'] as String);
    for (final dynamic font in family['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  // The system supplies Roboto, for the Google Maps credit. Any real font will do here.
  await (FontLoader(
    'Roboto',
  )..addFont(rootBundle.load('assets/fonts/Figtree-Variable.ttf'))).load();
  await testMain();
}
