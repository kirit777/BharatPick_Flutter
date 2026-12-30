import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../core/theme/app_colors.dart';

class ProductImageBox extends StatelessWidget {
  final String? imageUrl;
  final double width;
  final double height;
  final double borderRadius;

  const ProductImageBox({
    super.key,
    required this.imageUrl,
    this.width = 64,
    this.height = 64,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceMuted,
        child: (url == null || url.isEmpty)
            ? const Center(
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.textMuted,
                  size: 26,
                ),
              )
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (context, _) => Shimmer.fromColors(
                  baseColor: AppColors.surfaceMuted,
                  highlightColor: AppColors.surface,
                  child: Container(color: AppColors.surfaceMuted),
                ),
                errorWidget: (context, _, _) => const Center(
                  child: Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.textMuted,
                    size: 26,
                  ),
                ),
              ),
      ),
    );
  }
}

class ProductShimmerList extends StatelessWidget {
  final int count;

  const ProductShimmerList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(count, (index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Shimmer.fromColors(
            baseColor: AppColors.surfaceMuted,
            highlightColor: AppColors.surface,
            child: Container(
              height: 136,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
            ),
          ),
        );
      }),
    );
  }
}
