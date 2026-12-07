abstract final class SplashTimeline {
  static const _totalMs = 2300;

  static const duration = Duration(milliseconds: _totalMs);

  static const dropEnd = 400 / _totalMs;
  static const impact = 400 / _totalMs;
  static const settleEnd = 1100 / _totalMs;
  static const burstEnd = 1400 / _totalMs;

  static const shadowStart = 480 / _totalMs;
  static const shadowEnd = 1080 / _totalMs;
  static const antennaStart = 960 / _totalMs;
  static const antennaEnd = 1400 / _totalMs;

  static const titleStart = 1100 / _totalMs;
  static const titleEnd = 1800 / _totalMs;
  static const taglineStart = 1400 / _totalMs;
  static const taglineEnd = 2040 / _totalMs;
  static const footerStart = 1750 / _totalMs;
  static const footerEnd = 1.0;
}
