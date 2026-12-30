import '../core/constants/api_constants.dart';
import '../models/product_model.dart';
import 'open_facts_service.dart';
import 'open_prices_service.dart';
import 'url_parser_service.dart';
import 'wikidata_service.dart';

class ProductRepository {
  final OpenFactsService _openFacts;
  final OpenPricesService _openPrices;
  final WikidataService _wikidata;
  final UrlParserService _urlParser;

  ProductRepository({
    OpenFactsService? openFacts,
    OpenPricesService? openPrices,
    WikidataService? wikidata,
    UrlParserService? urlParser,
  })  : _openFacts = openFacts ?? OpenFactsService(),
        _openPrices = openPrices ?? OpenPricesService(),
        _wikidata = wikidata ?? WikidataService(),
        _urlParser = urlParser ?? UrlParserService();

  /// Fetches live discover products across Open Food, Beauty, Products & Pet Food APIs.
  Future<List<ProductModel>> fetchLiveFeed({String category = 'All'}) async {
    List<ProductModel> products = [];

    switch (category) {
      case 'Groceries':
        products = await _openFacts.searchDomain(
          domain: ProductDomain.food,
          categoryTag: 'snacks',
          pageSize: 14,
        );
        break;
      case 'Beverages':
        products = await _openFacts.searchDomain(
          domain: ProductDomain.food,
          categoryTag: 'beverages',
          pageSize: 14,
        );
        break;
      case 'Skincare':
        products = await _openFacts.searchDomain(
          domain: ProductDomain.beauty,
          pageSize: 14,
        );
        break;
      case 'Household':
        products = await _openFacts.searchDomain(
          domain: ProductDomain.products,
          pageSize: 14,
        );
        break;
      case 'Pet Food':
        products = await _openFacts.searchDomain(
          domain: ProductDomain.petFood,
          pageSize: 14,
        );
        break;
      default:
        final batches = await Future.wait([
          _openFacts.searchDomain(domain: ProductDomain.food, pageSize: 8),
          _openFacts.searchDomain(domain: ProductDomain.beauty, pageSize: 6),
          _openFacts.searchDomain(domain: ProductDomain.products, pageSize: 4),
          _openFacts.searchDomain(domain: ProductDomain.petFood, pageSize: 4),
        ]);
        for (final batch in batches) {
          products.addAll(batch);
        }
    }

    // Deduplicate by barcode
    final unique = <String, ProductModel>{};
    for (final p in products) {
      unique.putIfAbsent(p.barcode, () => p);
    }
    return unique.values.toList();
  }

  /// Searches live across Open*Facts APIs by keyword or barcode.
  Future<List<ProductModel>> searchProducts(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    // Direct barcode search
    if (RegExp(r'^\d{8,14}$').hasMatch(trimmed)) {
      final hit = await lookupByBarcode(trimmed);
      return hit != null ? [hit] : [];
    }

    final batches = await Future.wait([
      _openFacts.searchDomain(domain: ProductDomain.food, query: trimmed, pageSize: 8),
      _openFacts.searchDomain(domain: ProductDomain.beauty, query: trimmed, pageSize: 6),
      _openFacts.searchDomain(domain: ProductDomain.products, query: trimmed, pageSize: 5),
      _openFacts.searchDomain(domain: ProductDomain.petFood, query: trimmed, pageSize: 4),
    ]);

    final unique = <String, ProductModel>{};
    for (final batch in batches) {
      for (final p in batch) {
        unique.putIfAbsent(p.barcode, () => p);
      }
    }
    return unique.values.toList();
  }

  /// Looks up a single barcode and enriches it with Open Prices & Wikidata brand HQ.
  Future<ProductModel?> lookupByBarcode(String barcode) async {
    final product = await _openFacts.lookupByBarcode(barcode);
    if (product == null) return null;
    return enrichProduct(product);
  }

  /// Parses a shopping link and resolves the top live product match.
  Future<ProductModel?> lookupFromShoppingUrl(String url) async {
    final parsed = await _urlParser.parseShoppingUrl(url);
    if (parsed == null) return null;

    if (parsed.barcode != null) {
      return lookupByBarcode(parsed.barcode!);
    }

    final results = await searchProducts(parsed.query);
    if (results.isEmpty) return null;
    return enrichProduct(results.first);
  }

  /// Enriches a product with live price (Open Prices) and Brand HQ (Wikidata SPARQL).
  Future<ProductModel> enrichProduct(ProductModel product) async {
    final results = await Future.wait([
      _openPrices.fetchLatestPrice(product.barcode),
      _wikidata.fetchBrandCountry(product.brand),
    ]);

    final quote = results[0] as PriceQuote?;
    final brandCountry = results[1] as String?;

    var updatedOrigin = product.originStatus;
    var updatedOriginLabel = product.manufacturingOrigin;

    // If manufacturing origin was unknown, check Wikidata brand HQ as a helpful signal
    if (updatedOrigin == OriginStatus.unknown && brandCountry != null) {
      if (brandCountry.toLowerCase().contains('india')) {
        updatedOrigin = OriginStatus.madeInIndia;
        updatedOriginLabel = 'India (Brand HQ)';
      } else {
        updatedOrigin = OriginStatus.imported;
        updatedOriginLabel = '$brandCountry Brand';
      }
    }

    return product.copyWith(
      price: quote?.price ?? product.price,
      priceCurrency: quote?.currency ?? product.priceCurrency,
      priceStore: quote?.storeName ?? product.priceStore,
      brandCountry: brandCountry ?? product.brandCountry,
      originStatus: updatedOrigin,
      manufacturingOrigin: updatedOriginLabel,
    );
  }

