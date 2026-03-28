import 'package:flutter/material.dart';

/// A reusable widget that applies a simple fade-in animation to its child.
///
/// Useful for elements like images where slide animations can cause layout jank.
class FadeAnimation extends StatelessWidget {
  /// The animation controller managing the overall animation timeline
  final AnimationController animationController;

  /// The index of this widget in the sequence (0, 1, 2, etc.)
  /// Each index creates a stagger delay from the previous item
  final int index;

  /// The widget to animate
  final Widget child;

  /// Stagger delay between each animated item (in seconds)
  /// Default is 0.2 seconds between items
  final double staggerDelay;

  /// Duration of individual animations (in seconds)
  /// Default is 0.4 seconds per animation
  final double animationDuration;

  const FadeAnimation({
    required this.animationController,
    required this.index,
    required this.child,
    this.staggerDelay = 0.2,
    this.animationDuration = 0.4,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final delay = staggerDelay * index;
    final start = delay.clamp(0.0, 0.95);
    final end = (start + animationDuration).clamp(start + 0.01, 1.0);

    // Fade animation
    final fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: animationController,
        curve: Interval(start, end, curve: Curves.easeIn),
      ),
    );

    return AnimatedBuilder(
      animation: animationController,
      builder: (context, _) =>
          Opacity(opacity: fadeAnimation.value, child: child),
    );
  }
}
