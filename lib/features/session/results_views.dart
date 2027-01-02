import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/features/session/match_list.dart';
import 'package:dinder/features/session/partner_words.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/panels.dart';
import 'package:dinder/ui/widgets/plate_scene.dart';
import 'package:flutter/material.dart';

String _places(int count) => count == 1 ? '1 place' : '$count places';

/// What shows after Done or the last card. It keeps updating while the partner swipes.
class ResultsView extends StatelessWidget {
  const ResultsView({
    required this.session,
    required this.matches,
    required this.onDetails,
    required this.onBackToSwiping,
    required this.onLeave,
    required this.onHostNew,
    super.key,
  });

  final Session session;
  final List<Restaurant> matches;
  final ValueChanged<Restaurant> onDetails;
  final VoidCallback onBackToSwiping;
  final VoidCallback onLeave;
  final VoidCallback onHostNew;

  @override
  Widget build(BuildContext context) {
    final bool partnerLeft = session.partnerLeftEarly;
    final bool partnerDone = session.partner?.finished ?? false;
    // There is no point swiping on once they've left.
    final int left = partnerLeft ? 0 : session.placesLeft;
    if (matches.isEmpty) return _noMatches(left, partnerDone: partnerDone);

    return FlowPage(
      ground: Ground.host,
      actions: <Widget>[
        if (left > 0)
          FilledButton(
            onPressed: onBackToSwiping,
            child: const Text('Back to swiping'),
          )
        else if (partnerDone || partnerLeft)
          FilledButton(onPressed: onLeave, child: const Text('Finish'))
        else
          SecondaryButton(label: 'Leave session', onPressed: onLeave),
      ],
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
          child: GroundText(
            matchCount(matches.length),
            (TextTheme t) => t.headlineMedium,
            header: true,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 14),
          child: GroundText(
            left > 0
                ? 'So far, with ${_places(left)} left.'
                : partnerLeft
                ? '${session.partnerLeft}, but your matches are still here.'
                : partnerDone
                ? '${session.youBoth} finished. Who’s hungry?'
                : 'You’ve seen every place.',
            (TextTheme t) => t.bodyMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (!partnerDone && !partnerLeft)
          StatusBanner(
            typing: session.role == SessionRole.host
                ? SessionRole.guest
                : SessionRole.host,
            message: '${session.partnerIs} still swiping. More may appear.',
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Panel(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: MatchList(places: matches, onDetails: onDetails),
          ),
        ),
      ],
    );
  }

  Widget _noMatches(int left, {required bool partnerDone}) {
    if (left > 0) {
      return FlowPage(
        ground: Ground.shared,
        actions: <Widget>[
          FilledButton(
            onPressed: onBackToSwiping,
            child: const Text('Back to swiping'),
          ),
          SecondaryButton(label: 'Leave session', onPressed: onLeave),
        ],
        children: <Widget>[
          const SizedBox(height: AppSpacing.xxl),
          PlateScene.noMatches(session),
          FlowMessage(
            title: 'No matches yet',
            message:
                'You still have ${_places(left)} left, and ${session.partner?.name == null ? 'they’re' : session.partnerIs} '
                '${partnerDone ? 'done swiping' : 'still swiping'}.',
          ),
        ],
      );
    }
    if (!partnerDone) {
      return FlowPage(
        ground: Ground.shared,
        actions: <Widget>[
          SecondaryButton(label: 'Leave session', onPressed: onLeave),
        ],
        children: <Widget>[
          const SizedBox(height: AppSpacing.xxl),
          PlateScene.waiting(session),
          FlowMessage(
            title: 'You finished first',
            message:
                'No matches yet, but ${session.partner?.name == null ? 'they’re' : session.partnerIs} '
                'still swiping. They’ll show up here as they happen.',
          ),
        ],
      );
    }
    return FlowPage(
      ground: Ground.shared,
      actions: <Widget>[
        FilledButton(
          onPressed: onHostNew,
          child: const Text('Host a new session'),
        ),
        SecondaryButton(label: 'Back to home', onPressed: onLeave),
      ],
      children: <Widget>[
        const SizedBox(height: AppSpacing.xxl),
        PlateScene.noMatches(session),
        FlowMessage(
          title: 'No overlap this time',
          message:
              '${session.partner?.name == null ? 'You two' : 'You and ${session.partner!.name}'} '
              'didn’t like any of the same places. Try again with new settings.',
        ),
      ],
    );
  }
}

/// The partner tapped "Leave session" before finishing the deck.
class PartnerLeftView extends StatelessWidget {
  const PartnerLeftView({
    required this.session,
    required this.onSeeMatches,
    required this.onHostNew,
    required this.onHome,
    super.key,
  });

  final Session session;
  final VoidCallback onSeeMatches;
  final VoidCallback onHostNew;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final int count = session.matchIds.length;
    return FlowPage(
      ground: Ground.shared,
      actions: <Widget>[
        if (count > 0) ...<Widget>[
          FilledButton(
            onPressed: onSeeMatches,
            child: Text(
              count == 1 ? 'See your match' : 'See all $count matches',
            ),
          ),
          SecondaryButton(label: 'Host a new session', onPressed: onHostNew),
        ] else ...<Widget>[
          FilledButton(
            onPressed: onHostNew,
            child: const Text('Host a new session'),
          ),
          SecondaryButton(label: 'Back to home', onPressed: onHome),
        ],
      ],
      children: <Widget>[
        const SizedBox(height: AppSpacing.xxl),
        PlateScene.partnerLeft(session),
        FlowMessage(
          title: session.partnerLeft,
          message: switch (count) {
            0 => 'You hadn’t matched yet, and you can’t make new matches now.',
            1 =>
              'You can’t make new matches now, but the one you already have is '
                  'still here.',
            _ =>
              'You can’t make new matches now, but the $count you already have '
                  'are still here.',
          },
        ),
      ],
    );
  }
}
