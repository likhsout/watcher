import 'package:flutter/material.dart';

class RoundStepButton extends StatelessWidget {
  final bool isAdd;
  final VoidCallback? onPressed;
  final double size;

  const RoundStepButton({
    super.key,
    required this.isAdd,
    required this.onPressed,
    this.size = 46,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = isAdd
        ? scheme.primaryContainer
        : scheme.secondaryContainer;
    final foreground = isAdd
        ? scheme.onPrimaryContainer
        : scheme.onSecondaryContainer;

    return Opacity(
      opacity: onPressed == null ? .38 : 1,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              isAdd ? Icons.add_rounded : Icons.remove_rounded,
              color: foreground,
              size: size * .55,
            ),
          ),
        ),
      ),
    );
  }
}
