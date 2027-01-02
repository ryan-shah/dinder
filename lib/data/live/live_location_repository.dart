import 'package:dinder/domain/repositories.dart';
import 'package:geolocator/geolocator.dart';

class LiveLocationRepository implements LocationRepository {
  const LiveLocationRepository();

  @override
  Future<void> ensureAllowed() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationDeniedException();
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationDeniedException();
    }
  }

  /// Where the phone is, to about a street. Throws [LocationDeniedException].
  Future<({double lat, double lng})> current() async {
    await ensureAllowed();
    try {
      final Position at = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (lat: at.latitude, lng: at.longitude);
    } on Exception {
      // No fix, or a browser that blocks it. Typing a place still works.
      throw const LocationDeniedException();
    }
  }
}
