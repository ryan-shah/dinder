import 'dart:math';

import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/features/session/swipe_view.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/panels.dart';
import 'package:dinder/ui/widgets/place_parts.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';

/// Photos on the details screen. Each one is billed, so they load only here.
const int _detailPhotos = 3;

/// The full name, up to three photos, hours and address.
class DetailsView extends StatelessWidget {
  /// From the deck, where they can still swipe.
  const DetailsView.deck({
    required this.place,
    required this.onClose,
    required ValueChanged<bool> this.onSwipe,
    required this.onUndo,
    super.key,
  });

  /// From the match list.
  const DetailsView.match({
    required this.place,
    required this.onClose,
    super.key,
  }) : onSwipe = null,
       onUndo = null;

  final Restaurant place;
  final VoidCallback onClose;
  final ValueChanged<bool>? onSwipe;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<bool>? swipe = onSwipe;
    return FlowPage(
      ground: Ground.host,
      actions: <Widget>[
        if (swipe != null)
          SwipeButtons(
            // The page already pads its buttons.
            padding: EdgeInsets.zero,
            onNope: () => swipe(false),
            onUndo: onUndo,
            onLike: () => swipe(true),
          )
        else ...<Widget>[
          FilledButton(
            onPressed: () => openLink(place.directionsUri),
            child: const Text('Get directions'),
          ),
          SecondaryButton(label: 'Back to matches', onPressed: onClose),
        ],
      ],
      children: <Widget>[
        _PhotoCluster(place: place, onClose: onClose),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Panel(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                CreditRow(place: place, photoCount: _detailPhotos),
                const SizedBox(height: 6),
                Semantics(
                  header: true,
                  child: Text(
                    place.name,
                    style: appTextTheme.titleLarge!.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FactChips(place: place),
                const SizedBox(height: 14),
                PlaceTable(place: place),
                if (swipe != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: SmallButton(
                      label: 'Open in Google Maps',
                      outlined: true,
                      onPressed: () => openLink(place.mapsUri),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One big plate running off the corner, with up to two small ones beside it.
class _PhotoCluster extends StatelessWidget {
  const _PhotoCluster({required this.place, required this.onClose});

  final Restaurant place;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final double scale =
        min(MediaQuery.sizeOf(context).width, flowColumnWidth) / 390;
    return SizedBox(
      height: 292 * scale,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: -34 * scale,
            top: -10 * scale,
            child: PhotoPlate(place: place, size: 290 * scale, rim: 12),
          ),
          for (int i = 1; i < min(place.photos.length, _detailPhotos); i++)
            Positioned(
              left: 244 * scale,
              top: (i == 1 ? 18 : 156) * scale,
              child: PhotoPlate(
                place: place,
                photoIndex: i,
                size: 126 * scale,
                rim: 7,
              ),
            ),
          Positioned(
            left: 16,
            top: 16,
            child: RoundIconButton(
              glyph: StrokeGlyph.close,
              label: 'Close details',
              onPressed: onClose,
            ),
          ),
        ],
      ),
    );
  }
}

/// The other photos, for the wide layout, which already shows everything else.
Future<void> showMorePhotos(
  BuildContext context,
  Restaurant place,
) => showDialog<void>(
  context: context,
  builder: (BuildContext context) => Dialog(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.lg,
        children: <Widget>[
          Text(
            place.name,
            textAlign: TextAlign.center,
            style: appTextTheme.titleMedium,
          ),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.lg,
            children: <Widget>[
              for (int i = 1; i < min(place.photos.length, _detailPhotos); i++)
                Column(
                  children: <Widget>[
                    PhotoPlate(place: place, photoIndex: i, size: 280, rim: 12),
                    PhotoCredit(photo: place.photos[i]),
                  ],
                ),
            ],
          ),
          const GoogleMapsCredit(),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  ),
);
