import 'package:flutter/material.dart';

import 'expressive_shapes.dart';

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
    final polygon = lobes <= 4
        ? ExpressivePolygon.clover4
        : lobes == 5
        ? ExpressivePolygon.pentagon
        : lobes == 7
        ? ExpressivePolygon.cookie7
        : lobes >= 11
        ? ExpressivePolygon.sunny
        : ExpressivePolygon.cookie9;

    return ExpressivePolygonBadge(
      icon: icon,
      color: color,
      polygon: polygon,
      size: size,
      iconSize: iconSize,
    );
  }
}
