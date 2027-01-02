import 'package:dinder/data/providers.dart';
import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/ui/theme/detail_colors.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openLink(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// A place's photo on a round plate, or its initials when there is no photo.
class PhotoPlate extends ConsumerWidget {
  const PhotoPlate({
    required this.place,
    required this.size,
    required this.rim,
    this.photoIndex = 0,
    this.rimColor,
    super.key,
  });

  final Restaurant place;
  final double size;
  final double rim;
  final int photoIndex;
  final Color? rimColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(rim),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: rimColor ?? DinderColors.of(context).plateRim,
      ),
      child: ClipOval(
        child: photoIndex < place.photos.length
            ? _photo(context, ref, place.photos[photoIndex])
            : _initials(),
      ),
    );
  }

  Widget _photo(BuildContext context, WidgetRef ref, PlacePhoto photo) {
    return ref
        .watch(photoUriProvider(photo))
        .when(
          data: (Uri uri) => Image(
            image: uri.isScheme('asset')
                ? AssetImage(uri.path)
                : NetworkImage(uri.toString()) as ImageProvider,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            semanticLabel: 'Photo of ${place.name}',
            errorBuilder: (_, _, _) => _initials(),
          ),
          loading: () => ColoredBox(color: DetailColors.of(context).skeleton),
          error: (_, _) => _initials(),
        );
  }

  Widget _initials() => ColoredBox(
    color: const Color(0xFFF34E35),
    child: Center(
      child: ExcludeSemantics(
        child: Text(
          place.initials,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: displayFont,
            fontSize: size * (size > 150 ? .49 : .386),
            height: 1,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

/// "Photo: Dana R.", linked to the photo on Google Maps.
class PhotoCredit extends StatelessWidget {
  const PhotoCredit({
    required this.photo,
    this.prefix = 'Photo: ',
    this.color,
    super.key,
  });

  final PlacePhoto photo;
  final String prefix;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color ink = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => openLink(photo.sourceUri),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            '$prefix${photo.author}',
            style: appTextTheme.bodySmall!.copyWith(
              color: ink,
              decoration: TextDecoration.underline,
              decorationColor: ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Required beside any place content from Google.
class GoogleMapsCredit extends StatelessWidget {
  const GoogleMapsCredit({this.color, super.key});

  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    'Google Maps',
    textAlign: TextAlign.end,
    style: appTextTheme.bodySmall!.copyWith(
      // Google asks for Roboto.
      fontFamily: 'Roboto',
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

/// The line under a photo: who took it, and where the details come from.
class CreditRow extends StatelessWidget {
  const CreditRow({
    required this.place,
    this.photoCount = 1,
    this.color,
    super.key,
  });

  final Restaurant place;

  /// How many of the place's photos are on screen.
  final int photoCount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final List<PlacePhoto> shown = place.photos.take(photoCount).toList();
    final TextStyle plain = appTextTheme.bodySmall!.copyWith(
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return SizedBox(
      width: double.infinity,
      // The Google Maps credit drops to its own line when there is no room.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        children: <Widget>[
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: switch (shown.length) {
              0 => <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('No photo available', style: plain),
                ),
              ],
              1 => <Widget>[PhotoCredit(photo: shown.single, color: color)],
              _ => <Widget>[
                Text('Photos:', style: plain),
                for (final PlacePhoto photo in shown)
                  PhotoCredit(photo: photo, prefix: '', color: color),
              ],
            },
          ),
          GoogleMapsCredit(color: color),
        ],
      ),
    );
  }
}

/// Cuisine comes first and stands out, because most photos don't show the food.
class FactChips extends StatelessWidget {
  const FactChips({required this.place, super.key});

  final Restaurant place;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double? rating = place.rating;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        if (place.cuisine case final String cuisine)
          _Chip(
            label: cuisine,
            background: scheme.primary,
            foreground: scheme.onPrimary,
          ),
        if (rating != null)
          _Chip(
            star: true,
            label: place.ratingCount == null
                ? '$rating'
                : '$rating (${place.ratingCount})',
          ),
        for (final String fact in <String?>[
          place.price,
          place.distance,
          place.openStatus,
        ].nonNulls)
          _Chip(label: fact),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    this.star = false,
    this.background,
    this.foreground,
  });

  final String label;
  final bool star;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color ink = foreground ?? scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: background ?? scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
      ),
      child: star
          ? _StarText(label, style: appTextTheme.labelSmall!, color: ink)
          : Text(label, style: appTextTheme.labelSmall!.copyWith(color: ink)),
    );
  }
}

/// A star drawn as an icon, because the bundled font has no star character.
class _StarText extends StatelessWidget {
  const _StarText(this.text, {required this.style, required this.color});

  final String text;
  final TextStyle style;
  final Color color;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: <InlineSpan>[
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Icon(
            Icons.star_rounded,
            size: style.fontSize! * 1.15,
            color: color,
            semanticLabel: 'Rated',
          ),
        ),
        TextSpan(text: ' $text'),
      ],
    ),
    style: style.copyWith(color: color),
  );
}

/// One line of facts, such as "4.6, Noodles, $$, 0.6 mi".
class PlaceSummary extends StatelessWidget {
  const PlaceSummary({
    required this.place,
    required this.style,
    required this.color,
    super.key,
  });

  final Restaurant place;
  final TextStyle style;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String rest = <String?>[
      if (place.rating != null) '${place.rating}',
      place.cuisine,
      place.price,
      place.distance,
    ].nonNulls.join(', ');
    return place.rating == null
        ? Text(rest, style: style.copyWith(color: color))
        : _StarText(rest, style: style, color: color);
  }
}

/// Today's hours and the address, each on a ruled line. Missing ones are left out.
class PlaceTable extends StatelessWidget {
  const PlaceTable({required this.place, super.key});

  final Restaurant place;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextStyle style = appTextTheme.bodyMedium!.copyWith(
      fontSize: 16,
      color: scheme.onSurface,
    );
    return Column(
      children: <Widget>[
        for (final (String label, String? value) in <(String, String?)>[
          ('Today', place.todayHours),
          ('Address', place.address),
        ])
          if (value != null)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: scheme.outlineVariant, width: 2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.lg,
                children: <Widget>[
                  Text(
                    label,
                    style: style.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Expanded(
                    child: Text(value, style: style, textAlign: TextAlign.end),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
