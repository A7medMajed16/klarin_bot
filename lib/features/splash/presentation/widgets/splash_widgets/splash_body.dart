import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/splash_sound_player.dart';
import '../../helpers/splash_timeline.dart';
import 'splash_brand.dart';
import 'splash_footer.dart';

class SplashBody extends StatefulWidget {
  const SplashBody({super.key});

  @override
  State<SplashBody> createState() => _SplashBodyState();
}

class _SplashBodyState extends State<SplashBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SplashTimeline.duration,
  );
  final _sounds = SplashSoundPlayer();
  final _cues = [...SplashSound.values]
    ..sort((a, b) => a.cueAt.compareTo(b.cueAt));
  var _nextCue = 0;

  @override
  void initState() {
    super.initState();
    _controller
      ..addListener(_playDueCues)
      ..forward();
  }

  void _playDueCues() {
    while (_nextCue < _cues.length &&
        _controller.value >= _cues[_nextCue].cueAt) {
      final sound = _cues[_nextCue++];
      _sounds.play(sound);
      if (sound == SplashSound.thud) HapticFeedback.mediumImpact();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _sounds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(child: SplashBrand(animation: _controller)),
      SplashFooter(animation: _controller),
    ],
  );
}
