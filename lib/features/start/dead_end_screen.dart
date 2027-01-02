import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A link or session that can't be opened.
class DeadEndScreen extends StatelessWidget {
  const DeadEndScreen({required this.title, required this.message, super.key});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => FlowPage(
    ground: Ground.shared,
    actions: <Widget>[
      FilledButton(
        onPressed: () => context.go(AppRoutes.home),
        child: const Text('Back to start'),
      ),
    ],
    children: <Widget>[
      const SizedBox(height: AppSpacing.xxl),
      FlowMessage(title: title, message: message),
    ],
  );
}
