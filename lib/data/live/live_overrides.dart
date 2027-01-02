import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dinder/data/live/live_api.dart';
import 'package:dinder/data/live/live_location_repository.dart';
import 'package:dinder/data/live/live_restaurant_repository.dart';
import 'package:dinder/data/live/live_session_repository.dart';
import 'package:dinder/data/providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Swaps every fake for its live version. Firebase must be set up first.
List<Override> liveOverrides() {
  final LiveApi api = LiveApi(
    FirebaseAuth.instance,
    FirebaseFunctions.instance,
  );
  const LiveLocationRepository location = LiveLocationRepository();
  final LiveSessionRepository sessions = LiveSessionRepository(
    FirebaseFirestore.instance,
    api,
    location,
  );
  return <Override>[
    isDemoProvider.overrideWithValue(false),
    sessionRepositoryProvider.overrideWithValue(sessions),
    restaurantRepositoryProvider.overrideWithValue(
      LiveRestaurantRepository(api),
    ),
    locationRepositoryProvider.overrideWithValue(location),
    offlineProvider.overrideWith((Ref ref) {
      void changed() => ref.invalidateSelf();
      sessions.offline.addListener(changed);
      ref.onDispose(() => sessions.offline.removeListener(changed));
      return sessions.offline.value;
    }),
  ];
}
