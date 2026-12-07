import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../helpers/splash_timeline.dart';

class SplashBurst extends StatelessWidget {
  const SplashBurst({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (_, _) => CustomPaint(
      painter: _BurstPainter(
        Interval(
          SplashTimeline.impact,
          SplashTimeline.burstEnd,
        ).transform(animation.value),
      ),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.progress);

  final double progress;

  static const _ringCount = 2;
  static const _particleCount = 10;
  static const _tileSize = 118.0;
  static const _tileRadius = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width * 0.47, size.height * 0.47);
    _paintRings(canvas, center);
    _paintParticles(canvas, center);
  }

  void _paintRings(Canvas canvas, Offset center) {
    for (var i = 0; i < _ringCount; i++) {
      final delay = i * 0.18;
      final t = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (t == 0) continue;
      final eased = Curves.easeOutCubic.transform(t);
      final side = _tileSize * (1 + 0.9 * eased);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.onForeground.withValues(alpha: 0.5 * (1 - t));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: side, height: side),
          Radius.circular(_tileRadius * (1 + 0.9 * eased)),
        ),
        paint,
      );
    }
  }

  void _paintParticles(Canvas canvas, Offset center) {
    final eased = Curves.easeOutCubic.transform(progress);
    final paint = Paint()
      ..color = AppColors.onForeground.withValues(alpha: 1 - progress);
    for (var i = 0; i < _particleCount; i++) {
      final angle = i * 2 * math.pi / _particleCount + 0.3;
      final distance = (80 + (i.isEven ? 36 : 0)) * eased;
      final side = (i.isEven ? 8.0 : 5.0) * (1 - progress);
      canvas
        ..save()
        ..translate(
          center.dx + math.cos(angle) * distance,
          center.dy + math.sin(angle) * distance,
        )
        ..rotate(progress * math.pi * (i.isEven ? 1 : -1))
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
