import 'package:dinder/data/fake/demo_options.dart';
import 'package:dinder/data/fake/fake_repositories.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Everything is fake until Phase 4, which will use live versions unless `demoMode` is set.

final Provider<SessionRepository> sessionRepositoryProvider =
    Provider<SessionRepository>((Ref ref) {
      final FakeSessionRepository repository = FakeSessionRepository(
        () => ref.read(demoOptionsProvider),
      );
      ref.onDispose(repository.dispose);
      return repository;
    });

final Provider<RestaurantRepository> restaurantRepositoryProvider =
    Provider<RestaurantRepository>(
      (Ref ref) => const FakeRestaurantRepository(),
    );

final Provider<LocationRepository> locationRepositoryProvider =
    Provider<LocationRepository>(
      (Ref ref) => FakeLocationRepository(() => ref.read(demoOptionsProvider)),
    );

final Provider<bool> offlineProvider = Provider<bool>(
  (Ref ref) => ref.watch(demoOptionsProvider).offline,
);

/// Riverpod retries failures by default. A missing session stays missing, and place and photo calls
/// will cost money, so people retry those themselves.
Duration? _never(int count, Object error) => null;

final sessionProvider = StreamProvider.autoDispose.family<Session, String>(
  (Ref ref, String id) => ref.watch(sessionRepositoryProvider).watch(id),
  retry: _never,
);

/// The deck's details by place ID. Fetched again only when the deck changes.
final cardsProvider = FutureProvider.autoDispose
    .family<Map<String, Restaurant>, String>((Ref ref, String id) async {
      final List<String> placeIds = ref.watch(
        sessionProvider(id).select(
          (AsyncValue<Session> s) => s.value?.placeIds ?? const <String>[],
        ),
      );
      if (placeIds.isEmpty) return const <String, Restaurant>{};
      final List<Restaurant> cards = await ref
          .watch(restaurantRepositoryProvider)
          .getCards(placeIds);
      return <String, Restaurant>{for (final Restaurant r in cards) r.id: r};
    }, retry: _never);

final photoUriProvider = FutureProvider.autoDispose.family<Uri, PlacePhoto>(
  (Ref ref, PlacePhoto photo) =>
      ref.watch(restaurantRepositoryProvider).photoUri(photo),
  retry: _never,
);

/// A link that opens the join screen with the code filled in.
Uri inviteLink(String code) {
  final Uri base = kIsWeb
      ? Uri(
          scheme: Uri.base.scheme,
          host: Uri.base.host,
          port: Uri.base.port,
          path: Uri.base.path,
        )
      : Uri.parse('https://ryan-shah.github.io/dinder/');
  return base.replace(fragment: '/join/$code');
}
