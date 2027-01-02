import 'package:flutter/material.dart';

/// The mockups' heavy rounded icons, which Material's set doesn't match.
enum StrokeGlyph {
  nope(box: 30, stroke: 4.5),
  like(box: 30, stroke: 4.5),
  undo(box: 24, stroke: 2.8),
  back(box: 24, stroke: 3.4),
  close(box: 24, stroke: 3.4),
  offline(box: 24, stroke: 2.8),
  alert(box: 24, stroke: 3);

  const StrokeGlyph({required this.box, required this.stroke});

  final double box;
  final double stroke;

  Path get _path {
    final Path p = Path();
    switch (this) {
      case nope:
        p
          ..moveTo(6, 6)
          ..lineTo(24, 24)
          ..moveTo(24, 6)
          ..lineTo(6, 24);
      case like:
        p
          ..moveTo(4, 16)
          ..lineTo(12, 24)
          ..lineTo(26, 7);
      case undo:
        p
          ..moveTo(8, 4)
          ..lineTo(3, 9)
          ..lineTo(8, 14)
          ..moveTo(3, 9)
          ..lineTo(14, 9)
          ..arcToPoint(const Offset(14, 21), radius: const Radius.circular(6))
          ..lineTo(10, 21);
      case back:
        p
          ..moveTo(15, 4)
          ..lineTo(7, 12)
          ..lineTo(15, 20);
      case close:
        p
          ..moveTo(4, 8)
          ..lineTo(12, 16)
          ..lineTo(20, 8);
      case offline:
        p
          ..moveTo(2, 9)
          ..arcToPoint(const Offset(22, 9), radius: const Radius.circular(15))
          ..moveTo(6, 13.5)
          ..arcToPoint(const Offset(18, 13.5), radius: const Radius.circular(9))
          ..moveTo(12, 18.5)
          ..lineTo(12, 18.6)
          ..moveTo(3, 3)
          ..lineTo(21, 21);
      case alert:
        p
          ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 10))
          ..moveTo(12, 6.5)
          ..lineTo(12, 12.5)
          ..moveTo(12, 17)
          ..lineTo(12, 17.1);
    }
    return p;
  }
}

/// Decorative. Put the meaning in the button's label.
class StrokeIcon extends StatelessWidget {
  const StrokeIcon(this.glyph, {required this.size, this.color, super.key});

  final StrokeGlyph glyph;
  final double size;

  /// Defaults to the surrounding text color.
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StrokePainter(
      glyph,
      color ?? DefaultTextStyle.of(context).style.color!,
    ),
  );
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter(this.glyph, this.color);

  final StrokeGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / glyph.box);
    canvas.drawPath(
      glyph._path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = glyph.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.glyph != glyph || old.color != color;
}
