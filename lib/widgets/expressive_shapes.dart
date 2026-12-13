import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Grouped corner radius for stacked multi-item lists and tightly coupled
/// Bento clusters: 24dp outer corners, 6dp inner seams.
BorderRadius groupedCornerShape(
  int index,
  int totalCount, {
  double outer = 24,
  double inner = 6,
}) {
  if (totalCount <= 1) {
    return BorderRadius.circular(outer);
  }
  if (index <= 0) {
    return BorderRadius.vertical(
      top: Radius.circular(outer),
      bottom: Radius.circular(inner),
    );
  }
  if (index >= totalCount - 1) {
    return BorderRadius.vertical(
      top: Radius.circular(inner),
      bottom: Radius.circular(outer),
    );
  }
  return BorderRadius.circular(inner);
}

enum ExpressivePolygon { sunny, cookie7, cookie9, clover4, pentagon }

Path buildExpressivePolygonPath(ExpressivePolygon polygon, Size size) {
  final cx = size.width / 2;
  final cy = size.height / 2;
  final maxR = math.min(cx, cy);

  if (polygon == ExpressivePolygon.pentagon) {
    const sides = 5;
    final vertices = List<Offset>.generate(sides, (i) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / sides;
      return Offset(cx + maxR * math.cos(angle), cy + maxR * math.sin(angle));
    });

    final path = Path();
    const cornerFraction = 0.24;
    for (var i = 0; i < sides; i++) {
      final prev = vertices[(i - 1 + sides) % sides];
      final curr = vertices[i];
      final next = vertices[(i + 1) % sides];
      final start = Offset.lerp(curr, prev, cornerFraction)!;
      final end = Offset.lerp(curr, next, cornerFraction)!;
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, end.dx, end.dy);
    }
    path.close();
    return path;
  }

  final int lobes;
  final double baseFactor;
  final double ampFactor;
  final double phaseOffset;

  switch (polygon) {
    case ExpressivePolygon.sunny:
      lobes = 12;
      baseFactor = 0.85;
      ampFactor = 0.15;
      phaseOffset = 0;
    case ExpressivePolygon.cookie7:
      lobes = 7;
      baseFactor = 0.88;
      ampFactor = 0.12;
      phaseOffset = -math.pi / 2;
    case ExpressivePolygon.cookie9:
      lobes = 9;
      baseFactor = 0.89;
      ampFactor = 0.11;
      phaseOffset = -math.pi / 2;
    case ExpressivePolygon.clover4:
      lobes = 4;
      baseFactor = 0.78;
      ampFactor = 0.22;
      phaseOffset = math.pi / 4;
    case ExpressivePolygon.pentagon:
      lobes = 5;
      baseFactor = 0.90;
      ampFactor = 0.10;
      phaseOffset = -math.pi / 2;
  }

  final baseR = maxR * baseFactor;
  final amp = maxR * ampFactor;
  const steps = 120;
  final path = Path();

  for (var i = 0; i <= steps; i++) {
    final theta = (2 * math.pi * i) / steps;
    final r = baseR + amp * math.cos(lobes * (theta - phaseOffset));
    final x = cx + r * math.cos(theta);
    final y = cy + r * math.sin(theta);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}

class ExpressivePolygonClipper extends CustomClipper<Path> {
  final ExpressivePolygon polygon;

  const ExpressivePolygonClipper({required this.polygon});

  @override
  Path getClip(Size size) => buildExpressivePolygonPath(polygon, size);

  @override
  bool shouldReclip(covariant ExpressivePolygonClipper oldClipper) {
    return oldClipper.polygon != polygon;
  }
}

class ExpressivePolygonBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? backgroundColor;
  final ExpressivePolygon polygon;
  final double size;
  final double iconSize;

  const ExpressivePolygonBadge({
    super.key,
    required this.icon,
    required this.color,
    this.backgroundColor,
    this.polygon = ExpressivePolygon.cookie9,
    this.size = 44,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bg =
        backgroundColor ??
        Color.alphaBlend(
          color.withValues(alpha: isDark ? 0.22 : 0.16),
          isDark
              ? scheme.surfaceContainerHighest
              : scheme.surfaceContainerLowest,
        );

    return SizedBox(
      width: size,
      height: size,
      child: ClipPath(
        clipper: ExpressivePolygonClipper(polygon: polygon),
        child: ColoredBox(
          color: bg,
          child: Center(
            child: Icon(icon, color: color, size: iconSize),
          ),
        ),
      ),
    );
  }
}

class ExpressiveWatermark extends StatefulWidget {
  final ExpressivePolygon polygon;
  final Color color;
  final double alpha;
  final double size;

  const ExpressiveWatermark({
    super.key,
    required this.polygon,
    required this.color,
    this.alpha = 0.07,
    this.size = 112,
  });

  @override
  State<ExpressiveWatermark> createState() => _ExpressiveWatermarkState();
}

class _ExpressiveWatermarkState extends State<ExpressiveWatermark> {
  Path? _cachedPath;
  Size? _cachedSize;
  ExpressivePolygon? _cachedPolygon;

  Path _resolvePath(Size size) {
    if (_cachedPath != null &&
        _cachedSize == size &&
        _cachedPolygon == widget.polygon) {
      return _cachedPath!;
    }
    _cachedSize = size;
    _cachedPolygon = widget.polygon;
    _cachedPath = buildExpressivePolygonPath(widget.polygon, size);
    return _cachedPath!;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _WatermarkPainter(
          pathResolver: _resolvePath,
          color: widget.color.withValues(alpha: widget.alpha.clamp(0.0, 1.0)),
        ),
      ),
    );
  }
}

class _WatermarkPainter extends CustomPainter {
  final Path Function(Size) pathResolver;
  final Color color;

  const _WatermarkPainter({required this.pathResolver, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(pathResolver(size), paint);
  }

  @override
  bool shouldRepaint(covariant _WatermarkPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
