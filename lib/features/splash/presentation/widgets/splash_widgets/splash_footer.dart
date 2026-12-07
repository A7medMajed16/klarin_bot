import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../helpers/splash_timeline.dart';
import 'splash_loader.dart';
import 'splash_reveal.dart';

class SplashFooter extends StatelessWidget {
  const SplashFooter({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => SplashReveal(
    animation: animation,
    start: SplashTimeline.footerStart,
    end: SplashTimeline.footerEnd,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SplashLoader(),
          12.verticalSpace,
          Text(
            'splash.version'.tr(),
            style: 12.medium.copyWith(
              color: AppColors.onForeground.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    ),
  );
}
