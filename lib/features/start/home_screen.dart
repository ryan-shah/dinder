import 'package:dinder/app_config.dart';
import 'package:dinder/data/providers.dart';
import 'package:dinder/features/start/demo_sheet.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/plate_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => FlowPage(
    ground: Ground.shared,
    actions: <Widget>[
      FilledButton(
        onPressed: () => context.go(AppRoutes.host),
        child: const Text('Host a session'),
      ),
      SecondaryButton(
        label: 'I have a code',
        onPressed: () => context.go(AppRoutes.join),
      ),
      if (ref.watch(isDemoProvider))
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: DinderColors.of(context).onGroundShared,
            textStyle: appTextTheme.bodySmall,
          ),
          onPressed: () => showDemoSheet(context),
          child: const Text('Demo with made-up places. Options ($appVersion)'),
        ),
    ],
    children: <Widget>[
      PlateScene.home(),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, AppSpacing.md, 24, 0),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: GroundText(
            'Dinder',
            (TextTheme t) => t.displayLarge,
            header: true,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(26, AppSpacing.md, 26, 0),
        child: GroundText(
          'You pick. They pick. Eat where you overlap.',
          (TextTheme t) => t.bodyLarge,
        ),
      ),
    ],
  );
}
