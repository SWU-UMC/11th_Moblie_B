import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const titleLarge = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static const titleMedium = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );
  static const bodyMedium = TextStyle(fontSize: 16, height: 1.5);
  static const bodySmall = TextStyle(
    fontSize: 14,
    color: AppColors.textSecondary,
  );
}
