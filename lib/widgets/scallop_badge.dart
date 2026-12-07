import 'dart:math' as math;

import 'package:flutter/material.dart';

class ScallopBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final int lobes;

  const ScallopBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.iconSize = 20,
    this.lobes = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = color.withValues(alpha: isDark ? 0.20 : 0.13);

    return SizedBox(
      width: size,
      height: size,
      child: ClipPath(
        clipper: _ScallopClipper(lobes: lobes),
        child: ColoredBox(
          color: bgColor,
          child: Center(
            child: Icon(icon, color: color, size: iconSize),
          ),
        ),
      ),
    );
  }
}

class _ScallopClipper extends CustomClipper<Path> {
  final int lobes;

  const _ScallopClipper({this.lobes = 8});

  @override
  Path getClip(Size size) {
    final path = Path();
    final cx = size.width / 2;
    final cy = size.height / 2;
    final maxR = math.min(cx, cy);
    final baseR = maxR * 0.89;
    final amp = maxR * 0.11;
    const steps = 96;

    for (var i = 0; i <= steps; i++) {
      final theta = (2 * math.pi * i) / steps;
      final r = baseR + amp * math.cos(lobes * theta);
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

  @override
  bool shouldReclip(covariant _ScallopClipper oldClipper) {
    return oldClipper.lobes != lobes;
  }
}
