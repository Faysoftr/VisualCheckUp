import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Standard 20-sector regulation dartboard painter ported from Social Formula
/// Bank for VisualCheckUp's Dart Throw contest mode.
class DartBoardPainter extends CustomPainter {
  const DartBoardPainter({required this.primaryColor});

  final Color primaryColor;

  static const List<int> sectorNumbers = [
    20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5,
  ];

  /// Computes exact regulation dart score from normalized `(0..1, 0..1)` board
  /// coordinates centered at `(0.5, 0.5)`.
  static int scoreForNormalizedPoint(double x, double y) {
    final dx = x - 0.5;
    final dy = y - 0.5;
    final distance = math.sqrt(dx * dx + dy * dy);

    if (distance < 0.040) return 50; // Inner Bullseye
    if (distance < 0.090) return 25; // Outer Bullseye
    if (distance > 0.465) return 0; // Outside board

    final angle = math.atan2(dy, dx);
    var theta = angle + (math.pi / 2);
    if (theta < 0) theta += 2 * math.pi;
    theta += math.pi / 20;
    if (theta >= 2 * math.pi) theta -= 2 * math.pi;

    final index = (theta / (math.pi / 10)).floor();
    final baseScore = sectorNumbers[index % 20];

    if (distance >= 0.250 && distance <= 0.290) return baseScore * 3; // Treble
    if (distance >= 0.425 && distance <= 0.465) return baseScore * 2; // Double
    return baseScore;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    final paint = Paint()..style = PaintingStyle.fill;

    // Outer board edge
    paint.color = const Color(0xFF16161E);
    canvas.drawCircle(center, radius, paint);

    // Glowing border ring
    paint
      ..style = PaintingStyle.stroke
      ..color = primaryColor
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius, paint);
    paint.style = PaintingStyle.fill;

    final innerBullRadius = radius * 0.08;
    final outerBullRadius = radius * 0.18;
    final trebleInnerRadius = radius * 0.50;
    final trebleOuterRadius = radius * 0.58;
    final doubleInnerRadius = radius * 0.85;
    final doubleOuterRadius = radius * 0.93;

    const segmentAngle = (2 * math.pi) / 20;
    const startOffset = -math.pi / 2 - (segmentAngle / 2);

    for (var i = 0; i < 20; i++) {
      final isEven = i.isEven;
      final startAngle = startOffset + (i * segmentAngle);

      paint.color = isEven ? const Color(0xFF222222) : const Color(0xFFFDEBB3);
      _drawSegment(
        canvas,
        center,
        outerBullRadius,
        trebleInnerRadius,
        startAngle,
        segmentAngle,
        paint,
      );

      paint.color = isEven ? const Color(0xFFE53935) : const Color(0xFF43A047);
      _drawSegment(
        canvas,
        center,
        trebleInnerRadius,
        trebleOuterRadius,
        startAngle,
        segmentAngle,
        paint,
      );

      paint.color = isEven ? const Color(0xFF222222) : const Color(0xFFFDEBB3);
      _drawSegment(
        canvas,
        center,
        trebleOuterRadius,
        doubleInnerRadius,
        startAngle,
        segmentAngle,
        paint,
      );

      paint.color = isEven ? const Color(0xFFE53935) : const Color(0xFF43A047);
      _drawSegment(
        canvas,
        center,
        doubleInnerRadius,
        doubleOuterRadius,
        startAngle,
        segmentAngle,
        paint,
      );

      _drawNumber(
        canvas,
        center,
        radius * 0.965,
        startAngle + (segmentAngle / 2),
        sectorNumbers[i].toString(),
      );
    }

    paint.color = const Color(0xFF43A047);
    canvas.drawCircle(center, outerBullRadius, paint);

    paint.color = const Color(0xFFE53935);
    canvas.drawCircle(center, innerBullRadius, paint);

    paint
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: 0.4)
      ..strokeWidth = 1.0;

    for (var i = 0; i < 20; i++) {
      final angle = startOffset + (i * segmentAngle);
      canvas.drawLine(
        Offset(
          center.dx + outerBullRadius * math.cos(angle),
          center.dy + outerBullRadius * math.sin(angle),
        ),
        Offset(
          center.dx + doubleOuterRadius * math.cos(angle),
          center.dy + doubleOuterRadius * math.sin(angle),
        ),
        paint,
      );
    }

    canvas.drawCircle(center, trebleInnerRadius, paint);
    canvas.drawCircle(center, trebleOuterRadius, paint);
    canvas.drawCircle(center, doubleInnerRadius, paint);
    canvas.drawCircle(center, doubleOuterRadius, paint);
    canvas.drawCircle(center, outerBullRadius, paint);
    canvas.drawCircle(center, innerBullRadius, paint);
  }

  void _drawSegment(
    Canvas canvas,
    Offset center,
    double innerRadius,
    double outerRadius,
    double startAngle,
    double sweepAngle,
    Paint paint,
  ) {
    final path = Path()
      ..arcTo(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        sweepAngle,
        false,
      )
      ..arcTo(
        Rect.fromCircle(center: center, radius: innerRadius),
        startAngle + sweepAngle,
        -sweepAngle,
        false,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawNumber(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    String text,
  ) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final textCenter = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.save();
    canvas.translate(textCenter.dx, textCenter.dy);
    canvas.rotate(angle + math.pi / 2);
    textPainter.paint(
      canvas,
      Offset(-textPainter.width / 2, -textPainter.height / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DartBoardPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor;
}
