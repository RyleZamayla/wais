import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The four ideas behind the app's name, in reading order: Wallet, Accounts, Income, Spending.
/// Each has its own colour (the strokes of the W mark) and a simple glyph for the About screen.
enum WaisPart {
  wallet(AppColors.wallet),
  accounts(AppColors.accent),
  income(AppColors.incomeBlue),
  spending(AppColors.expenseRed);

  const WaisPart(this.color);
  final Color color;
}

/// One glyph on its own tile, e.g. beside an explanation.
class WaisTile extends StatelessWidget {
  const WaisTile(this.part, {super.key, this.size = 40});
  final WaisPart part;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _TilePainter(part)),
  );
}

/// The whole mark: a W that zigzags down and up, like money going out and coming in. One stroke per
/// idea in the name, in the same colours as [WaisPart]. Drawn from the same corners as the app icon
/// (`tool/make_icons.py`): keep the two in step.
class WaisMark extends StatelessWidget {
  const WaisMark({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _MarkPainter()),
  );
}

const _ink = Color(
  0xFF0F1A24,
); // glyph colour on a tile: the app's navy background
const _wCorners = [
  Offset(0.17, 0.27),
  Offset(0.335, 0.73),
  Offset(0.5, 0.40),
  Offset(0.665, 0.73),
  Offset(0.83, 0.27),
];
const _wStroke = 0.115;

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * 0.24)),
      Paint()..color = AppColors.surfaceHigh,
    );
    for (var i = 0; i < 4; i++) {
      final paint = Paint()
        ..color = WaisPart.values[i].color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _wStroke * s
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(_wCorners[i] * s, _wCorners[i + 1] * s, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _TilePainter extends CustomPainter {
  _TilePainter(this.part);
  final WaisPart part;

  @override
  void paint(Canvas canvas, Size size) => _paintTile(canvas, size.width, part);

  @override
  bool shouldRepaint(covariant _TilePainter old) => old.part != part;
}

/// Draws one tile (a rounded square in the part's colour with its glyph) into a square of side [t].
/// The glyph coordinates are fractions of the tile and are mirrored in `tool/make_icons.py`.
void _paintTile(Canvas canvas, double t, WaisPart part) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, t, t),
      Radius.circular(t * 0.26),
    ),
    Paint()..color = part.color,
  );
  final ink = Paint()..color = _ink;
  Rect r(double l, double tp, double rt, double b) =>
      Rect.fromLTRB(l * t, tp * t, rt * t, b * t);
  RRect rr(double l, double tp, double rt, double b, double radius) =>
      RRect.fromRectAndRadius(r(l, tp, rt, b), Radius.circular(radius * t));
  Path poly(List<List<double>> pts) {
    final p = Path()..moveTo(pts.first[0] * t, pts.first[1] * t);
    for (final q in pts.skip(1)) {
      p.lineTo(q[0] * t, q[1] * t);
    }
    return p..close();
  }

  switch (part) {
    case WaisPart.wallet:
      canvas.drawRRect(rr(0.14, 0.30, 0.86, 0.80, 0.10), ink);
      canvas.drawCircle(
        Offset(0.70 * t, 0.55 * t),
        0.06 * t,
        Paint()..color = part.color,
      );
    case WaisPart.accounts:
      canvas.drawPath(
        poly([
          [0.5, 0.14],
          [0.88, 0.38],
          [0.12, 0.38],
        ]),
        ink,
      );
      for (final x in [0.20, 0.44, 0.68]) {
        canvas.drawRect(r(x, 0.46, x + 0.12, 0.72), ink);
      }
      canvas.drawRect(r(0.14, 0.78, 0.86, 0.86), ink);
    case WaisPart.income:
      canvas.drawRect(r(0.43, 0.16, 0.57, 0.52), ink);
      canvas.drawPath(
        poly([
          [0.25, 0.46],
          [0.75, 0.46],
          [0.5, 0.74],
        ]),
        ink,
      );
      canvas.drawRect(r(0.20, 0.80, 0.80, 0.88), ink);
    case WaisPart.spending:
      canvas.drawRect(r(0.20, 0.12, 0.80, 0.20), ink);
      canvas.drawRect(r(0.43, 0.48, 0.57, 0.84), ink);
      canvas.drawPath(
        poly([
          [0.25, 0.54],
          [0.75, 0.54],
          [0.5, 0.26],
        ]),
        ink,
      );
  }
}
