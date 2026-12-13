import 'package:flutter/widgets.dart';

/// Motion tokens.
abstract final class AppMotion {
  static const Curve standard = Cubic(0.4, 0.0, 0.2, 1.0);
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);

  /// No-bounce spring (critically damped: 2·√(200·1) ≈ 28.3).
  static const SpringDescription spring = SpringDescription(
    mass: 1,
    stiffness: 200,
    damping: 28,
  );

  static const Duration press = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration chart = Duration(milliseconds: 650);

  static const double pressScale = 0.985;

  /// [base], or zero when the user has asked the system to reduce motion.
  static Duration reduce(BuildContext context, Duration base) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : base;
  }
}
