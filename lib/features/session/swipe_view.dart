import 'dart:math';

import 'package:dinder/domain/restaurant.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/features/session/details_view.dart';
import 'package:dinder/features/session/match_list.dart';
import 'package:dinder/features/session/partner_words.dart';
import 'package:dinder/features/session/swipe_deck.dart';
import 'package:dinder/ui/theme/detail_colors.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/panels.dart';
import 'package:dinder/ui/widgets/place_parts.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The deck. From [AppSizes.wideBreakpoint] the match list sits beside the card.
class SwipeView extends StatefulWidget {
  const SwipeView({
    required this.session,
    required this.place,
    required this.nextPlace,
    required this.matches,
    required this.undone,
    required this.offline,
    required this.onSwipe,
    required this.onUndo,
    required this.onDetails,
    required this.onDone,
    super.key,
  });

  final Session session;
  final Restaurant place;
  final Restaurant? nextPlace;
  final List<Restaurant> matches;

  /// Whether the swipe just undone was a like.
  final bool? undone;
  final bool offline;
  final ValueChanged<bool> onSwipe;

  /// Null when there is nothing to undo.
  final VoidCallback? onUndo;
  final ValueChanged<Restaurant> onDetails;
  final VoidCallback onDone;

  @override
  State<SwipeView> createState() => _SwipeViewState();
}

class _SwipeViewState extends State<SwipeView> {
  // Each card gets its own, so the next one starts centered.
  GlobalKey<SwipeDeckState> _deck = GlobalKey<SwipeDeckState>();
  ValueNotifier<double> _pull = ValueNotifier<double>(0);

  @override
  void didUpdateWidget(SwipeView old) {
    super.didUpdateWidget(old);
    if (old.place.id != widget.place.id) {
      _deck = GlobalKey<SwipeDeckState>();
      _pull = ValueNotifier<double>(0);
    }
  }

  void _nope() => _deck.currentState?.swipe(liked: false);
  void _like() => _deck.currentState?.swipe(liked: true);

