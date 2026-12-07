import 'package:flutter/material.dart';

import 'app_backdrop.dart';

class AmbientBackground extends StatelessWidget {
  final Widget child;

  const AmbientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AppBackdropBackground(child: child);
  }
}
