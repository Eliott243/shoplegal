import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

enum BadgeVariant { default_, success, warning, danger, accent }

class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.variant = BadgeVariant.default_,
  });

  final String label;
  final BadgeVariant variant;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bg;
    Color fg;

    switch (variant) {
      case BadgeVariant.success:
        bg = AppColors.success.withValues(alpha: 0.12);
        fg = AppColors.success;
      case BadgeVariant.warning:
        bg = AppColors.warning.withValues(alpha: 0.12);
        fg = AppColors.warning;
      case BadgeVariant.danger:
        bg = AppColors.danger.withValues(alpha: 0.12);
        fg = AppColors.danger;
      case BadgeVariant.accent:
        bg = AppColors.accent.withValues(alpha: 0.12);
        fg = AppColors.accent;
      case BadgeVariant.default_:
        bg = isDark
            ? AppColors.borderDark
            : AppColors.surfaceLight;
        fg = isDark
            ? AppColors.textSecondaryDark
            : AppColors.textSecondaryLight;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
