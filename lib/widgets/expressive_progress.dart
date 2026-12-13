import 'package:flutter/material.dart';

import 'expressive_motion.dart';
import '../theme/app_text.dart';
import '../theme/app_shapes.dart';
import '../theme/app_motion.dart';

class ExpressiveLinearProgress extends StatelessWidget {
  final double? value;
  final Color color;
  final Color? trackColor;
  final double height;
  final Duration duration;

  const ExpressiveLinearProgress({
    super.key,
    required this.value,
    required this.color,
    this.trackColor,
    this.height = 8,
    this.duration = AppMotion.medium,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final effectiveTrack =
        trackColor ??
        Color.alphaBlend(
          scheme.onSurface.withValues(alpha: 0.06),
          scheme.surfaceContainerHighest,
        );

    if (value == null) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppShapes.pill),
          child: LinearProgressIndicator(
            minHeight: height,
            borderRadius: BorderRadius.circular(AppShapes.pill),
            backgroundColor: effectiveTrack,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      );
    }

    final clamped = value!.clamp(0.0, 1.0);

    return SizedBox(
      width: double.infinity,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppShapes.pill),
        child: ColoredBox(
          color: effectiveTrack,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: clamped),
            duration: ExpressiveMotion.duration(context, duration),
            curve: ExpressiveMotion.standardCurve,
            builder: (context, animatedValue, _) {
              return Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: animatedValue.clamp(0.0, 1.0),
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(AppShapes.pill),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class HeroMetricText extends StatelessWidget {
  final String value;
  final String? suffix;
  final TextStyle? style;

  const HeroMetricText({
    super.key,
    required this.value,
    this.suffix,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = (style ?? Theme.of(context).textTheme.headlineMedium)
        ?.copyWith(
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        );
    final fontSize = baseStyle?.fontSize ?? 28;

    if (suffix == null || suffix!.isEmpty) {
      return Text(value, style: baseStyle, maxLines: 1);
    }

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: <InlineSpan>[
          TextSpan(text: value),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Transform.translate(
              offset: Offset(1, -fontSize * 0.18),
              child: Text(
                suffix!,
                style: baseStyle?.copyWith(
                  fontSize: fontSize * 0.56,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class StatusChartEntry {
  final String label;
  final int count;
  final Color color;

  const StatusChartEntry({
    required this.label,
    required this.count,
    required this.color,
  });
}

class ExpressiveStatusChart extends StatelessWidget {
  final List<StatusChartEntry> items;
  final int total;
  final double targetRatio;

  const ExpressiveStatusChart({
    super.key,
    required this.items,
    required this.total,
    this.targetRatio = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );

    final height = (items.length * 32.0).clamp(64.0, 320.0);

    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _StatusChartPainter(
          items: items,
          total: total,
          targetRatio: targetRatio,
          trackColor: scheme.surfaceContainerHighest,
          guidelineColor: scheme.outlineVariant,
          labelStyle: textStyle ?? const TextStyle(fontSize: AppTextSize.small),
        ),
      ),
    );
  }
}

class _StatusChartPainter extends CustomPainter {
  final List<StatusChartEntry> items;
  final int total;
  final double targetRatio;
  final Color trackColor;
  final Color guidelineColor;
  final TextStyle labelStyle;

  const _StatusChartPainter({
    required this.items,
    required this.total,
    required this.targetRatio,
    required this.trackColor,
    required this.guidelineColor,
    required this.labelStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty) return;

    const labelWidth = 96.0;
    const countWidth = 42.0;
    const gap = 10.0;
    final barLeft = labelWidth + gap;
    final barRight = (size.width - countWidth - gap).clamp(
      barLeft + 24.0,
      size.width,
    );
    final barWidth = barRight - barLeft;
    final rowHeight = size.height / items.length;
    const strokeHeight = 10.0;

    // Dashed target guideline across bar area.
    final targetX = barLeft + barWidth * targetRatio.clamp(0.0, 1.0);
    final guidePaint = Paint()
      ..color = guidelineColor.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;
    for (double y = 4; y < size.height - 4; y += 8) {
      canvas.drawLine(
        Offset(targetX, y),
        Offset(targetX, (y + 4).clamp(0, size.height - 4)),
        guidePaint,
      );
    }

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeHeight
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final cy = rowHeight * i + rowHeight / 2;

      final labelPainter = TextPainter(
        text: TextSpan(text: item.label, style: labelStyle),
        maxLines: 1,
        ellipsis: '...',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: labelWidth);
      labelPainter.paint(canvas, Offset(0, cy - labelPainter.height / 2));

      final start = Offset(barLeft + strokeHeight / 2, cy);
      final end = Offset(barRight - strokeHeight / 2, cy);
      if (end.dx > start.dx) {
        canvas.drawLine(start, end, trackPaint);
        final ratio = total > 0 ? (item.count / total).clamp(0.0, 1.0) : 0.0;
        if (ratio > 0) {
          final fillX = start.dx + (end.dx - start.dx) * ratio;
          final fillPaint = Paint()
            ..color = item.color
            ..strokeWidth = strokeHeight
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(start, Offset(fillX, cy), fillPaint);
        }
      }

      final countPainter = TextPainter(
        text: TextSpan(text: '${item.count}', style: labelStyle),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: countWidth);
      countPainter.paint(
        canvas,
        Offset(size.width - countPainter.width, cy - countPainter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StatusChartPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.total != total ||
        oldDelegate.trackColor != trackColor;
  }
}
