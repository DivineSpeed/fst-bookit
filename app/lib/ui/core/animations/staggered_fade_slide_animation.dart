import 'package:flutter/material.dart';

/// A reusable widget that applies staggered fade and slide animations to its child.
///
/// Each child animates in with a fade and slide-up effect, with the animation
/// timing controlled by the [index] parameter to create a cascading effect.
class StaggeredFadeSlideAnimation extends StatelessWidget {
  /// The animation controller managing the overall animation timeline
  final AnimationController animationController;

  /// The index of this widget in the sequence (0, 1, 2, etc.)
  /// Each index creates a 200ms stagger delay from the previous item
  final int index;

  /// The widget to animate
  final Widget child;

  /// Stagger delay between each animated item (in seconds)
  /// Default is 0.2 seconds between items
  final double staggerDelay;

  /// Duration of individual animations (in seconds)
  /// Default is 0.4 seconds per animation
  final double animationDuration;

  const StaggeredFadeSlideAnimation({
    required this.animationController,
    required this.index,
    required this.child,
    this.staggerDelay = 0.1,
    this.animationDuration = 0.3,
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

    // Slide animation (slide up from bottom)
    final slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animationController,
            curve: Interval(start, end, curve: Curves.easeOut),
          ),
        );

    return AnimatedBuilder(
      animation: animationController,
      builder: (context, _) => Opacity(
        opacity: fadeAnimation.value,
        child: SlideTransition(position: slideAnimation, child: child),
      ),
    );
  }
}
