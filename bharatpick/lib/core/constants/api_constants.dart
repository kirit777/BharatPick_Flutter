enum ProductDomain {
  food,
  beauty,
  products,
  petFood,
}

class ApiConstants {
  ApiConstants._();

  static const Map<String, String> defaultHeaders = {
    'User-Agent': 'BharatPick/1.0 (Flutter; https://bharatpick.app)',
    'Accept': 'application/json',
  };

  static const Duration timeout = Duration(seconds: 12);

  static String baseUrlFor(ProductDomain domain) {
    switch (domain) {
      case ProductDomain.food:
        return 'https://world.openfoodfacts.org';
      case ProductDomain.beauty:
        return 'https://world.openbeautyfacts.org';
      case ProductDomain.products:
        return 'https://world.openproductsfacts.org';
      case ProductDomain.petFood:
        return 'https://world.openpetfoodfacts.org';
    }
  }

  static String sourceLabelFor(ProductDomain domain) {
    switch (domain) {
      case ProductDomain.food:
        return 'Open Food Facts';
      case ProductDomain.beauty:
        return 'Open Beauty Facts';
      case ProductDomain.products:
        return 'Open Products Facts';
      case ProductDomain.petFood:
        return 'Open Pet Food Facts';
    }
  }

  static const String openPricesBase = 'https://prices.openfoodfacts.org/api/v1';
  static const String wikidataSparqlUrl = 'https://query.wikidata.org/sparql';
}
