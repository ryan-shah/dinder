import 'dart:math';

import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/features/session/partner_words.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/place_parts.dart';
import 'package:flutter/material.dart';

/// "You matched!" The two plates slide together and the photo appears where they overlap.
class MatchView extends StatefulWidget {
  const MatchView({
    required this.session,
    required this.place,
    required this.onKeepSwiping,
    required this.onSeeMatches,
    super.key,
  });

  final Session session;
  final Restaurant place;

  /// Null after the last card.
  final VoidCallback? onKeepSwiping;
  final VoidCallback onSeeMatches;

  @override
  State<MatchView> createState() => _MatchViewState();
}

class _MatchViewState extends State<MatchView>
    with SingleTickerProviderStateMixin {
  static final Duration _total = AppMotion.matchPlates + AppMotion.matchPhoto;
  static final double _platesEnd =
      AppMotion.matchPlates.inMilliseconds / _total.inMilliseconds;

  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: _total,
  );
  late final Animation<double> _plates = CurvedAnimation(
    parent: _animation,
    curve: Interval(0, _platesEnd, curve: AppMotion.matchPlatesCurve),
  );
  late final Animation<double> _photo = CurvedAnimation(
    parent: _animation,
    curve: Interval(_platesEnd, 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 1;
    } else if (_animation.isDismissed) {
      _animation.forward();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int count = widget.session.matchIds.length;
    final String see = switch (count) {
      1 => 'See your match',
      2 => 'See both matches',
      _ => 'See all $count matches',
    };
    final Color ink = DinderColors.of(context).onGroundShared;
    return FlowPage(
      ground: Ground.shared,
      actions: <Widget>[
        if (widget.onKeepSwiping case final VoidCallback keep) ...<Widget>[
          FilledButton(onPressed: keep, child: const Text('Keep swiping')),
          SecondaryButton(label: see, onPressed: widget.onSeeMatches),
        ] else
          FilledButton(onPressed: widget.onSeeMatches, child: Text(see)),
      ],
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(22, AppSpacing.xl, 22, 0),
          child: Semantics(
            liveRegion: true,
            child: GroundText(
              'You matched!',
              (TextTheme t) => t.headlineLarge,
              header: true,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
          child: GroundText(
            '${widget.session.youBoth} said yes.',
            (TextTheme t) => t.bodyMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        _art(context),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              CreditRow(place: widget.place, color: ink),
              GroundText(widget.place.name, (TextTheme t) => t.titleMedium),
              const SizedBox(height: 6),
              PlaceSummary(
                place: widget.place,
                style: appTextTheme.bodyMedium!,
                color: ink,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _art(BuildContext context) {
    final DinderColors colors = DinderColors.of(context);
    final bool host = widget.session.role == SessionRole.host;
    final double scale = min(
      min(MediaQuery.sizeOf(context).width, flowColumnWidth) / 390,
      MediaQuery.sizeOf(context).height * .45 / 312,
    );
    Widget plate(Color color) => Container(
      width: 296,
      height: 296,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return SizedBox(
      height: 312 * scale,
      child: FittedBox(
        child: SizedBox(
          width: 390,
          height: 312,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (BuildContext context, _) {
              final double away = (1 - _plates.value) * 240;
              return Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned(
                    left: -70 - away,
                    top: 10,
                    child: plate(colors.plateHost),
                  ),
                  Positioned(
                    right: -70 - away,
                    top: 10,
                    child: plate(colors.plateGuest),
                  ),
                  Positioned(
                    left: 77,
                    top: 40,
                    child: Opacity(
                      opacity: _photo.value,
                      child: PhotoPlate(
                        place: widget.place,
                        size: 236,
                        rim: 12,
                        rimColor: colors.plateOverlap,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    top: 22,
                    child: _NameTag(host ? 'You' : widget.session.partnerName),
                  ),
                  Positioned(
                    right: 16,
                    top: 22,
                    child: _NameTag(host ? widget.session.partnerName : 'You'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NameTag extends StatelessWidget {
  const _NameTag(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textScaler: TextScaler.noScaling,
          style: appTextTheme.labelMedium!.copyWith(
            color: scheme.onInverseSurface,
          ),
        ),
      ),
    );
  }
}
