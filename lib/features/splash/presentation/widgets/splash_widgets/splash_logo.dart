import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../gen/assets.gen.dart';
import '../../helpers/splash_timeline.dart';
import 'splash_burst.dart';

class SplashLogo extends StatefulWidget {
  const SplashLogo({super.key, required this.animation});

  final Animation<double> animation;

  @override
  State<SplashLogo> createState() => _SplashLogoState();
}

class _SplashLogoState extends State<SplashLogo>
    with SingleTickerProviderStateMixin {
  static const _size = 132.0;
  static const _dropDistance = 170.0;
  static const _floatDistance = 4.0;

  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_startIdleWhenDone);
  }

  void _startIdleWhenDone(AnimationStatus status) {
    if (status == AnimationStatus.completed) _idle.repeat();
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_startIdleWhenDone);
    _idle.dispose();
    super.dispose();
  }

  Matrix4 _transformAt(double t) {
    final drop = const Interval(
      0,
      SplashTimeline.dropEnd,
      curve: Curves.easeInCubic,
    ).transform(t);
    final settle = const Interval(
      SplashTimeline.impact,
      SplashTimeline.settleEnd,
      curve: Curves.elasticOut,
    ).transform(t);
    final landed = t >= SplashTimeline.impact;

    final scaleX = landed ? lerpDouble(1.2, 1, settle)! : 0.92;
    final scaleY = landed ? lerpDouble(0.78, 1, settle)! : 1.1;

    final wobbleT = Interval(
      SplashTimeline.impact,
      SplashTimeline.settleEnd,
    ).transform(t);
    final angle = landed
        ? math.sin(wobbleT * 3 * math.pi) * 0.07 * (1 - wobbleT)
        : -0.06 * (1 - drop);

    final idlePhase = _idle.value * 2 * math.pi;
    final floatY = math.sin(idlePhase) * _floatDistance;
    final floatAngle =
        math.sin(idlePhase + math.pi / 2) * 0.02 * (_idle.isAnimating ? 1 : 0);

    return Matrix4.identity()
      ..translateByDouble(0, -_dropDistance * (1 - drop) + floatY, 0, 1)
      ..rotateZ(angle + floatAngle)
      ..scaleByDouble(scaleX, scaleY, 1, 1);
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: SplashBurst(animation: widget.animation)),
        AnimatedBuilder(
          animation: Listenable.merge([widget.animation, _idle]),
          builder: (_, child) => Opacity(
            opacity: const Interval(0, 0.06).transform(widget.animation.value),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: _transformAt(widget.animation.value),
              child: child,
            ),
          ),
          child: SvgPicture.asset(
            const $LibGen().core.common.assets.images.logoMarkInverted,
            width: _size,
            height: _size,
          ),
        ),
      ],
    ),
  );
}
