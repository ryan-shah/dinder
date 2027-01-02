import 'dart:math';

import 'package:dinder/domain/session.dart';
import 'package:dinder/ui/theme/detail_colors.dart';
import 'package:dinder/ui/theme/theme.dart';
import 'package:dinder/ui/widgets/flow_page.dart';
import 'package:flutter/material.dart';

/// The width every scene is drawn at, from the mockups.
const double _sceneWidth = 390;

typedef _Draw =
    void Function(_Pen pen, DinderColors colors, DetailColors detail);

class _Label {
  const _Label(this.center, this.text, this.color);

  final Offset center;
  final String text;
  final Color color;
}

Color plateColor(DinderColors colors, SessionRole role) =>
    role == SessionRole.host ? colors.plateHost : colors.plateGuest;

/// A plate illustration. Yellow is always the host and tomato the guest, with the host on the
/// left. Plates overlap only when two people are together.
class PlateScene extends StatelessWidget {
  const PlateScene._({
    required this.height,
    required this.description,
    required this._draw,
    this._labels = const <_Label>[],
  });

  /// The home screen artwork.
  factory PlateScene.home() => PlateScene._(
    height: 430,
    description: null,
    draw: (_Pen pen, DinderColors colors, _) {
      const Offset host = Offset(118, 160);
      const Offset guest = Offset(290, 236);
      pen
        ..pair(host, guest, 178, colors.plateHost, colors, colors.plateGuest)
        ..ring(host, 128)
        ..ring(guest, 128)
        ..cutlery(const Offset(206, 198), degrees: 24);
    },
  );

  /// The corner plate on the join screen.
  factory PlateScene.join() => PlateScene._(
    height: 216,
    description: null,
    draw: (_Pen pen, _, DetailColors detail) {
      const Offset center = Offset(292, 40);
      pen
        ..disc(center, 170, detail.joinPlate)
        ..ring(center, 122)
        ..cutlery(const Offset(286, 76), degrees: 24, scale: .9);
    },
  );

  factory PlateScene.lobby() => PlateScene._(
    height: 184,
    description: 'Your plate is set. The other is still empty.',
    draw: (_Pen pen, DinderColors colors, _) {
      const Offset you = Offset(130, 92);
      pen
        ..disc(you, 88, colors.plateHost)
        ..ring(you, 63)
        ..dashed(
          Path()
            ..moveTo(214, 20)
            ..arcToPoint(
              const Offset(214, 164),
              radius: const Radius.circular(86),
              largeArc: true,
            ),
          Colors.white,
        );
    },
    labels: const <_Label>[
      _Label(Offset(130, 92), 'You', DetailColors.ink),
      _Label(Offset(276, 92), 'Them', Colors.white),
    ],
  );

  factory PlateScene.connected(Session session) {
    final (String host, String guest) = _names(session);
    return PlateScene._(
      height: 430,
      description: 'Two plates overlapping',
      draw: (_Pen pen, DinderColors colors, _) {
        const Offset left = Offset(98, 230);
        const Offset right = Offset(292, 230);
        pen
          ..pair(left, right, 165, colors.plateHost, colors, colors.plateGuest)
          ..ring(left, 119)
          ..ring(right, 119)
          ..cutlery(const Offset(190, 230));
      },
      labels: <_Label>[
        _Label(const Offset(66, 230), host, DetailColors.ink),
        _Label(const Offset(324, 230), guest, DetailColors.ink),
      ],
    );
  }

  factory PlateScene.noMatches(Session session) {
    final (String host, String guest) = _names(session);
    return PlateScene._(
      height: 350,
      description: 'Two plates that do not touch',
      draw: (_Pen pen, DinderColors colors, _) {
        const Offset left = Offset(66, 150);
        const Offset right = Offset(324, 214);
        pen
          ..disc(left, 118, colors.plateHost)
          ..ring(left, 88)
          ..disc(right, 118, colors.plateGuest)
          ..ring(right, 88);
      },
      labels: <_Label>[
        _Label(const Offset(76, 150), host, DetailColors.ink),
        _Label(const Offset(314, 214), guest, DetailColors.ink),
      ],
    );
  }

