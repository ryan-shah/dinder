import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/place_parts.dart';
import 'package:flutter/material.dart';

/// Matched places with directions. Goes inside a `Panel`.
class MatchList extends StatelessWidget {
  const MatchList({required this.places, this.onDetails, super.key});

  final List<Restaurant> places;
  final ValueChanged<Restaurant>? onDetails;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const GoogleMapsCredit(),
      for (final (int i, Restaurant place) in places.indexed) ...<Widget>[
        if (i > 0)
          Divider(
            height: 2,
            thickness: 2,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        _MatchRow(
          key: ValueKey<String>(place.id),
          place: place,
          onDetails: onDetails,
        ),
      ],
    ],
  );
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.place, required this.onDetails, super.key});

  final Restaurant place;
  final ValueChanged<Restaurant>? onDetails;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onDetails == null ? null : () => onDetails!(place),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          spacing: 14,
          children: <Widget>[
            PhotoPlate(
              place: place,
              size: AppSizes.listPlate,
              rim: AppSizes.listPlateRim,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    place.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: appTextTheme.titleSmall!.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  PlaceSummary(
                    place: place,
                    style: appTextTheme.labelSmall!,
                    color: scheme.onSurface,
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      children: <Widget>[
                        SmallButton(
                          label: 'Directions',
                          semanticLabel: 'Directions to ${place.name}',
                          onPressed: () => openLink(place.directionsUri),
                        ),
                        if (place.photos.isEmpty)
                          Text(
                            'No photo',
                            style: appTextTheme.bodySmall!.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          )
                        else
                          PhotoCredit(photo: place.photos.first),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
