import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/api_constants.dart';
import '../models/product_model.dart';

class OpenFactsService {
  final http.Client _client;

  OpenFactsService({http.Client? client}) : _client = client ?? http.Client();

  static const String _fields =
      'code,product_name,product_name_en,brands,categories,categories_tags,'
      'image_front_url,image_url,quantity,ingredients_text,ingredients_text_en,'
      'nutriscore_grade,packaging,origins,origins_tags,manufacturing_places,'
      'manufacturing_places_tags,countries,countries_tags,url';

  /// Look up a barcode across all 4 Open*Facts APIs in parallel.
  Future<ProductModel?> lookupByBarcode(String rawBarcode) async {
    final barcode = rawBarcode.replaceAll(RegExp(r'[^0-9]'), '');
    if (barcode.isEmpty) return null;

    final domains = [
      ProductDomain.food,
      ProductDomain.beauty,
      ProductDomain.products,
      ProductDomain.petFood,
    ];

    final results = await Future.wait(
      domains.map((domain) => _fetchBarcodeFromDomain(barcode, domain)),
    );

    for (final product in results) {
      if (product != null) return product;
    }
    return null;
  }

  Future<ProductModel?> _fetchBarcodeFromDomain(
    String barcode,
    ProductDomain domain,
  ) async {
    try {
      final base = ApiConstants.baseUrlFor(domain);
      final uri = Uri.parse('$base/api/v2/product/$barcode.json?fields=$_fields');
      final response = await _client
          .get(uri, headers: ApiConstants.defaultHeaders)
          .timeout(ApiConstants.timeout);

      if (response.statusCode != 200) return null;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['status'] != 1 || body['product'] == null) return null;

      return _parseProduct(
        Map<String, dynamic>.from(body['product'] as Map),
        domain,
      );
    } catch (_) {
      return null;
    }
  }

  /// Search products live in a specific Open*Facts domain.
  Future<List<ProductModel>> searchDomain({
    required ProductDomain domain,
    String query = '',
    String? categoryTag,
    bool indiaOnly = false,
    int pageSize = 14,
  }) async {
    try {
      final base = ApiConstants.baseUrlFor(domain);
      final params = <String, String>{
        'action': 'process',
        'json': '1',
        'page_size': '$pageSize',
        'fields': _fields,
        'sort_by': 'unique_scans_n',
      };

      if (query.trim().isNotEmpty) {
        params['search_terms'] = query.trim();
        params['search_simple'] = '1';
      }

      int tagIdx = 0;
      if (indiaOnly) {
        params['tagtype_$tagIdx'] = 'countries';
        params['tag_contains_$tagIdx'] = 'contains';
        params['tag_$tagIdx'] = 'india';
        tagIdx++;
      }

      if (categoryTag != null && categoryTag.isNotEmpty) {
        params['tagtype_$tagIdx'] = 'categories';
        params['tag_contains_$tagIdx'] = 'contains';
        params['tag_$tagIdx'] = categoryTag;
      }

      final uri = Uri.parse('$base/cgi/search.pl').replace(queryParameters: params);
      final response = await _client
          .get(uri, headers: ApiConstants.defaultHeaders)
          .timeout(ApiConstants.timeout);

      if (response.statusCode != 200) return [];
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final list = body['products'] as List<dynamic>? ?? [];

      final parsed = <ProductModel>[];
      for (final item in list) {
        if (item is Map) {
          final product = _parseProduct(
            Map<String, dynamic>.from(item),
            domain,
          );
          if (product != null) {
            if (!indiaOnly || product.isMadeInIndia) {
              parsed.add(product);
            }
          }
        }
      }
      return parsed;
    } catch (_) {
      return [];
    }
  }

  /// Parse raw JSON product from Open*Facts and accurately assess manufacturing origin.
  ProductModel? _parseProduct(Map<String, dynamic> raw, ProductDomain domain) {
    final code = (raw['code'] ?? '').toString().trim();
    final nameEn = (raw['product_name_en'] ?? '').toString().trim();
    final nameLocal = (raw['product_name'] ?? '').toString().trim();
    final name = nameEn.isNotEmpty ? nameEn : nameLocal;

    if (name.isEmpty || code.isEmpty) return null;

    final brandRaw = (raw['brands'] ?? '').toString().trim();
    final brand = brandRaw.isNotEmpty ? brandRaw.split(',').first.trim() : 'Unknown Brand';

    final rawTags = (raw['categories_tags'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    final imageUrl = _cleanUrl(raw['image_front_url']) ?? _cleanUrl(raw['image_url']);
    final quantity = _cleanText(raw['quantity']);
    final ingredients = _cleanText(raw['ingredients_text_en']) ?? _cleanText(raw['ingredients_text']);
    final nutriScore = _cleanText(raw['nutriscore_grade'])?.toUpperCase();
    final packaging = _cleanText(raw['packaging']);

    final isGs1India = code.startsWith('890');

    final manufacturingPlaces = _cleanText(raw['manufacturing_places']) ?? '';
    final origins = _cleanText(raw['origins']) ?? '';
    final manufacturingTags = _stringList(raw['manufacturing_places_tags']);
    final originsTags = _stringList(raw['origins_tags']);
    final countriesTags = _stringList(raw['countries_tags']);

    final originInfo = _determineOrigin(
      isGs1India: isGs1India,
      manufacturingPlaces: manufacturingPlaces,
      origins: origins,
      manufacturingTags: manufacturingTags,
      originsTags: originsTags,
      countriesTags: countriesTags,
    );

    final uiCategory = _mapUiCategory(domain, rawTags, (raw['categories'] ?? '').toString());
    final sourceUrl = _cleanUrl(raw['url']) ??
        '${ApiConstants.baseUrlFor(domain)}/product/$code';

    return ProductModel(
      barcode: code,
      name: name,
      brand: brand,
      category: uiCategory,
      categoryTags: rawTags,
      imageUrl: imageUrl,
      quantity: quantity,
      ingredients: ingredients,
      nutriScore: (nutriScore != null && RegExp(r'^[A-E]$').hasMatch(nutriScore))
          ? nutriScore
          : null,
      packaging: packaging,
      manufacturingOrigin: originInfo.$2,
      originStatus: originInfo.$1,
      isGs1IndiaBarcode: isGs1India,
      domain: domain,
      sourceName: ApiConstants.sourceLabelFor(domain),
      sourceUrl: sourceUrl,
    );
  }

  (OriginStatus, String) _determineOrigin({
    required bool isGs1India,
    required String manufacturingPlaces,
    required String origins,
    required List<String> manufacturingTags,
    required List<String> originsTags,
    required List<String> countriesTags,
  }) {
    final combinedOrigin = '$manufacturingPlaces $origins'.toLowerCase();
    final allOriginTags = [...manufacturingTags, ...originsTags]
        .map((e) => e.toLowerCase())
        .toList();

    final hasIndiaManufacturing = combinedOrigin.contains('india') ||
        allOriginTags.any((t) => t.contains('india'));

    if (hasIndiaManufacturing) {
      final place = manufacturingPlaces.isNotEmpty
          ? manufacturingPlaces
          : (origins.isNotEmpty ? origins : 'India');
      return (OriginStatus.madeInIndia, place);
    }

    if (isGs1India && manufacturingPlaces.isEmpty && origins.isEmpty) {
      return (OriginStatus.madeInIndia, 'India (GS1 890)');
    }

    if (manufacturingPlaces.isNotEmpty) {
      return (OriginStatus.imported, manufacturingPlaces);
    }
    if (origins.isNotEmpty) {
      return (OriginStatus.imported, origins);
    }

    // Fallback to GS1 barcode prefix for common foreign prefixes
    final gs1Country = _countryFromGs1Prefix(countriesTags);
    if (isGs1India) {
      return (OriginStatus.madeInIndia, 'India (GS1 890)');
    }

    if (gs1Country != null) {
      if (gs1Country.toLowerCase() == 'india') {
        return (OriginStatus.madeInIndia, 'India');
      }
      return (OriginStatus.imported, gs1Country);
    }

    return (OriginStatus.unknown, 'Not specified on label');
  }

  String? _countryFromGs1Prefix(List<String> countriesTags) {
    final nonIndia = countriesTags
        .map((t) => t.replaceFirst(RegExp(r'^[a-z]{2}:'), '').replaceAll('-', ' '))
        .where((c) => c.trim().isNotEmpty)
        .toList();
    if (nonIndia.isEmpty) return null;
    final first = nonIndia.first.trim();
    return first
        .split(' ')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String _mapUiCategory(
    ProductDomain domain,
    List<String> tags,
    String rawCategories,
  ) {
    if (domain == ProductDomain.beauty) return 'Skincare';
    if (domain == ProductDomain.petFood) return 'Pet Food';
    if (domain == ProductDomain.products) return 'Household';

    final joined = '${tags.join(' ')} $rawCategories'.toLowerCase();
    if (joined.contains('beverage') ||
        joined.contains('drink') ||
        joined.contains('juice') ||
        joined.contains('tea') ||
        joined.contains('coffee') ||
        joined.contains('soda')) {
      return 'Beverages';
    }
    return 'Groceries';
  }

  List<String> _stringList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    return const [];
  }

  String? _cleanText(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  String? _cleanUrl(dynamic value) {
    final text = _cleanText(value);
    if (text == null) return null;
    if (text.startsWith('http://') || text.startsWith('https://')) {
      return text;
    }
    return null;
  }
}
