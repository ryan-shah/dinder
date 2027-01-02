import 'dart:async';
import 'dart:math';

import 'package:dinder/data/providers.dart';
import 'package:dinder/domain/session.dart';
import 'package:dinder/features/load_words.dart';
import 'package:dinder/ui/theme/detail_colors.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/buttons.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:dinder/ui/widgets/panels.dart';
import 'package:dinder/ui/widgets/plate_scene.dart';
import 'package:dinder/ui/widgets/stroke_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

/// The host's wait for a guest, with three ways to invite them.
class LobbyView extends StatefulWidget {
  const LobbyView({required this.session, required this.onEdit, super.key});

  final Session session;
  final VoidCallback onEdit;

  @override
  State<LobbyView> createState() => _LobbyViewState();
}

class _LobbyViewState extends State<LobbyView> {
  bool _copied = false;
  Timer? _copiedTimer;

  String get _link => inviteLink(widget.session.code).toString();

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _link));
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      setState(() => _copied = false);
    });
  }

  Future<void> _share() async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: 'Pick where we eat with me on Dinder: $_link',
          mailToFallbackEnabled: false,
        ),
      );
    } on Exception {
      // Some browsers have no share sheet.
      await _copy();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final DinderColors colors = DinderColors.of(context);
    return FlowPage(
      ground: Ground.shared,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            spacing: 14,
            children: <Widget>[
              RoundIconButton(
                glyph: StrokeGlyph.back,
                label: 'Edit settings',
                onPressed: widget.onEdit,
              ),
              ExcludeSemantics(
                child: GestureDetector(
                  onTap: widget.onEdit,
                  child: GroundText(
                    'Edit settings',
                    (TextTheme t) => t.labelSmall?.copyWith(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
          child: GroundText(
            'Save them a seat',
            (TextTheme t) => t.headlineSmall,
            header: true,
          ),
        ),
        PlateScene.lobby(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: <Widget>[
                Row(
                  spacing: AppSpacing.lg,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      // Fixed, because the QR widget can't report its own height.
                      child: SizedBox.square(
                        dimension: 148,
                        child: QrImageView(
                          data: _link,
                          size: 148,
                          backgroundColor: Colors.white,
                          semanticsLabel: 'QR code for the invite link',
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: DetailColors.ink,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: DetailColors.ink,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Scan this, or enter the code',
                            style: appTextTheme.bodySmall!.copyWith(
                              fontSize: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          FittedBox(
                            child: SelectableText(
                              widget.session.code,
                              style: appTextTheme.titleLarge!.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 4, 4, 4),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _link.replaceFirst(RegExp('^https?://'), ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: appTextTheme.labelSmall!.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      SmallButton(
                        label: _copied ? 'Copied' : 'Copy',
                        semanticLabel: _copied ? null : 'Copy invite link',
                        onPressed: _copy,
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.actionOnShared,
                    foregroundColor: colors.onActionOnShared,
                  ),
                  onPressed: _share,
                  child: const Text('Share invite'),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, AppSpacing.xl, 24, 0),
          child: Semantics(
            liveRegion: true,
            child: GroundText(
              'Waiting for them to join. Swiping starts by itself.',
              textAlign: TextAlign.center,
              (TextTheme t) =>
                  t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

/// Both are in, and the places are being found.
class ConnectedView extends StatelessWidget {
  const ConnectedView({
    required this.session,
    required this.onLeave,
    super.key,
  });

  final Session session;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) => FlowPage(
    ground: Ground.shared,
    actions: <Widget>[
      SecondaryButton(label: 'Leave session', onPressed: onLeave),
    ],
    children: <Widget>[
      PlateScene.connected(session),
      const FlowMessage(
        title: 'You’re both in!',
        message: 'Finding places you might both like.',
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(26, 22, 26, 0),
        child: ExcludeSemantics(
          child: LinearProgressIndicator(
            // A still bar says "working" without moving.
            value: MediaQuery.disableAnimationsOf(context) ? .6 : null,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: DinderColors.of(context).actionOnShared,
            backgroundColor: DetailColors.of(context).progressTrackOnShared,
          ),
        ),
      ),
    ],
  );
}

/// The shape of the first card while its details load.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final DetailColors detail = DetailColors.of(context);
    Widget bar(double width, double height, {double top = 0}) => Container(
      width: width,
      height: height,
      margin: EdgeInsets.only(top: top),
      decoration: BoxDecoration(
        color: detail.skeleton,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
    Widget ghost(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: detail.ghostButton,
        shape: BoxShape.circle,
      ),
    );
    return FlowPage(
      ground: Ground.host,
      actions: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            ghost(AppSizes.swipeButton),
            ghost(AppSizes.undoButton),
            ghost(AppSizes.swipeButton),
          ],
        ),
      ],
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
          child: Semantics(
            liveRegion: true,
            child: GroundText(
              'Plating up your places...',
              (TextTheme t) => t.labelLarge,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Panel(
            radius: AppRadii.card,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: SizedBox.square(
                    dimension: min(
                      AppSizes.cardPlate,
                      MediaQuery.sizeOf(context).width - 72,
                    ),
                    child: CustomPaint(
                      painter: _EmptyPlatePainter(
                        detail.skeleton,
                        Theme.of(context).colorScheme.surface,
                      ),
                    ),
                  ),
                ),
                bar(110, 14, top: 14),
                bar(290, 28, top: 16),
                bar(190, 28, top: 8),
                const SizedBox(height: 14),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: <Widget>[bar(104, 34), bar(84, 34), bar(50, 34)],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyPlatePainter extends CustomPainter {
  const _EmptyPlatePainter(this.plate, this.ring);

  final Color plate;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / AppSizes.cardPlate)
      ..translate(AppSizes.cardPlate / 2, AppSizes.cardPlate / 2)
      ..drawCircle(Offset.zero, AppSizes.cardPlate / 2, Paint()..color = plate)
      ..drawCircle(
        Offset.zero,
        107,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    drawCutlery(canvas, DetailColors.skeletonMark);
  }

  @override
  bool shouldRepaint(_EmptyPlatePainter old) =>
      old.plate != plate || old.ring != ring;
}

/// Nothing fits the settings. Only the host can change them.
class NoPlacesView extends StatelessWidget {
  const NoPlacesView({
    required this.session,
    required this.onEdit,
    required this.onLeave,
    super.key,
  });

  final Session session;
  final VoidCallback onEdit;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final bool host = session.role == SessionRole.host;
    final int miles = session.settings.radiusMiles;
    return FlowPage(
      ground: Ground.host,
      actions: <Widget>[
        if (host)
          FilledButton(onPressed: onEdit, child: const Text('Change settings')),
        SecondaryButton(label: 'Leave session', onPressed: onLeave),
      ],
      children: <Widget>[
        const SizedBox(height: AppSpacing.xxl),
        PlateScene.noPlaces(),
        FlowMessage(
          title: 'Nothing on the menu',
          message: host
              ? 'No places fit your settings within $miles '
                    '${miles == 1 ? 'mile' : 'miles'}. Go farther or drop a filter.'
              : 'No places fit the settings. '
                    '${session.partner?.name ?? 'Your host'} can change them, '
                    'and you’ll start as soon as that’s done.',
        ),
      ],
    );
  }
}

/// The places were found but their details didn't load.
class LoadFailedView extends StatelessWidget {
  const LoadFailedView({
    required this.problem,
    required this.onRetry,
    required this.onLeave,
    super.key,
  });

  final LoadProblem problem;
  final VoidCallback onRetry;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) => FlowPage(
    ground: Ground.host,
    actions: <Widget>[
      // Trying again can't help until tomorrow.
      if (problem != LoadProblem.dailyLimit)
        FilledButton(onPressed: onRetry, child: const Text('Try again')),
      SecondaryButton(label: 'Leave session', onPressed: onLeave),
    ],
    children: <Widget>[
      const SizedBox(height: AppSpacing.xxl),
      PlateScene.noPlaces(),
      FlowMessage(
        title: loadWords(problem).title,
        message: loadWords(problem).message,
      ),
    ],
  );
}
