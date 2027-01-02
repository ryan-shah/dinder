import 'package:dinder/app_config.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Home without the plate artwork, which Phase 3 adds.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final DinderColors colors = DinderColors.of(context);
    return GroundScaffold(
      ground: Ground.shared,
      child: Builder(
        builder: (BuildContext context) {
          final TextTheme text = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: <Widget>[
              Text('Dinder', style: text.displayLarge),
              const SizedBox(height: AppSpacing.md),
              Text(
                'You pick. They pick. Eat where you overlap.',
                style: text.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.xxl),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.actionOnShared,
                  foregroundColor: colors.onActionOnShared,
                ),
                onPressed: () => context.go(AppRoutes.host),
                child: const Text('Host a session'),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.secondaryAction,
                  foregroundColor: colors.onSecondaryAction,
                ),
                onPressed: () => context.go(AppRoutes.join),
                child: const Text('I have a code'),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                demoMode ? 'Demo $appVersion' : 'Version $appVersion',
                style: text.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
