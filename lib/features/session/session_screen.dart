import 'dart:async';

import 'package:dinder/data/providers.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/features/session/connect_views.dart';
import 'package:dinder/features/session/details_view.dart';
import 'package:dinder/features/session/match_view.dart';
import 'package:dinder/features/session/results_views.dart';
import 'package:dinder/features/session/swipe_view.dart';
import 'package:dinder/features/start/dead_end_screen.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// One session from the lobby to the match list. The session's state picks the view, so both
/// people move on together without tapping anything.
class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  /// Matches waiting for their "You matched!" moment.
  final List<String> _unseenMatches = <String>[];
  String? _detailsId;

  /// Whether the swipe just undone was a like. Null once they swipe again.
  bool? _undone;

  SessionRepository get _repository => ref.read(sessionRepositoryProvider);

  void _onSession(Session? before, Session after) {
    if (after.phase != SessionPhase.ready) {
      setState(() {
        _unseenMatches.clear();
        _detailsId = null;
        _undone = null;
      });
      return;
    }
    // Once they're on the match list, new matches just appear there.
    if (before == null || before.finished) return;
    final Iterable<String> fresh = after.matchIds.where(
      (String id) => !before.matchIds.contains(id),
    );
    if (fresh.isNotEmpty) setState(() => _unseenMatches.addAll(fresh));
  }

  Future<void> _swipe(Session session, {required bool liked}) async {
    final String? placeId = session.currentPlaceId;
    if (placeId == null) return;
    setState(() {
      _detailsId = null;
      _undone = null;
    });
    await _repository.swipe(widget.id, placeId, liked: liked);
    if (session.placesLeft == 1) await _setFinished(true);
  }

  Future<void> _undo(Session session) async {
    if (!session.canUndo) return;
    setState(() {
      _detailsId = null;
      _undone = session.swipes[session.lastSwipedId];
    });
    await _repository.undo(widget.id);
  }

  Future<void> _setFinished(bool finished) =>
      _repository.setFinished(widget.id, finished: finished);

  Future<void> _retryDeck() async {
    try {
      await _repository.retryDeck(widget.id);
    } on LoadException {
      // The screen already says what's wrong, and stays up to try again.
    }
  }

  Future<void> _leave({String to = AppRoutes.home}) async {
    context.go(to);
    await _repository.leave(widget.id);
  }

  Future<void> _confirmLeave() async {
    final bool? leave = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Leave this session?'),
        content: const Text('You won’t be able to make any more matches.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave session'),
          ),
        ],
      ),
    );
    if ((leave ?? false) && mounted) await _leave();
  }

  /// The system back button closes what is on top before offering to leave.
  void _onBack(Session? session) {
    if (_unseenMatches.isNotEmpty) {
      setState(() => _unseenMatches.removeAt(0));
    } else if (_detailsId != null) {
      setState(() => _detailsId = null);
    } else if (session != null &&
        session.finished &&
        session.placesLeft > 0 &&
        !session.partnerLeftEarly) {
      unawaited(_setFinished(false));
    } else {
      unawaited(_confirmLeave());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionProvider(widget.id), (
      AsyncValue<Session>? before,
      AsyncValue<Session> after,
    ) {
      if (after.value case final Session session) {
        _onSession(before?.value, session);
      }
    });
    final AsyncValue<Session> state = ref.watch(sessionProvider(widget.id));
    if (state.hasError) {
      return const DeadEndScreen(
        title: 'No session here',
        message:
            'It may have ended, or it was opened on another device. Start or '
            'join another one.',
      );
    }
    final Session? session = state.value;
    final (String key, Widget view) = session == null
        ? ('loading', const LoadingView())
        : _view(session);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) _onBack(session);
      },
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? AppMotion.reducedMotionFade
            : AppMotion.page,
        child: KeyedSubtree(key: ValueKey<String>(key), child: view),
      ),
    );
  }

  (String, Widget) _view(Session session) {
    switch (session.phase) {
      case SessionPhase.waiting:
        return (
          'lobby',
          LobbyView(
            session: session,
            onEdit: () => context.go(AppRoutes.sessionSettings(widget.id)),
          ),
        );
      case SessionPhase.building:
        return ('connected', ConnectedView(session: session, onLeave: _leave));
      case SessionPhase.noPlaces:
        return _noPlaces(session);
      case SessionPhase.failed:
        return (
          'failed',
          LoadFailedView(
            problem: session.problem ?? LoadProblem.unavailable,
            onRetry: _retryDeck,
            onLeave: _leave,
          ),
        );
      case SessionPhase.ready:
        final AsyncValue<DeckCards> cards = ref.watch(cardsProvider(widget.id));
        if (cards.hasError && !cards.isLoading) {
          return (
            'failed',
            LoadFailedView(
              problem: switch (cards.error) {
                LoadException(:final LoadProblem problem) => problem,
                _ => LoadProblem.unavailable,
              },
              onRetry: () => ref.invalidate(cardsProvider(widget.id)),
              onLeave: _leave,
            ),
          );
        }
        final DeckCards? deck = cards.value;
        // The cards can lag one frame behind a new deck.
        if (deck == null || !listEquals(deck.placeIds, session.placeIds)) {
          return ('loading', const LoadingView());
        }
        // A place that closed since the deck was built has no card, so leave it out.
        final Session dealt = session.copyWith(
          placeIds: session.placeIds.where(deck.byId.containsKey).toList(),
          matchIds: session.matchIds.where(deck.byId.containsKey).toList(),
        );
        if (dealt.placeIds.isEmpty) return _noPlaces(session);
        return _deckView(dealt, deck.byId);
    }
  }

  (String, Widget) _noPlaces(Session session) => (
    'noPlaces',
    NoPlacesView(
      session: session,
      onEdit: () => context.go(AppRoutes.sessionSettings(widget.id)),
      onLeave: _leave,
    ),
  );

  (String, Widget) _deckView(Session session, Map<String, Restaurant> places) {
    void openDetails(Restaurant place) => setState(() => _detailsId = place.id);
    void closeDetails() => setState(() => _detailsId = null);
    final List<Restaurant> matches = <Restaurant>[
      for (final String id in session.matchIds) places[id]!,
    ];

    if (_unseenMatches.isNotEmpty) {
      final String id = _unseenMatches.first;
      return (
        'match $id',
        MatchView(
          session: session,
          place: places[id]!,
          onKeepSwiping: session.placesLeft == 0
              ? null
              : () => setState(() => _unseenMatches.removeAt(0)),
          onSeeMatches: () {
            setState(_unseenMatches.clear);
            unawaited(_setFinished(true));
          },
        ),
      );
    }
    if (session.partnerLeftEarly && (!session.finished || matches.isEmpty)) {
      return (
        'left',
        PartnerLeftView(
          session: session,
          onSeeMatches: () => _setFinished(true),
          onHostNew: () => _leave(to: AppRoutes.host),
          onHome: _leave,
        ),
      );
    }
    if (_detailsId case final String id) {
      return (
        'details $id',
        session.finished
            ? DetailsView.match(place: places[id]!, onClose: closeDetails)
            : DetailsView.deck(
                place: places[id]!,
                onClose: closeDetails,
                onSwipe: (bool liked) => _swipe(session, liked: liked),
                onUndo: session.canUndo ? () => _undo(session) : null,
              ),
      );
    }
    final String? current = session.currentPlaceId;
    if (!session.finished && current != null) {
      return (
        'swipe',
        SwipeView(
          session: session,
          place: places[current]!,
          nextPlace: places[session.nextPlaceId],
          matches: matches,
          undone: _undone,
          offline: ref.watch(offlineProvider),
          onSwipe: (bool liked) => _swipe(session, liked: liked),
          onUndo: session.canUndo ? () => _undo(session) : null,
          onDetails: openDetails,
          onDone: () => _setFinished(true),
        ),
      );
    }
    return (
      'results ${matches.isEmpty}',
      ResultsView(
        session: session,
        matches: matches,
        onDetails: openDetails,
        onBackToSwiping: () => _setFinished(false),
        onLeave: _leave,
        onHostNew: () => _leave(to: AppRoutes.host),
      ),
    );
  }
}
