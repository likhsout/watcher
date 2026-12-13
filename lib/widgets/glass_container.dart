import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_shapes.dart';
import 'expressive_motion.dart';
import '../theme/app_colors.dart';

class GlassContainer extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final BorderRadiusGeometry? customBorderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double blur;
  final double? opacity; // Kept for API compatibility with existing callers
  final Color?
  borderColor; // Kept for API compatibility; flat borderless spec ignores default borders
  final Color? backgroundColor;
  final List<BoxShadow>? boxShadow; // Ignored; depth comes from AppDepth
  final VoidCallback? onTap;

  /// Draws the card shadow + hairline edge. Forced off inside an
  /// [AppDepthScope.flat] subtree (bottom sheets, dialogs).
  final bool elevated;

  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.customBorderRadius,
    this.padding,
    this.margin,
    this.blur = 0,
    this.opacity,
    this.borderColor,
    this.backgroundColor,
    this.boxShadow,
    this.onTap,
    this.elevated = true,
  });

  @override
  State<GlassContainer> createState() => _GlassContainerState();
}

class _GlassContainerState extends State<GlassContainer> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final BorderRadiusGeometry resolvedRadius =
        widget.customBorderRadius ??
        BorderRadius.circular(
          (widget.onTap != null && _pressed)
              ? (widget.borderRadius - 6).clamp(12.0, widget.borderRadius)
              : widget.borderRadius,
        );

    final Color surfaceColor =
        widget.backgroundColor ?? scheme.surfaceContainerLowest;
    final bool elevated = widget.elevated && !AppDepthScope.isFlat(context);
    final BoxDecoration decoration = AppDepth.cardDecoration(
      color: surfaceColor,
      borderRadius: resolvedRadius,
      brightness: theme.brightness,
      elevated: elevated,
    );
    final Duration shapeDuration = ExpressiveMotion.duration(
      context,
      AppMotion.press,
    );

    if (widget.onTap == null) {
      return AnimatedContainer(
        duration: shapeDuration,
        curve: ExpressiveMotion.standardCurve,
        padding: widget.padding,
        margin: widget.margin,
        decoration: decoration,
        child: widget.child,
      );
    }

    // The ink lives INSIDE the decorated box so the ripple is drawn on top of
    // the card fill instead of being hidden underneath it.
    return MergeSemantics(
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? AppMotion.pressScale : 1.0,
          duration: ExpressiveMotion.duration(context, AppMotion.press),
          curve: ExpressiveMotion.standardCurve,
          child: AnimatedContainer(
            duration: shapeDuration,
            curve: ExpressiveMotion.standardCurve,
            margin: widget.margin,
            decoration: decoration,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: resolvedRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap,
                child: Padding(
                  padding: widget.padding ?? EdgeInsets.zero,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const GlassSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 12,
  });

  @override
  State<GlassSkeleton> createState() => _GlassSkeletonState();
}

class _GlassSkeletonState extends State<GlassSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _opacityAnimation = Tween<double>(
      begin: 0.08,
      end: 0.22,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _opacityAnimation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: (isDark ? AppColors.white : AppColors.black).withValues(
              alpha: _opacityAnimation.value,
            ),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

class ShowRowSkeleton extends StatelessWidget {
  const ShowRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        borderRadius: AppShapes.lg,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: const [
            GlassSkeleton(width: 80, height: 115, borderRadius: AppShapes.md),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassSkeleton(width: 160, height: 16),
                  SizedBox(height: 8),
                  GlassSkeleton(width: 80, height: 12),
                  SizedBox(height: 12),
                  GlassSkeleton(width: 120, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
