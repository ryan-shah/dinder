import 'dart:math';

import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';

/// A flick faster than this counts as a swipe even if it is short.
const double _flickVelocity = 800;

/// The top card. It follows the finger, then leaves or springs back. Use a new key per card.
class SwipeDeck extends StatefulWidget {
  const SwipeDeck({
    required this.pull,
    required this.onSwiped,
    required this.back,
    required this.child,
    super.key,
  });

  /// How far the card is pulled, as a share of its width. Negative is nope.
  final ValueNotifier<double> pull;
  final ValueChanged<bool> onSwiped;

  /// What shows behind the card once it moves.
  final Widget back;
  final Widget child;

  @override
  State<SwipeDeck> createState() => SwipeDeckState();
}

class SwipeDeckState extends State<SwipeDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  Animatable<double>? _path;
  double _width = 1;
  bool _leaving = false;
  bool _fading = false;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this)..addListener(_onTick);
  }

  void _onTick() {
    if (_path case final Animatable<double> path) {
      widget.pull.value = path.evaluate(_animation);
    }
    if (_fading) setState(() {});
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  /// Sends the card off, as the buttons and keys do.
  Future<void> swipe({required bool liked}) async {
    if (_leaving) return;
    _leaving = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _path = null;
      _fading = true;
      _animation
        ..duration = AppMotion.reducedMotionFade
        ..value = 0;
    } else {
      final double exit =
          (MediaQuery.sizeOf(context).width + _width) / 2 / _width + .2;
      _animate(
        to: liked ? exit : -exit,
        duration: AppMotion.swipeExit,
        curve: AppMotion.swipeExitCurve,
      );
    }
    await _animation.forward().orCancel.catchError((_) {});
    if (mounted) widget.onSwiped(liked);
  }

  void _animate({
    required double to,
    required Duration duration,
    required Curve curve,
  }) {
    _path = Tween<double>(
      begin: widget.pull.value,
      end: to,
    ).chain(CurveTween(curve: curve));
    _animation
      ..duration = duration
      ..value = 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_leaving) return;
    _animation.stop();
    widget.pull.value += details.primaryDelta! / _width;
  }

  void _onDragEnd(DragEndDetails details) {
    if (_leaving) return;
    final double pull = widget.pull.value;
    final double velocity = details.primaryVelocity ?? 0;
    final bool flicked =
        velocity.abs() > _flickVelocity && velocity.sign == pull.sign;
    if (pull.abs() >= AppMotion.swipeThreshold || flicked) {
      swipe(liked: pull > 0);
    } else {
      _springBack();
    }
  }

  void _springBack() {
    if (_leaving) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.pull.value = 0;
      return;
    }
    _animate(
      to: 0,
      duration: AppMotion.swipeCancel,
      curve: AppMotion.swipeCancelCurve,
    );
    _animation.forward();
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _width = constraints.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          onHorizontalDragCancel: _springBack,
          child: ValueListenableBuilder<double>(
            valueListenable: widget.pull,
            child: widget.child,
            builder: (BuildContext context, double pull, Widget? card) {
              final double tilt = still
                  ? 0
                  : (pull / AppMotion.swipeThreshold).clamp(-1, 1) *
                        AppMotion.swipeMaxRotationDegrees *
                        pi /
                        180;
              return Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  if (pull != 0 || _leaving)
                    Positioned.fill(
                      child: ExcludeSemantics(child: widget.back),
                    ),
                  Opacity(
                    opacity: _fading ? 1 - _animation.value : 1,
                    child: Transform.translate(
                      offset: Offset(
                        pull * _width,
                        still ? 0 : pull.abs() * _width * .19,
                      ),
                      child: Transform.rotate(
                        angle: tilt,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            card!,
                            if (pull.abs() > AppMotion.stampStart)
                              _Stamp(pull: pull),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// "Yes!" or "Nope", fading in as the card is pulled.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.pull});

  final double pull;

  @override
  Widget build(BuildContext context) {
    final DinderColors colors = DinderColors.of(context);
    final bool liked = pull > 0;
    final Color ink = liked ? colors.onLike : colors.onNope;
    return Positioned(
      top: 34,
      left: liked ? 22 : null,
      right: liked ? null : 22,
      child: ExcludeSemantics(
        child: Opacity(
          opacity:
              ((pull.abs() - AppMotion.stampStart) /
                      (AppMotion.swipeThreshold - AppMotion.stampStart))
                  .clamp(0, 1),
          child: Transform.rotate(
            angle: (liked ? -14 : 14) * pi / 180,
            child: Container(
              width: 138,
              height: 138,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: liked ? colors.like : colors.nope,
                border: Border.all(color: Colors.white, width: 7),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  StrokeIcon(
                    liked ? StrokeGlyph.like : StrokeGlyph.nope,
                    size: 34,
                    color: ink,
                  ),
                  Text(
                    liked ? 'Yes!' : 'Nope',
                    textScaler: TextScaler.noScaling,
                    style: appTextTheme.titleLarge!.copyWith(color: ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
