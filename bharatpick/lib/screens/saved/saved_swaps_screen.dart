import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../models/product_model.dart';
import '../../models/saved_swap_model.dart';
import '../../providers/saved_swaps_provider.dart';
import '../../widgets/animated_entrance.dart';
import '../../widgets/origin_badge.dart';

class SavedSwapsScreen extends StatefulWidget {
  const SavedSwapsScreen({super.key});

  @override
  State<SavedSwapsScreen> createState() => _SavedSwapsScreenState();
}

class _SavedSwapsScreenState extends State<SavedSwapsScreen> {
  String _selectedCategory = 'All';

  static const List<(String, String)> _filters = [
    ('All', 'cat_all'),
    ('Groceries', 'cat_groceries'),
    ('Skincare', 'cat_skincare'),
    ('Household', 'cat_household'),
    ('Beverages', 'cat_beverages'),
    ('Pet Food', 'cat_pet_food'),
  ];

  void _openComparison(SavedSwapModel swap) {
    Navigator.pushNamed(
      context,
      AppRoutes.comparison,
      arguments: ProductComparisonPair(
        baseProduct: swap.originalProduct,
        alternativeProduct: swap.indianAlternative,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SavedSwapsProvider>();
    final hPad = Responsive.horizontalPadding(context);
    final isTablet = Responsive.isTablet(context);

    final filtered = _selectedCategory == 'All'
        ? provider.items
        : provider.items
            .where((s) =>
                s.indianAlternative.category == _selectedCategory ||
                s.originalProduct.category == _selectedCategory)
            .toList();

    final totalSavings = provider.totalEstimatedSavingsInr;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('saved_swaps')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Responsive.constrainedBody(
          context: context,
          maxWidth: 880,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Green total estimated savings banner matching UI
                AnimatedEntrance(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.indiaGreenBannerStart,
                          AppColors.indiaGreenBannerEnd,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('total_estimated_savings'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.indiaGreenDeep,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₹${totalSavings.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.indiaGreenDeep,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bookmark_rounded,
                                size: 15,
                                color: AppColors.indiaGreen,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${provider.count} ${context.tr('saved')}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.indiaGreenDeep,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Category Filter Chips
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final (catKey, trKey) = _filters[idx];
                      final selected = _selectedCategory == catKey;
                      return AnimatedScaleTap(
                        onTap: () => setState(() => _selectedCategory = catKey),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            context.tr(trKey),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.bookmark_border_rounded,
                          size: 40,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.tr('no_saved_swaps'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (!isTablet)
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      final swap = filtered[idx];
                      return AnimatedEntrance(
                        delay: Duration(milliseconds: (idx * 50).clamp(0, 260)),
                        child: _SavedSwapCard(
                          swap: swap,
                          onCompare: () => _openComparison(swap),
                          onRemove: () => provider.removeById(swap.id),
                        ),
                      );
                    },
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth - 14) / 2;
                      return Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: List.generate(filtered.length, (idx) {
                          final swap = filtered[idx];
                          return SizedBox(
                            width: cardWidth,
                            child: AnimatedEntrance(
                              delay: Duration(
                                milliseconds: (idx * 45).clamp(0, 240),
                              ),
                              child: _SavedSwapCard(
                                swap: swap,
                                onCompare: () => _openComparison(swap),
                                onRemove: () => provider.removeById(swap.id),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedSwapCard extends StatelessWidget {
  final SavedSwapModel swap;
  final VoidCallback onCompare;
  final VoidCallback onRemove;

  const _SavedSwapCard({
    required this.swap,
    required this.onCompare,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final savings = swap.estimatedSavingsInr;
    final alt = swap.indianAlternative;
    final orig = swap.originalProduct;

    return AnimatedScaleTap(
      onTap: onCompare,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: OriginBadge(
                    status: alt.originStatus,
                    originPlace: alt.manufacturingOrigin,
                    compact: true,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: onRemove,
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.bookmark_rounded,
                      size: 20,
                      color: AppColors.indiaGreen,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              alt.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${orig.isMadeInIndia ? context.tr('compared_with') : context.tr('instead_of')} ${orig.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (alt.displayPrice.isNotEmpty)
                        Text(
                          alt.displayPrice,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      if (savings != null && savings > 0)
                        Text(
                          '${context.tr('save_amount')} ₹${savings.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.indiaGreen,
                          ),
                        )
                      else if (alt.displayPrice.isEmpty)
                        Text(
                          alt.brand,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr('compare'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
