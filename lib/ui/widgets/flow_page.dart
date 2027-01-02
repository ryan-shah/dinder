import 'dart:math';

import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:flutter/material.dart';

/// Phone layouts stay this wide on bigger screens, centered.
const double flowColumnWidth = 430;

/// A screen that reads top to bottom with its buttons at the bottom. It scrolls when content
/// outgrows the screen, such as with large text.
class FlowPage extends StatelessWidget {
  const FlowPage({
    required this.ground,
    required this.children,
    this.actions = const <Widget>[],
    super.key,
  });

  final Ground ground;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final double side = max(
      0,
      (MediaQuery.sizeOf(context).width - flowColumnWidth) / 2,
    );
    return GroundScaffold(
      ground: ground,
      child: CustomScrollView(
        slivers: <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: side),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ...children,
                  const Spacer(),
                  if (actions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        22,
                        AppSpacing.xl,
                        22,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.md,
                        children: actions,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A heading and a sentence, as most of the full-screen messages use.
class FlowMessage extends StatelessWidget {
  const FlowMessage({required this.title, required this.message, super.key});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, AppSpacing.lg, 22, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: <Widget>[
        GroundText(title, (TextTheme t) => t.headlineMedium, header: true),
        Semantics(
          liveRegion: true,
          child: GroundText(message, (TextTheme t) => t.bodyLarge),
        ),
      ],
    ),
  );
}

/// Marks a heading. Display type is already large, so it grows only a little with the system text
/// size. Otherwise words break in the middle on small phones.
class Heading extends StatelessWidget {
  const Heading({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.1, child: child),
  );
}

/// Text in the ground's own color. The theme a screen can see in its `build` is the one outside
/// `GroundScaffold`, so this picks the style from inside it.
class GroundText extends StatelessWidget {
  const GroundText(
    this.text,
    this.style, {
    this.header = false,
    this.textAlign,
    super.key,
  });

  final String text;
  final TextStyle? Function(TextTheme) style;
  final bool header;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final Widget child = Text(
      text,
      style: style(Theme.of(context).textTheme),
      textAlign: textAlign,
    );
    return header ? Heading(child: child) : child;
  }
}
