import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/splash_timeline.dart';

abstract final class _Layer {
  static const shadow =
      'lib/core/common/assets/images/logo_mark_inverted_shadow.svg';
  static const tile =
      'lib/core/common/assets/images/logo_mark_inverted_tile.svg';
  static const antenna =
      'lib/core/common/assets/images/logo_mark_inverted_antenna.svg';
  static const bot = 'lib/core/common/assets/images/logo_mark_inverted_bot.svg';
}

class SplashLogoMark extends StatelessWidget {
  const SplashLogoMark({
    super.key,
    required this.animation,
    required this.size,
  });

  static const _artboard = 64.0;
  static const _shadowOffset = 4.5;
  static const _headTop = 15.0;
  static const _antennaTravel = 11.0;

  final Animation<double> animation;
  final double size;

  double get _unit => size / _artboard;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      children: [
        _SlidingLayer(
          animation: animation,
          interval: const Interval(
            SplashTimeline.shadowStart,
            SplashTimeline.shadowEnd,
            curve: Curves.easeOutCubic,
          ),
          hiddenOffset: Offset(-_shadowOffset, -_shadowOffset) * _unit,
          asset: _Layer.shadow,
          size: size,
        ),
        _StaticLayer(asset: _Layer.tile, size: size),
        ClipRect(
          clipper: _AboveRectClipper(_headTop * _unit),
          child: _SlidingLayer(
            animation: animation,
            interval: const Interval(
              SplashTimeline.antennaStart,
              SplashTimeline.antennaEnd,
              curve: Curves.easeOutBack,
            ),
            hiddenOffset: Offset(0, _antennaTravel * _unit),
            asset: _Layer.antenna,
            size: size,
          ),
        ),
        _StaticLayer(asset: _Layer.bot, size: size),
      ],
    ),
  );
}

class _StaticLayer extends StatelessWidget {
  const _StaticLayer({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset(asset, width: size, height: size);
}

class _SlidingLayer extends StatelessWidget {
  const _SlidingLayer({
    required this.animation,
    required this.interval,
    required this.hiddenOffset,
    required this.asset,
    required this.size,
  });

  final Animation<double> animation;
  final Interval interval;
  final Offset hiddenOffset;
  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (_, child) => Transform.translate(
      offset: hiddenOffset * (1 - interval.transform(animation.value)),
      child: child,
    ),
    child: _StaticLayer(asset: asset, size: size),
  );
}

class _AboveRectClipper extends CustomClipper<Rect> {
  const _AboveRectClipper(this.bottom);

  final double bottom;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, size.width, bottom);

  @override
  bool shouldReclip(_AboveRectClipper oldClipper) =>
      oldClipper.bottom != bottom;
}