  /// Finds similar Made in India products in the same domain/category and ranks them by similarity.
  /// Works for BOTH imported products AND Indian products (excludes the exact same barcode).
  Future<List<ProductModel>> findIndianAlternatives(ProductModel baseProduct) async {
    final primaryCategoryTag = _bestCategoryTag(baseProduct.categoryTags);
    final nameKeywords = _extractKeywords(baseProduct.name);

    final futures = <Future<List<ProductModel>>>[];

    if (primaryCategoryTag != null) {
      futures.add(
        _openFacts.searchDomain(
          domain: baseProduct.domain,
          categoryTag: primaryCategoryTag,
          indiaOnly: true,
          pageSize: 16,
        ),
      );
    }

    if (nameKeywords.isNotEmpty) {
      futures.add(
        _openFacts.searchDomain(
          domain: baseProduct.domain,
          query: nameKeywords,
          indiaOnly: true,
          pageSize: 14,
        ),
      );
    }

    // Broad fallback within the same Open*Facts domain filtered to India
    futures.add(
      _openFacts.searchDomain(
        domain: baseProduct.domain,
        indiaOnly: true,
        pageSize: 12,
      ),
    );

    final batches = await Future.wait(futures);
    final candidateMap = <String, ProductModel>{};

    for (final batch in batches) {
      for (final item in batch) {
        if (item.barcode == baseProduct.barcode) continue;
        if (!item.isMadeInIndia) continue;
        candidateMap.putIfAbsent(item.barcode, () => item);
      }
    }

    final scored = candidateMap.values.map((candidate) {
      final sim = _computeSimilarity(baseProduct, candidate);
      return candidate.copyWith(similarityScore: sim);
    }).toList();

    scored.sort((a, b) => b.similarityScore.compareTo(a.similarityScore));
    final topCandidates = scored.take(10).toList();

    // Enrich top 5 alternatives with live Open Prices in parallel
    final enriched = await Future.wait(
      topCandidates.asMap().entries.map((entry) async {
        if (entry.key < 5) {
          final quote = await _openPrices.fetchLatestPrice(entry.value.barcode);
          if (quote != null) {
            return entry.value.copyWith(
              price: quote.price,
              priceCurrency: quote.currency,
              priceStore: quote.storeName,
            );
          }
        }
        return entry.value;
      }),
    );

    return enriched;
  }

  String? _bestCategoryTag(List<String> tags) {
    if (tags.isEmpty) return null;
    // Prefer the most specific English tag (usually towards the end)
    final enTags = tags.where((t) => t.startsWith('en:')).toList();
    final chosen = enTags.isNotEmpty ? enTags.last : tags.last;
    return chosen.replaceFirst(RegExp(r'^[a-z]{2}:'), '');
  }

  String _extractKeywords(String productName) {
    const stopWords = {
      'the', 'and', 'for', 'with', 'pack', 'of', 'in', 'new', 'original',
      'classic', 'fresh', 'pure', 'natural', 'mini', 'large', 'small',
    };
    final tokens = productName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 2 && !stopWords.contains(w))
        .toList();
    if (tokens.isEmpty) return '';
    // Last 2 words usually carry the product type (e.g. "Beauty Bar", "Green Tea")
    return tokens.reversed.take(2).toList().reversed.join(' ');
  }

  double _computeSimilarity(ProductModel a, ProductModel b) {
    double score = 0;

    // 1. Category tag Jaccard overlap (up to 60 pts)
    final setA = a.categoryTags.toSet();
    final setB = b.categoryTags.toSet();
    if (setA.isNotEmpty && setB.isNotEmpty) {
      final inter = setA.intersection(setB).length;
      final union = setA.union(setB).length;
      score += (inter / union) * 60;
    }

    // 2. Product name token overlap (up to 25 pts)
    final wordsA = a.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 2)
        .toSet();
    final wordsB = b.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 2)
        .toSet();
    if (wordsA.isNotEmpty && wordsB.isNotEmpty) {
      final inter = wordsA.intersection(wordsB).length;
      final union = wordsA.union(wordsB).length;
      score += (inter / union) * 25;
    }

    // 3. Same UI category & rich product metadata (up to 15 pts)
    if (a.category == b.category) score += 8;
    if (b.imageUrl != null) score += 4;
    if (b.ingredients != null) score += 3;

    return score;
  }
}