  factory PlateScene.waiting(Session session) {
    final bool hosting = session.role == SessionRole.host;
    const Offset left = Offset(104, 150);
    const Offset right = Offset(290, 220);
    final Offset you = hosting ? left : right;
    final Offset them = hosting ? right : left;
    return PlateScene._(
      height: 350,
      description: 'Your plate is done, and the other is still going',
      draw: (_Pen pen, DinderColors colors, _) {
        pen
          ..disc(left, 96, colors.plateHost)
          ..ring(left, 74)
          ..disc(right, 96, colors.plateGuest)
          ..ring(right, 74)
          ..line(
            Path()
              ..moveTo(you.dx - 34, you.dy - 2)
              ..relativeLineTo(22, 22)
              ..relativeLineTo(38, -52),
            13,
          );
        for (final double x in <double>[-26, 0, 26]) {
          pen.disc(them + Offset(x, -14), 9, DetailColors.ink);
        }
      },
      labels: <_Label>[
        _Label(you + const Offset(0, 48), 'You', DetailColors.ink),
        _Label(
          them + const Offset(0, 28),
          session.partnerName,
          DetailColors.ink,
        ),
      ],
    );
  }

  factory PlateScene.partnerLeft(Session session) {
    final bool hosting = session.role == SessionRole.host;
    const Offset left = Offset(112, 150);
    const Offset right = Offset(284, 222);
    final Offset you = hosting ? left : right;
    final Offset them = hosting ? right : left;
    return PlateScene._(
      height: 340,
      description: 'Your plate beside an empty space where your partner was',
      draw: (_Pen pen, DinderColors colors, _) {
        pen
          ..disc(you, 96, plateColor(colors, session.role))
          ..ring(you, 72)
          ..dashed(
            Path()..addOval(Rect.fromCircle(center: them, radius: 88)),
            Colors.white,
          );
      },
      labels: <_Label>[
        _Label(you, 'You', DetailColors.ink),
        _Label(them, session.partnerName, Colors.white),
      ],
    );
  }

  factory PlateScene.noPlaces() => PlateScene._(
    height: 340,
    description: 'An empty plate under a magnifying glass',
    draw: (_Pen pen, _, DetailColors detail) {
      const Offset center = Offset(195, 168);
      pen
        ..disc(center, 156, detail.emptyPlate)
        ..ring(center, 112)
        ..line(Path()..addOval(Rect.fromCircle(center: center, radius: 58)), 12)
        ..line(
          Path()
            ..moveTo(237, 210)
            ..lineTo(282, 255),
          20,
        )
        ..line(
          Path()
            ..moveTo(176, 190)
            ..relativeQuadraticBezierTo(19, -20, 38, 0),
          8,
        )
        ..disc(const Offset(176, 154), 7, DetailColors.ink)
        ..disc(const Offset(214, 154), 7, DetailColors.ink);
    },
  );

  factory PlateScene.expired() => PlateScene._(
    height: 330,
    description: 'An empty plate with crumbs',
    draw: (_Pen pen, _, _) {
      const Offset center = Offset(195, 168);
      pen
        ..disc(center, 156, Colors.white)
        ..ring(center, 112);
      for (final (double x, double y, double r) in <(double, double, double)>[
        (132, 120, 6),
        (150, 104, 4),
        (118, 146, 4),
        (244, 226, 6),
        (262, 210, 4),
        (232, 244, 3),
        (160, 232, 4),
      ]) {
        pen.disc(Offset(x, y), r, DetailColors.crumb);
      }
      pen.cutlery(const Offset(190, 172), degrees: 38, scale: 1.15);
    },
  );

  factory PlateScene.full() => PlateScene._(
    height: 330,
    description: 'Two plates together and a third left out',
    draw: (_Pen pen, DinderColors colors, DetailColors detail) {
      const Offset left = Offset(122, 120);
      const Offset right = Offset(252, 120);
      pen
        ..pair(left, right, 108, colors.plateHost, colors, detail.otherPlate)
        ..ring(left, 78)
        ..ring(right, 78)
        ..dashed(
          Path()..addOval(
            Rect.fromCircle(center: const Offset(330, 270), radius: 50),
          ),
          colors.onGroundGuest,
        )
        ..line(
          Path()
            ..moveTo(314, 254)
            ..lineTo(346, 286)
            ..moveTo(346, 254)
            ..lineTo(314, 286),
          7,
          color: colors.onGroundGuest,
        );
    },
  );

