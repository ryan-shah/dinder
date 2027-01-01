import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Stands in for the host and join screens until Phase 3 builds them.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    required this.ground,
    required this.title,
    this.message = 'This screen isn’t built yet.',
    super.key,
  });

  final Ground ground;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final DinderColors colors = DinderColors.of(context);
    return GroundScaffold(
      ground: ground,
      child: Builder(
        builder: (BuildContext context) {
          final TextTheme text = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: <Widget>[
              Text(title, style: text.headlineMedium),
              const SizedBox(height: AppSpacing.md),
              Text(message, style: text.bodyLarge),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ground == Ground.shared
                      ? colors.actionOnShared
                      : colors.actionOnColor,
                  foregroundColor: ground == Ground.shared
                      ? colors.onActionOnShared
                      : colors.onActionOnColor,
                ),
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('Back to start'),
              ),
            ],
          );
        },
      ),
    );
  }
}
