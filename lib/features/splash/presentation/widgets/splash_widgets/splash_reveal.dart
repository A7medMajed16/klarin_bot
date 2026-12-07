import 'package:material_ui/material_ui.dart';

class SplashReveal extends StatelessWidget {
  const SplashReveal({
    super.key,
    required this.animation,
    required this.start,
    required this.end,
    required this.child,
    this.curve = Curves.easeOutCubic,
    this.slide = Offset.zero,
    this.scaleFrom = 1,
  });

  final Animation<double> animation;
  final double start;
  final double end;
  final Curve curve;
  final Offset slide;
  final double scaleFrom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final progress = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: curve),
    );
    final opacity = CurvedAnimation(
      parent: animation,
      curve: Interval(start, start + (end - start) * 0.6),
    );

    return FadeTransition(
      opacity: opacity,
      child: SlideTransition(
        position: Tween(begin: slide, end: Offset.zero).animate(progress),
        child: ScaleTransition(
          scale: Tween(begin: scaleFrom, end: 1.0).animate(progress),
          child: child,
        ),
      ),
    );
  }
}
