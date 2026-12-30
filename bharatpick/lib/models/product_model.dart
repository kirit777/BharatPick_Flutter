import '../core/constants/api_constants.dart';

enum OriginStatus {
  madeInIndia,
  imported,
  unknown,
}

class ProductModel {
  final String barcode;
  final String name;
  final String brand;
  final String category;
  final List<String> categoryTags;
  final String? imageUrl;
  final String? quantity;
  final String? ingredients;
  final String? nutriScore;
  final String? packaging;
  final String manufacturingOrigin;
  final String? brandCountry;
  final OriginStatus originStatus;
  final bool isGs1IndiaBarcode;
  final double? price;
  final String priceCurrency;
  final String? priceStore;
  final ProductDomain domain;
  final String sourceName;
  final String? sourceUrl;
  final double similarityScore;

  const ProductModel({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.category,
    required this.categoryTags,
    this.imageUrl,
    this.quantity,
    this.ingredients,
    this.nutriScore,
    this.packaging,
    required this.manufacturingOrigin,
    this.brandCountry,
    required this.originStatus,
    required this.isGs1IndiaBarcode,
    this.price,
    this.priceCurrency = 'INR',
    this.priceStore,
    required this.domain,
    required this.sourceName,
    this.sourceUrl,
    this.similarityScore = 0.0,
  });

  bool get isMadeInIndia => originStatus == OriginStatus.madeInIndia;

  String get displayPrice {
    if (price == null || price! <= 0) return '';
    final symbol = _currencySymbol(priceCurrency);
    final formatted = price! >= 100
        ? price!.toStringAsFixed(0)
        : price!.toStringAsFixed(2).replaceAll(RegExp(r'\.00$'), '');
    return '$symbol$formatted';
  }

  static String _currencySymbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'INR':
        return '₹';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      default:
        return '${currency.toUpperCase()} ';
    }
  }

  int get detailRichnessScore {
    int score = 0;
    if (imageUrl != null && imageUrl!.isNotEmpty) score += 2;
    if (quantity != null && quantity!.isNotEmpty) score += 1;
    if (ingredients != null && ingredients!.isNotEmpty) score += 2;
    if (nutriScore != null && nutriScore!.isNotEmpty) score += 1;
    if (packaging != null && packaging!.isNotEmpty) score += 1;
    if (price != null && price! > 0) score += 3;
    return score;
  }

  ProductModel copyWith({
    String? brandCountry,
    double? price,
    String? priceCurrency,
    String? priceStore,
    OriginStatus? originStatus,
    String? manufacturingOrigin,
    double? similarityScore,
  }) {
    return ProductModel(
      barcode: barcode,
      name: name,
      brand: brand,
      category: category,
      categoryTags: categoryTags,
      imageUrl: imageUrl,
      quantity: quantity,
      ingredients: ingredients,
      nutriScore: nutriScore,
      packaging: packaging,
      manufacturingOrigin: manufacturingOrigin ?? this.manufacturingOrigin,
      brandCountry: brandCountry ?? this.brandCountry,
      originStatus: originStatus ?? this.originStatus,
      isGs1IndiaBarcode: isGs1IndiaBarcode,
      price: price ?? this.price,
      priceCurrency: priceCurrency ?? this.priceCurrency,
      priceStore: priceStore ?? this.priceStore,
      domain: domain,
      sourceName: sourceName,
      sourceUrl: sourceUrl,
      similarityScore: similarityScore ?? this.similarityScore,
    );
  }

  Map<String, dynamic> toJson() => {
        'barcode': barcode,
        'name': name,
        'brand': brand,
        'category': category,
        'categoryTags': categoryTags,
        'imageUrl': imageUrl,
        'quantity': quantity,
        'ingredients': ingredients,
        'nutriScore': nutriScore,
        'packaging': packaging,
        'manufacturingOrigin': manufacturingOrigin,
        'brandCountry': brandCountry,
        'originStatus': originStatus.name,
        'isGs1IndiaBarcode': isGs1IndiaBarcode,
        'price': price,
        'priceCurrency': priceCurrency,
        'priceStore': priceStore,
        'domain': domain.name,
        'sourceName': sourceName,
        'sourceUrl': sourceUrl,
        'similarityScore': similarityScore,
      };

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      barcode: (json['barcode'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      brand: (json['brand'] ?? '').toString(),
      category: (json['category'] ?? 'Groceries').toString(),
      categoryTags: (json['categoryTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      imageUrl: json['imageUrl']?.toString(),
      quantity: json['quantity']?.toString(),
      ingredients: json['ingredients']?.toString(),
      nutriScore: json['nutriScore']?.toString(),
      packaging: json['packaging']?.toString(),
      manufacturingOrigin: (json['manufacturingOrigin'] ?? '').toString(),
      brandCountry: json['brandCountry']?.toString(),
      originStatus: OriginStatus.values.firstWhere(
        (e) => e.name == json['originStatus'],
        orElse: () => OriginStatus.unknown,
      ),
      isGs1IndiaBarcode: json['isGs1IndiaBarcode'] == true,
      price: (json['price'] as num?)?.toDouble(),
      priceCurrency: (json['priceCurrency'] ?? 'INR').toString(),
      priceStore: json['priceStore']?.toString(),
      domain: ProductDomain.values.firstWhere(
        (e) => e.name == json['domain'],
        orElse: () => ProductDomain.food,
      ),
      sourceName: (json['sourceName'] ?? 'Open Food Facts').toString(),
      sourceUrl: json['sourceUrl']?.toString(),
      similarityScore: (json['similarityScore'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ProductComparisonPair {
  final ProductModel baseProduct;
  final ProductModel alternativeProduct;

  const ProductComparisonPair({
    required this.baseProduct,
    required this.alternativeProduct,
  });

  double? get savingsAmount {
    if (baseProduct.price == null || alternativeProduct.price == null) {
      return null;
    }
    if (baseProduct.priceCurrency.toUpperCase() !=
        alternativeProduct.priceCurrency.toUpperCase()) {
      return null;
    }
    final diff = baseProduct.price! - alternativeProduct.price!;
    return diff > 0 ? diff : null;
  }

  int? get savingsPercent {
    final diff = savingsAmount;
    if (diff == null || baseProduct.price == null || baseProduct.price! <= 0) {
      return null;
    }
    return ((diff / baseProduct.price!) * 100).round();
  }
}
