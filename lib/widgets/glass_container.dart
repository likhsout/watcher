import 'package:flutter/material.dart';

import 'app_backdrop.dart';
import 'expressive_motion.dart';

class GlassContainer extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double blur;
  final double? opacity; // Kept for API compatibility with existing callers
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTap;

  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding,
    this.margin,
    this.blur = 0,
    this.opacity,
    this.borderColor,
    this.boxShadow,
    this.onTap,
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
    final isDark = theme.brightness == Brightness.dark;
    final isOled = theme.extension<AppBackdropTheme>()?.isOled ?? false;

    final double effectiveRadius = (widget.onTap != null && _pressed)
        ? (widget.borderRadius - 8).clamp(12.0, widget.borderRadius)
        : widget.borderRadius;

    final Color surfaceColor = isDark
        ? (isOled ? const Color(0xFF141824) : scheme.surfaceContainerLow)
        : scheme.surfaceContainerLowest.withValues(alpha: 0.94);

    final Color border =
        widget.borderColor ??
        scheme.outlineVariant.withValues(alpha: isDark ? 0.22 : 0.26);

    Widget content = AnimatedContainer(
      duration: ExpressiveMotion.duration(
        context,
        const Duration(milliseconds: 140),
      ),
      curve: ExpressiveMotion.standardCurve,
      padding: widget.padding,
      margin: widget.margin,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(color: border, width: 1),
        boxShadow:
            widget.boxShadow ??
            <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
                blurRadius: 12,
                spreadRadius: 0,
                offset: const Offset(0, 3),
              ),
            ],
      ),
      child: widget.child,
    );

    if (widget.onTap != null) {
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1.0,
          duration: ExpressiveMotion.duration(
            context,
            const Duration(milliseconds: 120),
          ),
          curve: ExpressiveMotion.standardCurve,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(effectiveRadius),
            child: InkWell(
              borderRadius: BorderRadius.circular(effectiveRadius),
              onTap: widget.onTap,
              child: content,
            ),
          ),
        ),
      );
    }

    return content;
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
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: _opacityAnimation.value,
            ),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.05),
            ),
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
        borderRadius: 16,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: const [
            GlassSkeleton(width: 80, height: 115, borderRadius: 12),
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