  final double height;

  /// Null when it is only decoration.
  final String? description;
  final _Draw _draw;
  final List<_Label> _labels;

  static (String host, String guest) _names(Session s) =>
      s.role == SessionRole.host
      ? ('You', s.partnerName)
      : (s.partnerName, 'You');

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final double scale = min(
      min(screen.width, flowColumnWidth) / _sceneWidth,
      screen.height * .5 / height,
    );
    final Widget art = SizedBox(
      height: height * scale,
      child: FittedBox(
        child: SizedBox(
          width: _sceneWidth,
          height: height,
          child: CustomPaint(
            painter: _ScenePainter(
              _draw,
              DinderColors.of(context),
              DetailColors.of(context),
            ),
            child: Stack(
              children: <Widget>[
                for (final _Label label in _labels)
                  Positioned(
                    left: label.center.dx - 65,
                    top: label.center.dy - 20,
                    width: 130,
                    height: 40,
                    child: Center(
                      child: Text(
                        label.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Part of the picture, so it scales with it.
                        textScaler: TextScaler.noScaling,
                        style: appTextTheme.labelLarge!.copyWith(
                          fontSize: 24,
                          color: label.color,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return description == null
        ? ExcludeSemantics(child: art)
        : Semantics(
            image: true,
            label: description,
            excludeSemantics: true,
            child: art,
          );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.draw, this.colors, this.detail);

  final _Draw draw;
  final DinderColors colors;
  final DetailColors detail;

  @override
  void paint(Canvas canvas, Size size) => draw(_Pen(canvas), colors, detail);

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.draw != draw || old.colors != colors || old.detail != detail;
}

class _Pen {
  const _Pen(this.canvas);

  final Canvas canvas;

  void disc(Offset center, double radius, Color color) =>
      canvas.drawCircle(center, radius, Paint()..color = color);

  void ring(Offset center, double radius) => canvas.drawCircle(
    center,
    radius,
    Paint()
      ..color = DetailColors.ink.withValues(alpha: .25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  /// Two equal plates with the overlap filled in.
  void pair(
    Offset left,
    Offset right,
    double radius,
    Color leftColor,
    DinderColors colors,
    Color rightColor,
  ) {
    disc(left, radius, leftColor);
    disc(right, radius, rightColor);
    canvas
      ..save()
      ..clipPath(
        Path()..addOval(Rect.fromCircle(center: left, radius: radius)),
      );
    disc(right, radius, colors.plateOverlap);
    canvas.restore();
  }

  void line(Path path, double width, {Color color = DetailColors.ink}) =>
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

  void dashed(Path path, Color color) =>
      line(dashPath(path, on: 12, off: 11), 4, color: color);

  void cutlery(Offset at, {double degrees = 0, double scale = 1}) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(degrees * pi / 180)
      ..scale(scale);
    drawCutlery(canvas, DetailColors.ink);
    canvas.restore();
  }
}

/// A fork and knife about 110 by 140, around the origin.
void drawCutlery(Canvas canvas, Color color) => _Pen(canvas).line(
  Path()
    ..moveTo(-24, -66)
    ..lineTo(-24, -32)
    ..arcToPoint(
      const Offset(4, -32),
      radius: const Radius.circular(14),
      clockwise: false,
    )
    ..lineTo(4, -66)
    ..moveTo(-10, -66)
    ..lineTo(-10, 70)
    ..moveTo(30, 70)
    ..lineTo(30, -66)
    ..relativeCubicTo(20, 10, 24, 48, 18, 72)
    ..lineTo(30, 6),
  9,
  color: color,
);

Path dashPath(Path source, {required double on, required double off}) {
  final Path dashed = Path();
  for (final metric in source.computeMetrics()) {
    for (double at = 0; at < metric.length; at += on + off) {
      dashed.addPath(
        metric.extractPath(at, min(at + on, metric.length)),
        Offset.zero,
      );
    }
  }
  return dashed;
}
