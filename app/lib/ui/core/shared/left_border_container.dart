import 'package:flutter/material.dart';

/// Shared container with a left accent border and rounded corners.
class LeftBorderContainer extends StatelessWidget {
  const LeftBorderContainer({
    required this.child,
    super.key,
    this.borderColor,
    this.borderWidth = 4,
    this.borderRadius = 12,
    this.padding,
  });

  final Widget child;
  final Color? borderColor;
  final double borderWidth;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color:
                borderColor ?? Theme.of(context).colorScheme.primaryContainer,
            width: borderWidth,
          ),
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: child,
    );
  }
}
