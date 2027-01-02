import 'package:dinder/domain/session.dart';
import 'package:dinder/ui/theme/detail_colors.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/plate_scene.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';

/// A rounded surface with text colored to suit it.
class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadii.panel,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(radius),
      child: Theme(
        data: theme.copyWith(
          textTheme: theme.textTheme.apply(
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A short status message across the top of the deck or match list.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    required this.message,
    this.glyph,
    this.typing,
    super.key,
  });

  final String message;
  final StrokeGlyph? glyph;

  /// Shows a small plate with three dots for whoever is still swiping.
  final SessionRole? typing;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          spacing: 10,
          children: <Widget>[
            if (glyph != null)
              StrokeIcon(glyph!, size: 22, color: scheme.onInverseSurface),
            if (typing != null)
              CustomPaint(
                size: const Size.square(24),
                painter: _TypingPainter(
                  plateColor(DinderColors.of(context), typing!),
                ),
              ),
            Expanded(
              child: Text(
                message,
                style: appTextTheme.labelSmall!.copyWith(
                  color: scheme.onInverseSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingPainter extends CustomPainter {
  const _TypingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(const Offset(12, 12), 12, Paint()..color = color);
    for (final double x in <double>[6.5, 12, 17.5]) {
      canvas.drawCircle(Offset(x, 12), 1.8, Paint()..color = DetailColors.ink);
    }
  }

  @override
  bool shouldRepaint(_TypingPainter old) => old.color != color;
}

/// The thick outlined text field used on setup and join.
InputDecoration fieldDecoration(
  BuildContext context, {
  required Color fill,
  String? hint,
  double radius = AppRadii.field,
  double borderWidth = 2.5,
  Color? borderColor,
}) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color, width: borderWidth),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: scheme.onSurfaceVariant),
    filled: true,
    fillColor: fill,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    enabledBorder: border(borderColor ?? scheme.outline),
    focusedBorder: border(borderColor ?? scheme.primary),
  );
}

/// Says what went wrong, and is read aloud when it appears.
class ErrorNotice extends StatelessWidget {
  const ErrorNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool dark = scheme.brightness == Brightness.dark;
    final Color foreground = dark ? scheme.onError : scheme.onInverseSurface;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: dark ? scheme.error : scheme.inverseSurface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: <Widget>[
            StrokeIcon(StrokeGlyph.alert, size: 24, color: foreground),
            Expanded(
              child: Text(
                message,
                style: appTextTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
