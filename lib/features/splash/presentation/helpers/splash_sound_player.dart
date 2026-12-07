import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'splash_timeline.dart';

enum SplashSound {
  whoosh('lib/core/common/assets/sounds/splash_whoosh.wav', 0),
  thud('lib/core/common/assets/sounds/splash_thud.wav', SplashTimeline.impact),
  pop(
    'lib/core/common/assets/sounds/splash_pop.wav',
    SplashTimeline.antennaStart,
  ),
  blips(
    'lib/core/common/assets/sounds/splash_blips.wav',
    SplashTimeline.taglineStart + 0.05,
  );

  const SplashSound(this.asset, this.cueAt);

  final String asset;
  final double cueAt;
}

class SplashSoundPlayer {
  SplashSoundPlayer() {
    _ready = _load();
  }

  final _players = {
    for (final sound in SplashSound.values) sound: AudioPlayer(),
  };
  late final Future<void> _ready;

  Future<void> _load() async {
    try {
      await Future.wait(
        _players.entries.map((e) => e.value.setAsset(e.key.asset)),
      );
    } catch (e) {
      debugPrint('Splash audio load failed: $e');
    }
  }

  Future<void> play(SplashSound sound) async {
    try {
      await _ready;
      final player = _players[sound]!;
      await player.seek(Duration.zero);
      unawaited(player.play());
    } catch (e) {
      debugPrint('Splash audio playback failed: $e');
    }
  }

  Future<void> dispose() =>
      Future.wait(_players.values.map((player) => player.dispose()));
}
