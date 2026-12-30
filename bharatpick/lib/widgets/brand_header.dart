import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_routes.dart';
import '../core/localization/app_localizations.dart';
import '../core/theme/app_colors.dart';
import '../providers/saved_swaps_provider.dart';
import 'animated_entrance.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final savedCount = context.watch<SavedSwapsProvider>().count;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Image.asset(
            'assets/icon/app_icon.png',
            width: 30,
            height: 30,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          context.tr('app_name'),
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        const Spacer(),
        AnimatedScaleTap(
          onTap: () => Navigator.pushNamed(context, AppRoutes.saved),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.indiaGreenSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.indiaGreen.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.bookmark_rounded,
                  size: 14,
                  color: AppColors.indiaGreen,
                ),
                const SizedBox(width: 5),
                Text(
                  '$savedCount ${context.tr('saved')}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.indiaGreenDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        AnimatedScaleTap(
          onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.settings_outlined,
              size: 19,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
