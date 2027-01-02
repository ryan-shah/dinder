import 'package:dinder/data/fake/demo_options.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showDemoSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (BuildContext context) => const _DemoSheet(),
);

/// Reaches the states that depend on a partner, a network or a permission.
class _DemoSheet extends ConsumerWidget {
  const _DemoSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DemoOptions options = ref.watch(demoOptionsProvider);
    final DemoOptionsNotifier notifier = ref.read(demoOptionsProvider.notifier);
    final TextTheme text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Demo options', style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'You swipe with a simulated partner. Set these before starting a session.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Your partner', style: text.labelMedium),
            RadioGroup<PartnerStyle>(
              groupValue: options.partner,
              onChanged: (PartnerStyle? style) =>
                  notifier.set(options.copyWith(partner: style)),
              child: Column(
                children: <Widget>[
                  for (final PartnerStyle style in PartnerStyle.values)
                    RadioListTile<PartnerStyle>(
                      contentPadding: EdgeInsets.zero,
                      value: style,
                      title: Text(style.label),
                    ),
                ],
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Location is off'),
              value: options.locationDenied,
              onChanged: (bool on) =>
                  notifier.set(options.copyWith(locationDenied: on)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('You’re offline while swiping'),
              value: options.offline,
              onChanged: (bool on) =>
                  notifier.set(options.copyWith(offline: on)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('No places found'),
              value: options.noPlaces,
              onChanged: (bool on) =>
                  notifier.set(options.copyWith(noPlaces: on)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Google’s daily limit is used up'),
              value: options.rateLimited,
              onChanged: (bool on) =>
                  notifier.set(options.copyWith(rateLimited: on)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Any 6 letters and numbers will join a session, except '
              '${DemoCodes.unknown} (no such session), ${DemoCodes.expired} (expired) '
              'and ${DemoCodes.full} (full).',
              style: text.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
