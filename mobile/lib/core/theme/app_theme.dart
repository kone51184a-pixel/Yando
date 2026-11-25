import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.orange,
          primary: AppColors.orange,
          surface: AppColors.surface,
        ),
        textTheme: ThemeData.light().textTheme.apply(
              fontFamily: AppText.body.fontFamily,
              bodyColor: AppColors.textPrimary,
            ),
        splashFactory: InkRipple.splashFactory,
      );
}
