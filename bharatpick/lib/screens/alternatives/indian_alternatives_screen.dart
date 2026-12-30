import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../widgets/animated_entrance.dart';
import '../../widgets/origin_badge.dart';
import '../../widgets/product_image_box.dart';

enum _AltSort { bestMatch, lowestPrice, mostDetails }

class IndianAlternativesScreen extends StatefulWidget {
  final ProductModel baseProduct;

  const IndianAlternativesScreen({
    super.key,
    required this.baseProduct,
  });

  @override
  State<IndianAlternativesScreen> createState() =>
      _IndianAlternativesScreenState();
}

class _IndianAlternativesScreenState extends State<IndianAlternativesScreen> {
  _AltSort _sort = _AltSort.bestMatch;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductProvider>().loadAlternativesFor(widget.baseProduct);
    });
  }

  List<ProductModel> _sorted(List<ProductModel> input) {
    final list = List<ProductModel>.from(input);
    switch (_sort) {
      case _AltSort.bestMatch:
        list.sort((a, b) => b.similarityScore.compareTo(a.similarityScore));
        break;
      case _AltSort.lowestPrice:
        list.sort((a, b) {
          final pa = a.price ?? double.infinity;
          final pb = b.price ?? double.infinity;
          return pa.compareTo(pb);
        });
        break;
      case _AltSort.mostDetails:
        list.sort(
          (a, b) => b.detailRichnessScore.compareTo(a.detailRichnessScore),
        );
        break;
    }
    return list;
  }

  void _openComparison(ProductModel base, ProductModel alt) {
    Navigator.pushNamed(
      context,
      AppRoutes.comparison,
      arguments: ProductComparisonPair(
        baseProduct: base,
        alternativeProduct: alt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final base = (provider.activeProduct?.barcode == widget.baseProduct.barcode)
        ? provider.activeProduct!
        : widget.baseProduct;
    final alternatives = _sorted(provider.activeAlternatives);
    final isIndianBase = base.isMadeInIndia;
    final hPad = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          isIndianBase
              ? context.tr('similar_indian_products')
              : context.tr('indian_alternatives'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 21),
            onPressed: () => provider.loadAlternativesFor(base),
          ),
        ],
      ),
      body: SafeArea(
        child: Responsive.constrainedBody(
          context: context,
          maxWidth: 860,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Base product summary card
                AnimatedEntrance(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isIndianBase
                            ? AppColors.indiaGreenBorder
                            : AppColors.border,
                        width: isIndianBase ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: OriginBadge(
                                status: base.originStatus,
                                originPlace: base.manufacturingOrigin,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (base.displayPrice.isNotEmpty)
                              Text(
                                base.displayPrice,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            ProductImageBox(
                              imageUrl: base.imageUrl,
                              width: 56,
                              height: 56,
                              borderRadius: 12,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    base.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      base.brand,
                                      if (base.quantity != null) base.quantity!,
                                      if (base.brandCountry != null)
                                        'HQ: ${base.brandCountry}',
                                    ].join(' · '),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: isIndianBase
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.indiaGreenBannerStart,
                                      AppColors.indiaGreenBannerEnd,
                                    ],
                                  )
                                : null,
                            color: isIndianBase ? null : AppColors.surfaceSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isIndianBase
                                    ? Icons.verified_rounded
                                    : Icons.swap_horiz_rounded,
                                size: 18,
                                color: isIndianBase
                                    ? AppColors.indiaGreenDeep
                                    : AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isIndianBase
                                      ? context.tr('indian_product_banner')
                                      : context.tr('imported_product_banner'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isIndianBase
                                        ? AppColors.indiaGreenDeep
                                        : AppColors.textPrimary,
                                  ),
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
                // Sort filter chips matching UI
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _SortChip(
                        label: context.tr('best_match'),
                        selected: _sort == _AltSort.bestMatch,
                        onTap: () => setState(() => _sort = _AltSort.bestMatch),
                      ),
                      const SizedBox(width: 8),
                      _SortChip(
                        label: context.tr('lowest_price'),
                        selected: _sort == _AltSort.lowestPrice,
                        onTap: () => setState(() => _sort = _AltSort.lowestPrice),
                      ),
                      const SizedBox(width: 8),
                      _SortChip(
                        label: context.tr('most_details'),
                        selected: _sort == _AltSort.mostDetails,
                        onTap: () => setState(() => _sort = _AltSort.mostDetails),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (provider.isLoadingAlternatives)
                  const ProductShimmerList(count: 3)
                else if (alternatives.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 38,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.tr('no_alternatives'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () => provider.loadAlternativesFor(base),
                          child: Text(context.tr('retry')),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: alternatives.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      final alt = alternatives[idx];
                      final pair = ProductComparisonPair(
                        baseProduct: base,
                        alternativeProduct: alt,
                      );
                      final isTopPick = idx == 0;
                      return AnimatedEntrance(
                        delay: Duration(milliseconds: (idx * 55).clamp(0, 280)),
                        child: _AlternativeCard(
                          alternative: alt,
                          pair: pair,
                          isTopPick: isTopPick,
                          onCompare: () => _openComparison(base, alt),
                        ),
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

class _SortChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScaleTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _AlternativeCard extends StatelessWidget {
  final ProductModel alternative;
  final ProductComparisonPair pair;
  final bool isTopPick;
  final VoidCallback onCompare;

  const _AlternativeCard({
    required this.alternative,
    required this.pair,
    required this.isTopPick,
    required this.onCompare,
  });

  @override
  Widget build(BuildContext context) {
    final savings = pair.savingsAmount;
    final pct = pair.savingsPercent;

    return AnimatedScaleTap(
      onTap: onCompare,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isTopPick ? AppColors.indiaGreenBorder : AppColors.border,
            width: isTopPick ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: OriginBadge(
                    status: alternative.originStatus,
                    originPlace: alternative.manufacturingOrigin,
                  ),
                ),
                const SizedBox(width: 8),
                if (alternative.displayPrice.isNotEmpty)
                  Text(
                    alternative.displayPrice,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.indiaGreen,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ProductImageBox(
                  imageUrl: alternative.imageUrl,
                  width: 58,
                  height: 58,
                  borderRadius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alternative.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          alternative.brand,
                          if (alternative.quantity != null) alternative.quantity!,
                          if (alternative.nutriScore != null)
                            'Nutri-Score ${alternative.nutriScore}',
                        ].join(' · '),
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
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: savings != null && savings > 0
                      ? Text(
                          '${context.tr('save_amount')} ₹${savings.toStringAsFixed(0)}${pct != null ? ' ($pct%)' : ''}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.indiaGreen,
                          ),
                        )
                      : Text(
                          alternative.isGs1IndiaBarcode
                              ? context.tr('gs1_india_note')
                              : alternative.sourceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isTopPick ? AppColors.primary : AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: isTopPick
                        ? null
                        : Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    isTopPick
                        ? context.tr('compare_specs')
                        : context.tr('compare'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isTopPick ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
