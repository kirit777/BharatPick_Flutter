import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/api_constants.dart';

class WikidataService {
  final http.Client _client;
  final Map<String, String?> _brandCountryCache = {};

  WikidataService({http.Client? client}) : _client = client ?? http.Client();

  /// Queries Wikidata SPARQL to resolve a brand/company's headquarters or country of origin.
  Future<String?> fetchBrandCountry(String brandName) async {
    final cleanBrand = brandName.trim();
    if (cleanBrand.length < 2 || cleanBrand.toLowerCase() == 'unknown brand') {
      return null;
    }

    final key = cleanBrand.toLowerCase();
    if (_brandCountryCache.containsKey(key)) {
      return _brandCountryCache[key];
    }

    final escaped = cleanBrand
        .replaceAll('\\', '\\\\')
        .replaceAll('"', '\\"')
        .replaceAll('\n', ' ');

    final sparql = '''
SELECT ?countryLabel WHERE {
  ?item rdfs:label "$escaped"@en .
  { ?item wdt:P17 ?country . } UNION { ?item wdt:P495 ?country . }
  SERVICE wikibase:label { bd:serviceParam wikibase:language "en". }
}
LIMIT 1
''';

    try {
      final uri = Uri.parse(ApiConstants.wikidataSparqlUrl).replace(
        queryParameters: {'query': sparql, 'format': 'json'},
      );
      final response = await _client.get(
        uri,
        headers: {
          ...ApiConstants.defaultHeaders,
          'Accept': 'application/sparql-results+json',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        _brandCountryCache[key] = null;
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final bindings = (data['results']?['bindings'] as List<dynamic>?) ?? [];
      if (bindings.isEmpty) {
        _brandCountryCache[key] = null;
        return null;
      }

      final country = bindings.first['countryLabel']?['value']?.toString();
      _brandCountryCache[key] = country;
      return country;
    } catch (_) {
      return null;
    }
  }
}
