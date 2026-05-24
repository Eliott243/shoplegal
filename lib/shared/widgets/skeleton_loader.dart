import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_spacing.dart';

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 16, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(radius),
      ),
    )
        .animate(onPlay: (c) => c.repeat())
        .shimmer(duration: 1200.ms, color: Colors.white.withValues(alpha: 0.15));
  }
}

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(width: 200, height: 28),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: List.generate(
            4,
            (_) => const Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: AppSpacing.lg),
                child: SkeletonBox(height: 100, radius: 16),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        const SkeletonBox(height: 200, radius: 16),
      ],
    );
  }
}
