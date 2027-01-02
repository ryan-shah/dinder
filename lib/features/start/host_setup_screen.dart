import 'dart:math';

import 'package:dinder/data/providers.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/features/load_words.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/panels.dart';
import 'package:dinder/ui/widgets/plate_scene.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Where, how far and what to eat. With a [sessionId] it edits that session.
class HostSetupScreen extends ConsumerStatefulWidget {
  const HostSetupScreen({this.sessionId, super.key});

  final String? sessionId;

  @override
  ConsumerState<HostSetupScreen> createState() => _HostSetupScreenState();
}

class _HostSetupScreenState extends ConsumerState<HostSetupScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _place = TextEditingController();
  bool _typingPlace = false;
  bool _locationDenied = false;
  bool _busy = false;

  /// Why the last try failed.
  String? _error;
  int _radius = const SessionSettings().radiusMiles;
  Set<String> _cuisines = const <String>{};
  Set<int> _prices = const <int>{};
  bool _openNow = const SessionSettings().openNow;

  @override
  void initState() {
    super.initState();
    final String? id = widget.sessionId;
    final Session? session = id == null
        ? null
        : ref.read(sessionProvider(id)).value;
    if (session == null) return;
    final SessionSettings settings = session.settings;
    _name.text = session.myName ?? '';
    _place.text = settings.typedPlace ?? '';
    _typingPlace = settings.typedPlace != null;
    _radius = settings.radiusMiles;
    _cuisines = settings.cuisines;
    _prices = settings.priceLevels;
    _openNow = settings.openNow;
  }

  @override
  void dispose() {
    _name.dispose();
    _place.dispose();
    super.dispose();
  }

  /// False when location is off, in which case the place has to be typed.
  Future<bool> _locationWorks() async {
    try {
      await ref.read(locationRepositoryProvider).ensureAllowed();
      return true;
    } on LocationDeniedException {
      _locationFailed();
      return false;
    }
  }

  void _locationFailed() {
    if (!mounted) return;
    setState(() {
      _locationDenied = true;
      _typingPlace = true;
    });
  }

  void _fail(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _useLocation() async {
    if (!await _locationWorks() || !mounted) return;
    setState(() {
      _locationDenied = false;
      _typingPlace = false;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!_typingPlace && !await _locationWorks()) return;
      final SessionRepository repository = ref.read(sessionRepositoryProvider);
      final SessionSettings settings = SessionSettings(
        typedPlace: _typingPlace ? _place.text.trim() : null,
        radiusMiles: _radius,
        cuisines: _cuisines,
        priceLevels: _prices,
        openNow: _openNow,
      );
      final String? name = cleanName(_name.text);
      String? id = widget.sessionId;
      if (id == null) {
        id = await repository.create(settings: settings, name: name);
      } else {
        await repository.updateSettings(id, settings: settings, name: name);
      }
      if (mounted) context.go(AppRoutes.session(id));
    } on LocationDeniedException {
      _locationFailed();
    } on PlaceNotFoundException {
      _fail('We can’t find that place. Try a ZIP, or add the city.');
    } on SessionNotFoundException {
      _fail('This session has ended. Go back and host a new one.');
    } on LoadException catch (e) {
      _fail(
        e.problem == LoadProblem.unavailable
            ? 'That didn’t go through. Check your connection and try again.'
            : loadWords(e.problem).message,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? id = widget.sessionId;
    return FlowPage(
      ground: Ground.host,
      actions: <Widget>[
        if (_error case final String error) ErrorNotice(error),
        ListenableBuilder(
          listenable: _place,
          builder: (BuildContext context, _) =>
              _typingPlace && _place.text.trim().isEmpty
              ? const _NeedsPlace()
              : FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(
                    _busy
                        ? 'One moment...'
                        : id == null
                        ? 'Create session'
                        : 'Save settings',
                  ),
                ),
        ),
      ],
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            spacing: 14,
            children: <Widget>[
              RoundIconButton(
                glyph: StrokeGlyph.back,
                label: 'Back',
                onPressed: () => context.go(
                  id == null ? AppRoutes.home : AppRoutes.session(id),
                ),
              ),
              Expanded(
                child: GroundText(
                  'Set the table',
                  (TextTheme t) => t.titleLarge,
                  header: true,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 15,
              children: <Widget>[
                NameField(controller: _name),
                if (_typingPlace) _placeField() else _currentLocation(),
                _radiusSlider(),
                _Group(
                  label: 'Craving',
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final String cuisine in cuisineChoices)
                        _Choice(
                          label: cuisine,
                          selected: _cuisines.contains(cuisine),
                          onTap: () => setState(
                            () => _cuisines = _toggled(_cuisines, cuisine),
                          ),
                        ),
                    ],
                  ),
                ),
                _Group(
                  label: 'Price',
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: <Widget>[
                      for (int level = 1; level <= 4; level++)
                        Expanded(
                          child: _Choice(
                            label: r'$' * level,
                            selected: _prices.contains(level),
                            onTap: () => setState(
                              () => _prices = _toggled(_prices, level),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                MergeSemantics(
                  child: Row(
                    children: <Widget>[
                      const Expanded(child: _FieldLabel('Open now')),
                      Switch(
                        value: _openNow,
                        onChanged: (bool on) => setState(() => _openNow = on),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Set<T> _toggled<T>(Set<T> set, T value) =>
      set.contains(value) ? (<T>{...set}..remove(value)) : <T>{...set, value};

  Widget _currentLocation() {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return _Group(
      label: 'Where',
      child: Container(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 4, 4, 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          spacing: AppSpacing.sm,
          children: <Widget>[
            Icon(Icons.location_on, color: scheme.tertiary, size: 26),
            Expanded(
              child: Text(
                'Current location',
                style: appTextTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            SmallButton(
              label: 'Change',
              onPressed: () => setState(() => _typingPlace = true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeField() {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return _Group(
      label: 'Where are you eating?',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: <Widget>[
          if (_locationDenied)
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                decoration: BoxDecoration(
                  color: scheme.error,
                  borderRadius: BorderRadius.circular(AppRadii.field),
                ),
                child: Row(
                  spacing: AppSpacing.md,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Location is off. Allow it, or type a place.',
                        style: appTextTheme.labelSmall!.copyWith(
                          color: scheme.onError,
                        ),
                      ),
                    ),
                    SmallButton(
                      label: 'Try again',
                      background: scheme.onError,
                      foreground: Colors.white,
                      onPressed: _useLocation,
                    ),
                  ],
                ),
              ),
            ),
          TextField(
            controller: _place,
            textInputAction: TextInputAction.done,
            style: appTextTheme.bodyMedium,
            decoration: fieldDecoration(
              context,
              fill: scheme.surfaceContainerHighest,
              hint: 'Address, area or ZIP',
            ),
          ),
          if (!_locationDenied)
            SmallButton(
              label: 'Use my current location',
              background: scheme.surfaceContainerHighest,
              foreground: scheme.onSurface,
              onPressed: _useLocation,
            ),
        ],
      ),
    );
  }

  Widget _radiusSlider() {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(child: _FieldLabel('How far')),
            Text(
              '$_radius mi',
              style: appTextTheme.titleSmall!.copyWith(
                fontSize: 22,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
        Slider(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          min: minRadiusMiles.toDouble(),
          max: maxRadiusMiles.toDouble(),
          divisions: maxRadiusMiles - minRadiusMiles,
          value: _radius.toDouble(),
          semanticFormatterCallback: (double v) => '${v.round()} miles',
          onChanged: (double v) => setState(() => _radius = v.round()),
        ),
      ],
    );
  }
}

/// "Your name" and its optional field, shared by setup and join.
class NameField extends StatelessWidget {
  const NameField({required this.controller, this.fill, this.color, super.key});

  final TextEditingController controller;
  final Color? fill;

  /// The label's color, which depends on what it sits on.
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 14,
    children: <Widget>[
      _FieldLabel('Your name', color: color),
      Expanded(
        child: TextField(
          controller: controller,
          maxLength: maxNameLength,
          textCapitalization: TextCapitalization.words,
          autofillHints: const <String>[AutofillHints.givenName],
          style: appTextTheme.bodyMedium,
          decoration: fieldDecoration(
            context,
            fill: fill ?? Theme.of(context).colorScheme.surfaceContainerHighest,
            hint: 'Optional',
          ),
        ),
      ),
    ],
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: appTextTheme.labelMedium!.copyWith(
      color: color ?? Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: <Widget>[_FieldLabel(label), child],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? scheme.primary : scheme.surfaceContainerHighest,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: AppSpacing.sm,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: appTextTheme.labelSmall!.copyWith(
                        fontSize: 16,
                        color: selected ? scheme.onPrimary : scheme.onSurface,
                      ),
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

/// The dashed stand-in for the main button while the place is blank.
class _NeedsPlace extends StatelessWidget {
  const _NeedsPlace();

  @override
  Widget build(BuildContext context) {
    final Color ink = DinderColors.of(context).onGroundHost;
    return Semantics(
      button: true,
      enabled: false,
      child: CustomPaint(
        painter: _DashedPillPainter(ink),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
          child: Center(
            heightFactor: 1,
            child: Text(
              'Add a place to continue',
              style: appTextTheme.labelLarge!.copyWith(color: ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedPillPainter extends CustomPainter {
  const _DashedPillPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = (Offset.zero & size).deflate(1.25);
    canvas.drawPath(
      dashPath(
        Path()..addRRect(
          RRect.fromRectAndRadius(
            rect,
            Radius.circular(min(rect.height, rect.width) / 2),
          ),
        ),
        on: 7,
        off: 6,
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_DashedPillPainter old) => old.color != color;
}
