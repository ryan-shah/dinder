import 'package:flutter/foundation.dart';

/// A photo of a place. The image itself is fetched separately, because each one costs money.
@immutable
class PlacePhoto {
  const PlacePhoto({
    required this.id,
    required this.author,
    required this.sourceUri,
  });

  final String id;
  final String author;

  /// The photo on Google Maps, which the author credit must link to.
  final Uri sourceUri;
}

/// A place on a card. Google can leave out most fields, so everything but the name is optional.
@immutable
class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.mapsUri,
    required this.directionsUri,
    this.cuisine,
    this.rating,
    this.ratingCount,
    this.priceLevel,
    this.distanceMiles,
    this.openStatus,
    this.todayHours,
    this.address,
    this.photos = const <PlacePhoto>[],
  });

  final String id;
  final String name;
  final Uri mapsUri;
  final Uri directionsUri;
  final String? cuisine;
  final double? rating;
  final int? ratingCount;

  /// 1 to 4, shown as `$` to `$$$$`.
  final int? priceLevel;
  final double? distanceMiles;

  /// Such as "Open until 10 PM".
  final String? openStatus;

  /// Such as "11 AM to 10 PM".
  final String? todayHours;
  final String? address;
  final List<PlacePhoto> photos;

  String? get price => priceLevel == null ? null : r'$' * priceLevel!;

  String? get distance =>
      distanceMiles == null ? null : '${distanceMiles!.toStringAsFixed(1)} mi';

  /// Shown on the plate when there is no photo: "The Copper Fig" gives "CF".
  String get initials {
    final RegExp startsWithWord = RegExp(r'^[\p{L}\p{N}]', unicode: true);
    final List<String> words = name
        .split(RegExp(r'\s+'))
        .where(startsWithWord.hasMatch)
        .toList();
    if (words.length > 1 && words.first.toLowerCase() == 'the') {
      words.removeAt(0);
    }
    return words
        .take(2)
        .map((String w) => String.fromCharCode(w.runes.first).toUpperCase())
        .join();
  }
}