  @override
  Widget build(BuildContext context) {
    final bool wide =
        MediaQuery.sizeOf(context).width >= AppSizes.wideBreakpoint;
    return GroundScaffold(
      ground: Ground.host,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _nope,
          const SingleActivator(LogicalKeyboardKey.arrowRight): _like,
          const SingleActivator(LogicalKeyboardKey.keyZ): () =>
              widget.onUndo?.call(),
        },
        child: Focus(
          autofocus: true,
          child: Stack(
            children: <Widget>[
              // Loads the next photo early, so it doesn't pop in.
              if (widget.nextPlace case final Restaurant next)
                Offstage(
                  child: PhotoPlate(
                    place: next,
                    size: AppSizes.cardPlate,
                    rim: 0,
                  ),
                ),
              if (wide) _wide(context) else _narrow(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _banner() {
    if (widget.undone case final bool liked) {
      return StatusBanner(
        glyph: StrokeGlyph.undo,
        message: '${liked ? 'Yes' : 'Nope'} undone. Have another look.',
      );
    }
    return widget.offline
        ? const StatusBanner(
            glyph: StrokeGlyph.offline,
            message: 'You’re offline. We’ll send swipes later.',
          )
        : null;
  }

  Widget _swipeDeck({required double radius, required Widget card}) =>
      SwipeDeck(
        key: _deck,
        pull: _pull,
        onSwiped: widget.onSwipe,
        back: _CardBack(radius: radius),
        child: card,
      );

  Widget _narrow(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: flowColumnWidth),
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: _Progress(session: widget.session, onDone: widget.onDone),
            ),
            ?_banner(),
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  // The text under the plate needs about 220.
                  final double plate = min(
                    min(AppSizes.cardPlate, box.maxWidth - 72),
                    max(180, box.maxHeight - 224),
                  );
                  return ClipRect(
                    clipper: const _ClipBelow(),
                    child: SingleChildScrollView(
                      clipBehavior: Clip.none,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _swipeDeck(
                        radius: AppRadii.card,
                        card: _PhoneCard(
                          place: widget.place,
                          plate: plate,
                          onTap: () => widget.onDetails(widget.place),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SwipeButtons(
              pull: _pull,
              onNope: _nope,
              onUndo: widget.onUndo,
              onLike: _like,
            ),
          ],
        ),
      ),
    );
  }

  Widget _wide(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final DinderColors colors = DinderColors.of(context);
    final int count = widget.matches.length;
    final Partner? partner = widget.session.partner;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 20, 32, 20),
            child: Row(
              spacing: 28,
              children: <Widget>[
                GroundText('Dinder', (TextTheme t) => t.titleLarge),
                Expanded(
                  child: _Progress(
                    session: widget.session,
                    onDone: widget.onDone,
                  ),
                ),
              ],
            ),
          ),
          if (_banner() case final Widget banner)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: banner,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 8, 32, 32),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 28,
              children: <Widget>[
                Expanded(
                  child: Column(
                    spacing: AppSpacing.xl,
                    children: <Widget>[
                      _swipeDeck(
                        radius: 44,
                        card: _WideCard(place: widget.place),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: AppSpacing.lg,
                        children: <Widget>[
                          _WideAction(
                            glyph: StrokeGlyph.nope,
                            label: 'Nope',
                            keyHint: const Icon(Icons.arrow_back, size: 16),
                            background: colors.nope,
                            foreground: colors.onNope,
                            onPressed: _nope,
                          ),
                          _WideAction(
                            glyph: StrokeGlyph.undo,
                            label: 'Undo',
                            keyHint: const Text(
                              'Z',
                              style: TextStyle(fontSize: 14),
                            ),
                            background: colors.secondaryAction,
                            foreground: colors.onSecondaryAction,
                            onPressed: widget.onUndo,
                          ),
                          _WideAction(
                            glyph: StrokeGlyph.like,
                            label: 'Yes',
                            keyHint: const Icon(Icons.arrow_forward, size: 16),
                            background: colors.like,
                            foreground: colors.onLike,
                            onPressed: _like,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 350,
                  child: Panel(
                    radius: AppRadii.card,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Heading(
                          child: Text(
                            count == 0 ? 'No matches yet' : matchCount(count),
                            style: appTextTheme.titleMedium!.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            partner != null && partner.finished
                                ? '${widget.session.partnerIs} done swiping.'
                                : '${widget.session.partnerIs} still swiping too.',
                            style: appTextTheme.labelSmall!.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        if (count > 0) MatchList(places: widget.matches),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps a tall card from running under the buttons, but lets it fly off the other sides.
class _ClipBelow extends CustomClipper<Rect> {
  const _ClipBelow();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-10000, -10000, 10000, size.height);

  @override
  bool shouldReclip(_ClipBelow old) => false;
}

/// The bar, "7 of 20" and Done.
class _Progress extends StatelessWidget {
  const _Progress({required this.session, required this.onDone});

  final Session session;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final DetailColors detail = DetailColors.of(context);
    final int total = session.placeIds.length;
    final int at = min(session.swipes.length + 1, total);
    return Row(
      spacing: AppSpacing.lg,
      children: <Widget>[
        Expanded(
          child: ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: at / total),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppMotion.progress,
              builder: (BuildContext context, double value, _) =>
                  LinearProgressIndicator(
                    value: value,
                    minHeight: 12,
                    borderRadius: BorderRadius.circular(6),
                    color: Theme.of(context).colorScheme.primary,
                    backgroundColor: detail.progressTrack,
                  ),
            ),
          ),
        ),
        GroundText(
          '$at of $total',
          (TextTheme t) => t.labelMedium?.copyWith(fontSize: 16),
        ),
        SmallButton(
          label: 'Done',
          background: detail.pill,
          foreground: Colors.white,
          onPressed: onDone,
        ),
      ],
    );
  }
}

class _PhoneCard extends StatelessWidget {
  const _PhoneCard({
    required this.place,
    required this.plate,
    required this.onTap,
  });

  final Restaurant place;
  final double plate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Panel(
    radius: AppRadii.card,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: PhotoPlate(
              place: place,
              size: plate,
              rim: AppSizes.cardPlateRim,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          CreditRow(place: place),
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            button: true,
            hint: 'Opens details',
            child: Heading(
              child: Text(
                place.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: appTextTheme.titleLarge!.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FactChips(place: place),
        ],
      ),
    ),
  );
}

class _WideCard extends StatelessWidget {
  const _WideCard({required this.place});

  final Restaurant place;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Panel(
      radius: 44,
      padding: const EdgeInsets.all(28),
      child: Row(
        spacing: AppSpacing.xxl,
        children: <Widget>[
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 376),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: <Widget>[
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) =>
                        PhotoPlate(place: place, size: box.maxWidth, rim: 16),
                  ),
                  CreditRow(place: place),
                ],
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Heading(
                  child: Text(
                    place.name,
                    style: appTextTheme.headlineSmall!.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FactChips(place: place),
                const SizedBox(height: 18),
                PlaceTable(place: place),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    if (place.photos.length > 1)
                      SmallButton(
                        label: 'More photos',
                        background: scheme.surfaceContainerHigh,
                        foreground: scheme.onSurface,
                        onPressed: () => showMorePhotos(context, place),
                      ),
                    SmallButton(
                      label: 'Open in Google Maps',
                      outlined: true,
                      onPressed: () => openLink(place.mapsUri),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final DetailColors detail = DetailColors.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.only(top: 24),
      alignment: Alignment.topCenter,
      decoration: BoxDecoration(
        color: detail.cardBack,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: FractionallySizedBox(
        widthFactor: .8,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 340),
          child: AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: detail.cardBackPlate,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WideAction extends StatelessWidget {
  const _WideAction({
    required this.glyph,
    required this.label,
    required this.keyHint,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final StrokeGlyph glyph;
  final String label;
  final Widget keyHint;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Flexible(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: Opacity(
        opacity: onPressed == null ? .4 : 1,
        child: FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(76),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            backgroundColor: background,
            foregroundColor: foreground,
            disabledBackgroundColor: background,
            disabledForegroundColor: foreground,
          ),
          onPressed: onPressed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.md,
            children: <Widget>[
              StrokeIcon(glyph, size: 30, color: foreground),
              Flexible(child: Text(label)),
              ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  alignment: Alignment.center,
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    border: Border.all(color: foreground, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconTheme(
                    data: IconThemeData(color: foreground),
                    child: keyHint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Nope, undo and like. The one the card is pulled toward grows while the other shrinks.
class SwipeButtons extends StatelessWidget {
  const SwipeButtons({
    required this.onNope,
    required this.onUndo,
    required this.onLike,
    this.pull,
    this.padding = const EdgeInsets.fromLTRB(24, 10, 24, 20),
    super.key,
  });

  final ValueNotifier<double>? pull;
  final VoidCallback onNope;
  final VoidCallback? onUndo;
  final VoidCallback onLike;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final DinderColors colors = DinderColors.of(context);
    Widget buttons(double pull) {
      final double lean = (pull / AppMotion.swipeThreshold).clamp(-1, 1);
      double size(double toward) =>
          AppSizes.swipeButton + (toward > 0 ? 12 : 16) * toward;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          SizedBox(
            width: AppSizes.swipeButtonActive,
            child: Center(
              child: RoundIconButton(
                glyph: StrokeGlyph.nope,
                label: 'Nope',
                size: size(-lean),
                iconSize: 32,
                background: colors.nope,
                foreground: colors.onNope,
                onPressed: onNope,
              ),
            ),
          ),
          RoundIconButton(
            glyph: StrokeGlyph.undo,
            label: 'Undo last swipe',
            size: AppSizes.undoButton,
            onPressed: onUndo,
          ),
          SizedBox(
            width: AppSizes.swipeButtonActive,
            child: Center(
              child: RoundIconButton(
                glyph: StrokeGlyph.like,
                label: 'Like',
                size: size(lean),
                iconSize: 36,
                background: colors.like,
                foreground: colors.onLike,
                onPressed: onLike,
              ),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: padding,
      child: SizedBox(
        height: AppSizes.swipeButtonActive,
        child: pull == null
            ? buttons(0)
            : ValueListenableBuilder<double>(
                valueListenable: pull!,
                builder: (_, double pull, _) => buttons(pull),
              ),
      ),
    );
  }
}
