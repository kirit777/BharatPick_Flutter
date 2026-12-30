import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../providers/saved_swaps_provider.dart';
import '../../widgets/animated_entrance.dart';
import '../../widgets/brand_header.dart';

class CategoriesScreen extends StatelessWidget {
  final ValueChanged<String> onCategorySelected;

  const CategoriesScreen({
    super.key,
    required this.onCategorySelected,
  });

  static const List<_CategoryMeta> _items = [
    _CategoryMeta(
      key: 'Groceries',
      trKey: 'cat_groceries',
      apiLabel: 'Open Food Facts',
      icon: Icons.shopping_basket_outlined,
    ),
    _CategoryMeta(
      key: 'Skincare',
      trKey: 'cat_skincare',
      apiLabel: 'Open Beauty Facts',
      icon: Icons.spa_outlined,
    ),
    _CategoryMeta(
      key: 'Household',
      trKey: 'cat_household',
      apiLabel: 'Open Products Facts',
      icon: Icons.home_work_outlined,
    ),
    _CategoryMeta(
      key: 'Pet Food',
      trKey: 'cat_pet_food',
      apiLabel: 'Open Pet Food Facts',
      icon: Icons.pets_outlined,
    ),
    _CategoryMeta(
      key: 'Beverages',
      trKey: 'cat_beverages',
      apiLabel: 'Open Food Facts',
      icon: Icons.local_cafe_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final savedProvider = context.watch<SavedSwapsProvider>();
    final hPad = Responsive.horizontalPadding(context);
    final cols = Responsive.gridColumns(context, mobile: 2, tablet: 3, desktop: 4);

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Responsive.constrainedBody(
          context: context,
          child: Padding(
            padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandHeader(),
                const SizedBox(height: 22),
                AnimatedEntrance(
                  child: Text(
                    context.tr('browse_indian_alternatives'),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.32,
                  ),
                  itemBuilder: (context, idx) {
                    final cat = _items[idx];
                    return AnimatedEntrance(
                      delay: Duration(milliseconds: idx * 55),
                      child: AnimatedScaleTap(
                        onTap: () {
                          context
                              .read<ProductProvider>()
                              .loadLiveFeed(category: cat.key, force: true);
                          onCategorySelected(cat.key);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  cat.icon,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr(cat.trKey),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cat.apiLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Text(
                      context.tr('your_saved_swaps'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (savedProvider.totalEstimatedSavingsInr > 0)
                      Text(
                        '₹${savedProvider.totalEstimatedSavingsInr.toStringAsFixed(0)} ${context.tr('saved').toLowerCase()}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.indiaGreen,
                        ),
                      )
                    else if (savedProvider.count > 0)
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.saved),
                        child: Text(
                          context.tr('see_all'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (savedProvider.items.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      context.tr('no_saved_swaps'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  )
                else
                  ...savedProvider.items.take(4).map((swap) {
                    final savings = swap.estimatedSavingsInr;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AnimatedScaleTap(
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.comparison,
                            arguments: ProductComparisonPair(
                              baseProduct: swap.originalProduct,
                              alternativeProduct: swap.indianAlternative,
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      swap.indianAlternative.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${swap.originalProduct.isMadeInIndia ? context.tr('compared_with') : context.tr('instead_of')} ${swap.originalProduct.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (swap
                                      .indianAlternative.displayPrice.isNotEmpty)
                                    Text(
                                      swap.indianAlternative.displayPrice,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.indiaGreen,
                                      ),
                                    ),
                                  if (savings != null && savings > 0)
                                    Text(
                                      '-₹${savings.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.indiaGreenDeep,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryMeta {
  final String key;
  final String trKey;
  final String apiLabel;
  final IconData icon;

  const _CategoryMeta({
    required this.key,
    required this.trKey,
    required this.apiLabel,
    required this.icon,
  });
}
