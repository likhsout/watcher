import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ExpressiveMotion {
  static const Curve springCurve = Curves.easeOutBack;
  static const Curve standardCurve = Curves.easeOutCubic;

  static Duration duration(BuildContext context, Duration base) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : base;
  }
}

class ExpressivePressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptic;

  const ExpressivePressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.975,
    this.enableHaptic = true,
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

  @override
  Widget build(BuildContext context) {
    final child = AnimatedScale(
      scale: _pressed ? widget.pressedScale : 1.0,
      duration: ExpressiveMotion.duration(
        context,
        const Duration(milliseconds: 120),
      ),
      curve: ExpressiveMotion.standardCurve,
      child: widget.child,
    );

    if (widget.onTap == null) {
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: child,
      );
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (widget.enableHaptic) {
            HapticFeedback.selectionClick();
          }
          widget.onTap!();
        },
        child: child,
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
    this.duration = const Duration(milliseconds: 260),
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
