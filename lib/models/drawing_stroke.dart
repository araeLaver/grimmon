import 'package:flutter/material.dart';

class DrawingStroke {
  final List<Offset> points;
  final Color color;
  final double strokeWidth;
  final bool isEraser;

  const DrawingStroke({
    required this.points,
    required this.color,
    required this.strokeWidth,
    this.isEraser = false,
  });

  DrawingStroke copyWithPoint(Offset point) {
    return DrawingStroke(
      points: [...points, point],
      color: color,
      strokeWidth: strokeWidth,
      isEraser: isEraser,
    );
  }
}
