import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../providers/saved_swaps_provider.dart';
import '../../widgets/animated_entrance.dart';
import '../../widgets/origin_badge.dart';
import '../../widgets/product_image_box.dart';

class ComparisonScreen extends StatefulWidget {
  final ProductComparisonPair pair;

  const ComparisonScreen({
    super.key,
    required this.pair,
  });

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  late ProductModel _base;
  late ProductModel _alt;

  @override
  void initState() {
    super.initState();
    _base = widget.pair.baseProduct;
    _alt = widget.pair.alternativeProduct;
    _enrichBoth();
  }

  Future<void> _enrichBoth() async {
    final provider = context.read<ProductProvider>();
    final enriched = await Future.wait([
      provider.enrichSingle(_base),
      provider.enrichSingle(_alt),
    ]);
    if (!mounted) return;
    setState(() {
      _base = enriched[0];
      _alt = enriched[1];
    });
  }

  Future<void> _toggleSave() async {
    final added = await context.read<SavedSwapsProvider>().toggleSwap(_base, _alt);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added ? context.trRead('saved_in_list') : context.trRead('removed_from_saved'),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openSource(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedProvider = context.watch<SavedSwapsProvider>();
    final isSaved = savedProvider.isSaved(_base, _alt);
    final livePair = ProductComparisonPair(
      baseProduct: _base,
      alternativeProduct: _alt,
    );
    final savings = livePair.savingsAmount;
    final savingsPct = livePair.savingsPercent;
    final hPad = Responsive.horizontalPadding(context);
    final na = context.tr('na');

    final rows = <(String, String, String)>[
      (
        context.tr('price'),
        _base.displayPrice.isNotEmpty ? _base.displayPrice : na,
        _alt.displayPrice.isNotEmpty ? _alt.displayPrice : na,
      ),
      (
        context.tr('manufacturing_origin'),
        _base.manufacturingOrigin.isNotEmpty ? _base.manufacturingOrigin : na,
        _alt.manufacturingOrigin.isNotEmpty ? _alt.manufacturingOrigin : na,
      ),
      (
        context.tr('brand_country'),
        _base.brandCountry ?? na,
        _alt.brandCountry ?? na,
      ),
      (
        context.tr('brand'),
        _base.brand,
        _alt.brand,
      ),
      (
        context.tr('quantity'),
        _base.quantity ?? na,
        _alt.quantity ?? na,
      ),
      (
        context.tr('category'),
        _base.category,
        _alt.category,
      ),
      if (_base.nutriScore != null || _alt.nutriScore != null)
        (
          context.tr('nutri_score'),
          _base.nutriScore ?? na,
          _alt.nutriScore ?? na,
        ),
      if (_base.packaging != null || _alt.packaging != null)
        (
          context.tr('packaging'),
          _truncate(_base.packaging, 42) ?? na,
          _truncate(_alt.packaging, 42) ?? na,
        ),
      (
        context.tr('barcode'),
        _base.barcode,
        _alt.barcode,
      ),
      (
        context.tr('source_api'),
        _base.sourceName,
        _alt.sourceName,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('origin_and_comparison')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            onPressed: _toggleSave,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Icon(
                isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                key: ValueKey(isSaved),
                color: isSaved ? AppColors.indiaGreen : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Responsive.constrainedBody(
          context: context,
          maxWidth: 860,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Side-by-side hero product cards matching UI
                      AnimatedEntrance(
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _CompareHeroCard(
                                  product: _base,
                                  highlightIndia: _base.isMadeInIndia,
                                  onTapSource: () => _openSource(_base.sourceUrl),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _CompareHeroCard(
                                  product: _alt,
                                  highlightIndia: true,
                                  onTapSource: () => _openSource(_alt.sourceUrl),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Green highlight banner (savings or Indian origin callout)
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 80),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.indiaGreenBannerStart,
                                AppColors.indiaGreenBannerEnd,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      savings != null && savings > 0
                                          ? '${context.tr('save_amount')} ₹${savings.toStringAsFixed(0)}${savingsPct != null ? ' ($savingsPct%)' : ''}'
                                          : _base.isMadeInIndia
                                              ? context.tr('made_in_india')
                                              : '${context.tr('made_in_india')} · ${_alt.brand}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.indiaGreenDeep,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _base.isMadeInIndia
                                          ? context.tr('indian_product_banner')
                                          : '${_alt.manufacturingOrigin}${_alt.isGs1IndiaBarcode ? ' · ${context.tr('gs1_india_note')}' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.indiaGreenDeep,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.verified_rounded,
                                  color: AppColors.indiaGreenDeep,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        context.tr('price_spec_figures'),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Spec Comparison Table matching UI
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 140),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.surfaceSoft,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(17),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        context.tr('metric'),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        _base.brand,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        '${_alt.brand} (IN)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.indiaGreenDeep,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ...rows.asMap().entries.map((entry) {
                                final (metric, leftVal, rightVal) = entry.value;
                                final isLast = entry.key == rows.length - 1;
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    border: isLast
                                        ? null
                                        : const Border(
                                            bottom: BorderSide(
                                              color: AppColors.divider,
                                            ),
                                          ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          metric,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          leftVal,
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          rightVal,
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.indiaGreenDeep,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                      if (_base.ingredients != null || _alt.ingredients != null) ...[
                        const SizedBox(height: 18),
                        Text(
                          context.tr('ingredients'),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _base.name,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _base.ingredients ?? na,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Divider(),
                              ),
                              Text(
                                '${_alt.name} (IN)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.indiaGreenDeep,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _alt.ingredients ?? na,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        context.tr('data_disclaimer'),
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.45,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom sticky CTA matching UI
              Container(
                padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 16),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  border: Border(top: BorderSide(color: AppColors.divider)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _toggleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isSaved ? AppColors.indiaGreen : AppColors.primary,
                    ),
                    icon: Icon(
                      isSaved
                          ? Icons.bookmark_added_rounded
                          : Icons.bookmark_add_outlined,
                      size: 19,
                    ),
                    label: Text(
                      isSaved
                          ? context.tr('saved_in_list')
                          : context.tr('save_indian_alternative'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _truncate(String? text, int max) {
    if (text == null || text.trim().isEmpty) return null;
    final clean = text.trim();
    return clean.length <= max ? clean : '${clean.substring(0, max - 1)}…';
  }
}

class _CompareHeroCard extends StatelessWidget {
  final ProductModel product;
  final bool highlightIndia;
  final VoidCallback onTapSource;

  const _CompareHeroCard({
    required this.product,
    required this.highlightIndia,
    required this.onTapSource,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlightIndia ? AppColors.indiaGreenBorder : AppColors.border,
          width: highlightIndia ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: ProductImageBox(
              imageUrl: product.imageUrl,
              width: 108,
              height: 108,
              borderRadius: 14,
            ),
          ),
          const SizedBox(height: 10),
          OriginBadge(
            status: product.originStatus,
            compact: true,
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.manufacturingOrigin,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  product.displayPrice.isNotEmpty
                      ? product.displayPrice
                      : product.quantity ?? context.tr('na'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: highlightIndia
                        ? AppColors.indiaGreen
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (product.sourceUrl != null)
                InkWell(
                  onTap: onTapSource,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.open_in_new_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
