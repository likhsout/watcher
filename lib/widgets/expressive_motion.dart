import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_motion.dart';
import '../theme/app_shapes.dart';

class ExpressiveMotion {
  static const Curve springCurve = AppMotion.emphasized;
  static const Curve standardCurve = AppMotion.standard;

  static Duration duration(BuildContext context, Duration base) {
    return AppMotion.reduce(context, base);
  }
}

/// Press feedback for tappable surfaces: ink + press scale + exactly ONE
/// haptic + merged semantics, with optional card depth.
///
/// With [onTap] it owns the tap (do not add a second haptic in the callback).
/// Without [onTap] it only adds the press scale around a child that handles
/// its own taps.
class ExpressivePressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptic;

  /// Shape of the ink, the pressed state layer and the shadow.
  final BorderRadius? borderRadius;

  /// Draws the card shadow behind [child]. Forced off inside an
  /// [AppDepthScope.flat] subtree (bottom sheets, dialogs).
  final bool elevated;

  final String? semanticLabel;

  const ExpressivePressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = AppMotion.pressScale,
    this.enableHaptic = true,
    this.borderRadius,
    this.elevated = false,
    this.semanticLabel,
  });

  @override
  State<ExpressivePressable> createState() => _ExpressivePressableState();
}

class _ExpressivePressableState extends State<ExpressivePressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (widget.enableHaptic) {
      HapticFeedback.selectionClick();
    }
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pressDuration = ExpressiveMotion.duration(context, AppMotion.press);
    Widget content = widget.child;

    if (widget.onTap != null) {
      final radius = widget.borderRadius;
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _handleTap,
          borderRadius: radius,
          // The haptic is fired once in _handleTap.
          enableFeedback: false,
          child: radius == null
              ? content
              // Pressed state layer on top of opaque children, where the
              // ripple underneath would not be visible.
              : AnimatedContainer(
                  duration: pressDuration,
                  curve: ExpressiveMotion.standardCurve,
                  foregroundDecoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(
                      alpha: _pressed ? 0.06 : 0.0,
                    ),
                    borderRadius: radius,
                  ),
                  child: content,
                ),
        ),
      );
    }

    if (widget.elevated && !AppDepthScope.isFlat(context)) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          boxShadow: AppDepth.card(theme.brightness),
        ),
        child: content,
      );
    }

    content = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: pressDuration,
        curve: ExpressiveMotion.standardCurve,
        child: content,
      ),
    );

    if (widget.onTap == null) return content;

    return MergeSemantics(
      child: Semantics(
        button: true,
        label: widget.semanticLabel,
        child: content,
      ),
    );
  }
}

class ExpressiveEntrance extends StatelessWidget {
  final Widget child;
  final double offsetY;
  final Duration duration;

  const ExpressiveEntrance({
    super.key,
    required this.child,
    this.offsetY = 10.0,
    this.duration = AppMotion.medium,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = ExpressiveMotion.duration(context, duration);
    if (effectiveDuration == Duration.zero) {
      return child;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: effectiveDuration,
      curve: ExpressiveMotion.standardCurve,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - value) * offsetY),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}
