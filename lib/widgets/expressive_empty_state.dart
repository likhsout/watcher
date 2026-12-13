import 'package:flutter/material.dart';

import 'expressive_shapes.dart';

/// Shared empty / error placeholder: polygon badge, title, message and an
/// optional action.
class ExpressiveEmptyState extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final ExpressivePolygon polygon;
  final Color? color;
  final EdgeInsetsGeometry padding;

  const ExpressiveEmptyState({
    super.key,
    required this.icon,
    this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.polygon = ExpressivePolygon.cookie9,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = color ?? scheme.primary;
    final hasTitle = title != null && title!.isNotEmpty;
    final hasMessage = message != null && message!.isNotEmpty;
    final hasAction = actionLabel != null && onAction != null;

    return Center(
      child: Padding(
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(
                child: ExpressivePolygonBadge(
                  icon: icon,
                  color: accent,
                  polygon: polygon,
                  size: 88,
                  iconSize: 36,
                ),
              ),
              if (hasTitle) ...<Widget>[
                const SizedBox(height: 20),
                Text(
                  title!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ],
              if (hasMessage) ...<Widget>[
                SizedBox(height: hasTitle ? 6 : 16),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (hasAction) ...<Widget>[
                const SizedBox(height: 18),
                if (actionIcon != null)
                  FilledButton.tonalIcon(
                    onPressed: onAction,
                    icon: Icon(actionIcon, size: 18),
                    label: Text(actionLabel!),
                  )
                else
                  FilledButton.tonal(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
