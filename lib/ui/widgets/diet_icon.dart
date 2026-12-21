import 'package:flutter/material.dart';

class DietTabIcon extends StatelessWidget {
  const DietTabIcon({super.key, required this.color, this.size = 22});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _DietTabIconPainter(color),
    );
  }
}

class _DietTabIconPainter extends CustomPainter {
  const _DietTabIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.068
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    double x(double v) => size.width * (v / 24);
    double y(double v) => size.height * (v / 24);

    canvas.drawLine(Offset(x(7.6), y(3.6)), Offset(x(7.6), y(20.4)), stroke);
    canvas.drawLine(Offset(x(4.8), y(3.6)), Offset(x(4.8), y(9.4)), stroke);
    canvas.drawLine(Offset(x(10.4), y(3.6)), Offset(x(10.4), y(9.4)), stroke);
    canvas.drawLine(Offset(x(4.8), y(9.4)), Offset(x(10.4), y(9.4)), stroke);

    canvas.drawLine(Offset(x(16.4), y(3.6)), Offset(x(16.4), y(20.4)), stroke);
    final blade = Path()
      ..moveTo(x(16.4), y(3.6))
      ..cubicTo(x(18.6), y(4.2), x(19.6), y(6.1), x(19.6), y(8.2))
      ..lineTo(x(19.6), y(10.6))
      ..lineTo(x(16.4), y(10.6));
    canvas.drawPath(blade, stroke);
  }

  @override
  bool shouldRepaint(covariant _DietTabIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
