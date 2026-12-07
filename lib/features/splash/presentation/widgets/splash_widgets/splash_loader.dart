import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';

class SplashLoader extends StatefulWidget {
  const SplashLoader({super.key});

  @override
  State<SplashLoader> createState() => _SplashLoaderState();
}

class _SplashLoaderState extends State<SplashLoader> {
  static const _segments = 3;
  static const _step = Duration(milliseconds: 450);

  late final Timer _timer;
  int _active = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      _step,
      (_) => setState(() => _active = (_active + 1) % _segments),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      for (var i = 0; i < _segments; i++) _Segment(isActive: i == _active),
    ],
  );
}

class _Segment extends StatelessWidget {
  const _Segment({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeOut,
    width: isActive ? 28 : 10,
    height: 10,
    color: AppColors.onForeground.withValues(alpha: isActive ? 1 : 0.35),
  );
}
