import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/utils/constants/app_strings.dart';
import '../../helpers/splash_timeline.dart';
import 'splash_logo.dart';
import 'splash_reveal.dart';

class SplashBrand extends StatelessWidget {
  const SplashBrand({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SplashLogo(animation: animation),
        24.verticalSpace,
        SplashReveal(
          animation: animation,
          start: SplashTimeline.titleStart,
          end: SplashTimeline.titleEnd,
          slide: const Offset(0, 0.4),
          child: Text(
            AppStrings.appName,
            style: 44.bold.copyWith(
              fontFamily: AppStrings.englishFontFamily,
              color: AppColors.onForeground,
              letterSpacing: -1.32,
            ),
          ),
        ),
        24.verticalSpace,
        SplashReveal(
          animation: animation,
          start: SplashTimeline.taglineStart,
          end: SplashTimeline.taglineEnd,
          slide: const Offset(0, 0.6),
          child: const _Tagline(),
        ),
      ],
    ),
  );
}

class _Tagline extends StatelessWidget {
  const _Tagline();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    color: AppColors.background,
    child: Text(
      'splash.tagline'.tr().toUpperCase(),
      style: 14.bold.copyWith(
        color: AppColors.foreground,
        letterSpacing: context.languageCode == 'ar' ? 0 : 0.84,
      ),
    ),
  );
}
