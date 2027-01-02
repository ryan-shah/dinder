import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';

/// The quieter full-width button. The main one is a plain [FilledButton], which `GroundScaffold`
/// colors to suit the screen.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final DinderColors colors = DinderColors.of(context);
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: colors.secondaryAction,
        foregroundColor: colors.onSecondaryAction,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// A compact pill such as Directions, Copy or Done.
class SmallButton extends StatelessWidget {
  const SmallButton({
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.background,
    this.foreground,
    this.outlined = false,
    super.key,
  });

  final String label;
  final String? semanticLabel;
  final VoidCallback? onPressed;
  final Color? background;
  final Color? foreground;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, AppSizes.minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        textStyle: appTextTheme.labelSmall!.copyWith(
          fontWeight: FontWeight.w800,
        ),
        backgroundColor: outlined
            ? Colors.transparent
            : background ?? scheme.primary,
        foregroundColor: outlined
            ? scheme.onSurface
            : foreground ?? scheme.onPrimary,
        side: outlined ? BorderSide(color: scheme.outline, width: 2.5) : null,
      ),
      onPressed: onPressed,
      child: Text(label, semanticsLabel: semanticLabel),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.size = 48,
    this.iconSize = 24,
    this.background,
    this.foreground,
    super.key,
  });

  final StrokeGlyph glyph;

  /// Read by screen readers and shown on hover.
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final DinderColors colors = DinderColors.of(context);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          enabled: onPressed != null,
          label: label,
          child: Opacity(
            opacity: onPressed == null ? .4 : 1,
            child: SizedBox.square(
              dimension: size,
              child: Material(
                color: background ?? colors.secondaryAction,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  child: Center(
                    child: StrokeIcon(
                      glyph,
                      size: iconSize,
                      color: foreground ?? colors.onSecondaryAction,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
