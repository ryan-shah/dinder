import 'package:dinder/data/live/live_api.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/restaurant.dart';

class LiveRestaurantRepository implements RestaurantRepository {
  const LiveRestaurantRepository(this._api);

  final LiveApi _api;

  @override
  Future<List<Restaurant>> getCards(
    String sessionId,
    List<String> placeIds,
  ) async {
    final Map<String, dynamic> answer = await _api.call(
      'getCards',
      <String, Object?>{'sessionId': sessionId},
    );
    return <Restaurant>[
      for (final Object? card in answer['cards'] as List<Object?>)
        restaurantFrom(plainMap(card)),
    ];
  }

  @override
  Future<Uri> photoUri(PlacePhoto photo) async {
    final Map<String, dynamic> answer = await _api.call(
      'getPhoto',
      <String, Object?>{'name': photo.id},
    );
    return Uri.parse(answer['uri'] as String);
  }
}

Restaurant restaurantFrom(Map<String, dynamic> card) => Restaurant(
  id: card['id'] as String,
  name: card['name'] as String,
  mapsUri: Uri.parse(card['mapsUri'] as String),
  directionsUri: Uri.parse(card['directionsUri'] as String),
  cuisine: card['cuisine'] as String?,
  rating: (card['rating'] as num?)?.toDouble(),
  ratingCount: (card['ratingCount'] as num?)?.toInt(),
  priceLevel: (card['priceLevel'] as num?)?.toInt(),
  distanceMiles: (card['distanceMiles'] as num?)?.toDouble(),
  openStatus: card['openStatus'] as String?,
  todayHours: card['todayHours'] as String?,
  address: card['address'] as String?,
  photos: <PlacePhoto>[
    for (final Map<String, dynamic> photo
        in (card['photos'] as List<Object?>).map(plainMap))
      PlacePhoto(
        id: photo['id'] as String,
        author: photo['author'] as String,
        sourceUri: Uri.parse(photo['sourceUri'] as String),
      ),
  ],
);
