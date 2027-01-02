import 'package:dinder/data/providers.dart';
import 'package:dinder/domain/repositories.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/features/start/host_setup_screen.dart';
import 'package:dinder/ui/routing/app_router.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/panels.dart';
import 'package:dinder/ui/widgets/plate_scene.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Code entry for the guest. Invite links open it with the [code] filled in.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({this.code, super.key});

  final String? code;

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  late final TextEditingController _code = TextEditingController(
    text: _cleanCode(widget.code ?? ''),
  );
  final TextEditingController _name = TextEditingController();
  JoinProblem? _problem;
  bool _busy = false;

  static String _cleanCode(String typed) {
    final String cleaned = typed.toUpperCase().replaceAll(
      RegExp('[^A-Z0-9]'),
      '',
    );
    return cleaned.length > sessionCodeLength
        ? cleaned.substring(0, sessionCodeLength)
        : cleaned;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_busy) return;
    if (_code.text.length != sessionCodeLength) {
      setState(() => _problem = JoinProblem.badCode);
      return;
    }
    _busy = true;
    try {
      final String id = await ref
          .read(sessionRepositoryProvider)
          .join(code: _code.text, name: cleanName(_name.text));
      if (mounted) context.go(AppRoutes.session(id));
    } on JoinException catch (e) {
      if (mounted) setState(() => _problem = e.problem);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => switch (_problem) {
    JoinProblem.expired => _closed(
      scene: PlateScene.expired(),
      title: 'Table’s cleared',
      message:
          'This session has expired. Ask your host for a new invite, or start '
          'your own.',
    ),
    JoinProblem.full => _closed(
      scene: PlateScene.full(),
      title: 'Table’s full',
      message:
          'Two people are already in this session, and that’s the limit. You '
          'can start your own.',
    ),
    JoinProblem.badCode || null => _entry(),
  };

  Widget _back() => Padding(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Align(
      alignment: Alignment.centerLeft,
      child: RoundIconButton(
        glyph: StrokeGlyph.back,
        label: 'Back',
        onPressed: () => context.go(AppRoutes.home),
      ),
    ),
  );

  Widget _closed({
    required Widget scene,
    required String title,
    required String message,
  }) => FlowPage(
    ground: Ground.guest,
    actions: <Widget>[
      FilledButton(
        onPressed: () => context.go(AppRoutes.host),
        child: const Text('Host a session'),
      ),
      SecondaryButton(
        label: 'Enter another code',
        onPressed: () => setState(() {
          _problem = null;
          _code.clear();
        }),
      ),
    ],
    children: <Widget>[
      _back(),
      scene,
      FlowMessage(title: title, message: message),
    ],
  );

  Widget _entry() {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool dark = scheme.brightness == Brightness.dark;
    final Color ink = DinderColors.of(context).onGroundGuest;
    final bool bad = _problem == JoinProblem.badCode;
    return FlowPage(
      ground: Ground.guest,
      actions: <Widget>[
        FilledButton(onPressed: _join, child: Text(bad ? 'Try again' : 'Join')),
      ],
      children: <Widget>[
        Stack(
          clipBehavior: Clip.none,
          children: <Widget>[PlateScene.join(), _back()],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GroundText(
                'Pull up a chair',
                (TextTheme t) => t.headlineLarge,
                header: true,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Session code',
                style: appTextTheme.labelMedium!.copyWith(color: ink),
              ),
              const SizedBox(height: 10),
              Semantics(
                label: 'Session code',
                // Already large, and all six characters have to fit.
                child: MediaQuery.withNoTextScaling(
                  child: TextField(
                    controller: _code,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _join(),
                    inputFormatters: <TextInputFormatter>[
                      TextInputFormatter.withFunction((_, TextEditingValue v) {
                        final String code = _cleanCode(v.text);
                        return TextEditingValue(
                          text: code,
                          selection: TextSelection.collapsed(
                            offset: v.selection.baseOffset.clamp(
                              0,
                              code.length,
                            ),
                          ),
                        );
                      }),
                    ],
                    style: appTextTheme.headlineMedium!.copyWith(
                      letterSpacing: 4,
                      color: scheme.onSurface,
                    ),
                    decoration:
                        fieldDecoration(
                          context,
                          fill: scheme.surface,
                          hint: 'ABC123',
                          radius: 28,
                          borderWidth: 4,
                          borderColor: bad
                              ? (dark ? scheme.error : scheme.onSurface)
                              : null,
                        ).copyWith(
                          hintStyle: TextStyle(
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: .35,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 18,
                          ),
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (bad)
                _BadCode(
                  background: dark ? scheme.error : scheme.inverseSurface,
                  foreground: dark ? scheme.onError : scheme.onInverseSurface,
                )
              else
                Text(
                  'It’s 6 letters and numbers. If they sent a link or QR code, '
                  'open that and skip this step.',
                  style: appTextTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              const SizedBox(height: 18),
              NameField(controller: _name, fill: scheme.surface, color: ink),
            ],
          ),
        ),
      ],
    );
  }
}

class _BadCode extends StatelessWidget {
  const _BadCode({required this.background, required this.foreground});

  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: <Widget>[
          StrokeIcon(StrokeGlyph.alert, size: 24, color: foreground),
          Expanded(
            child: Text(
              'No session has that code. Check it with your host and try again.',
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
