import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_routes.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../widgets/animated_entrance.dart';
import '../../widgets/brand_header.dart';
import '../../widgets/product_card.dart';
import '../../widgets/product_image_box.dart';

class DiscoverScreen extends StatefulWidget {
  final VoidCallback onOpenScanBarcode;
  final VoidCallback onOpenPasteLink;

  const DiscoverScreen({
    super.key,
    required this.onOpenScanBarcode,
    required this.onOpenPasteLink,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  static const List<(String, String)> _categories = [
    ('All', 'cat_all'),
    ('Groceries', 'cat_groceries'),
    ('Skincare', 'cat_skincare'),
    ('Household', 'cat_household'),
    ('Beverages', 'cat_beverages'),
    ('Pet Food', 'cat_pet_food'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductProvider>().loadLiveFeed();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      context.read<ProductProvider>().clearSearch();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 520), () {
      if (!mounted) return;
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        widget.onOpenPasteLink();
        return;
      }
      context.read<ProductProvider>().search(trimmed);
    });
  }

  void _onSearchSubmitted(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      widget.onOpenPasteLink();
      return;
    }
    context.read<ProductProvider>().search(trimmed);
  }

  void _openAlternatives(ProductModel product) {
    Navigator.pushNamed(
      context,
      AppRoutes.alternatives,
      arguments: product,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final hPad = Responsive.horizontalPadding(context);
    final cols = Responsive.gridColumns(context, mobile: 1, tablet: 2, desktop: 2);
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final items = hasQuery ? provider.searchResults : provider.feedProducts;
    final isLoading = hasQuery ? provider.isSearching : provider.isLoadingFeed;

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => provider.loadLiveFeed(force: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Responsive.constrainedBody(
                context: context,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BrandHeader(),
                      const SizedBox(height: 20),
                      AnimatedEntrance(
                        child: Text(
                          context.tr('discover_header'),
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.2,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Search field matching UI
                      TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        onSubmitted: _onSearchSubmitted,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: context.tr('search_hint'),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          suffixIcon: hasQuery
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 19,
                                    color: AppColors.textSecondary,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    provider.clearSearch();
                                    setState(() {});
                                  },
                                )
                              : IconButton(
                                  icon: const Icon(
                                    Icons.qr_code_scanner_rounded,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: widget.onOpenScanBarcode,
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Scan Barcode & Paste Link dual pills
                      Row(
                        children: [
                          Expanded(
                            child: AnimatedScaleTap(
                              onTap: widget.onOpenScanBarcode,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.qr_code_scanner_rounded,
                                      size: 17,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        context.tr('scan_barcode'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AnimatedScaleTap(
                              onTap: widget.onOpenPasteLink,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.link_rounded,
                                      size: 18,
                                      color: AppColors.textPrimary,
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        context.tr('paste_link'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Category Filter Chips
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final (catKey, trKey) = _categories[idx];
                            final selected =
                                !hasQuery && provider.selectedCategory == catKey;
                            return AnimatedScaleTap(
                              onTap: () {
                                if (hasQuery) {
                                  _searchController.clear();
                                  provider.clearSearch();
                                }
                                provider.loadLiveFeed(
                                  category: catKey,
                                  force: true,
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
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
                      const SizedBox(height: 20),
                      // Section Title
                      Row(
                        children: [
                          Text(
                            hasQuery
                                ? context.tr('search_results')
                                : context.tr('live_products_title'),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          if (!isLoading)
                            Text(
                              '${items.length}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
            // Live Feed / Search Body
            SliverToBoxAdapter(
              child: Responsive.constrainedBody(
                context: context,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 28),
                  child: isLoading
                      ? const ProductShimmerList(count: 4)
                      : items.isEmpty
                          ? _EmptyLiveState(
                              message: context.tr('no_results'),
                              retryLabel: context.tr('retry'),
                              onRetry: () {
                                if (hasQuery) {
                                  provider.search(_searchController.text);
                                } else {
                                  provider.loadLiveFeed(force: true);
                                }
                              },
                            )
                          : cols == 1
                              ? ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: items.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, idx) {
                                    final item = items[idx];
                                    return AnimatedEntrance(
                                      delay: Duration(
                                        milliseconds: (idx * 45).clamp(0, 260),
                                      ),
                                      child: ProductCard(
                                        product: item,
                                        onTap: () => _openAlternatives(item),
                                      ),
                                    );
                                  },
                                )
                              : Wrap(
                                  spacing: 14,
                                  runSpacing: 14,
                                  children: List.generate(items.length, (idx) {
                                    final item = items[idx];
                                    return LayoutBuilder(
                                      builder: (context, constraints) {
                                        final width =
                                            (constraints.maxWidth - 14) / 2;
                                        return SizedBox(
                                          width: width,
                                          child: AnimatedEntrance(
                                            delay: Duration(
                                              milliseconds:
                                                  (idx * 40).clamp(0, 240),
                                            ),
                                            child: ProductCard(
                                              product: item,
                                              onTap: () =>
                                                  _openAlternatives(item),
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  }),
                                ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLiveState extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  const _EmptyLiveState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            Icons.travel_explore_rounded,
            size: 40,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            child: Text(retryLabel),
          ),
        ],
      ),
    );
  }
}
