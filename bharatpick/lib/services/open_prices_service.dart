import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/api_constants.dart';

class PriceQuote {
  final double price;
  final String currency;
  final String? storeName;

  const PriceQuote({
    required this.price,
    required this.currency,
    this.storeName,
  });
}

class OpenPricesService {
  final http.Client _client;
  final Map<String, PriceQuote?> _cache = {};

  OpenPricesService({http.Client? client}) : _client = client ?? http.Client();

  Future<PriceQuote?> fetchLatestPrice(String barcode) async {
    final cleanCode = barcode.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanCode.isEmpty) return null;
    if (_cache.containsKey(cleanCode)) return _cache[cleanCode];

    try {
      final uri = Uri.parse(
        '${ApiConstants.openPricesBase}/prices?product_code=$cleanCode&size=10&order_by=-date',
      );
      final response = await _client
          .get(uri, headers: ApiConstants.defaultHeaders)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        _cache[cleanCode] = null;
        return null;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final items = body['items'] as List<dynamic>? ?? [];
      if (items.isEmpty) {
        _cache[cleanCode] = null;
        return null;
      }

      // Prefer INR price quote if available, otherwise latest verified price
      Map<String, dynamic>? chosen;
      for (final raw in items) {
        if (raw is Map) {
          final map = Map<String, dynamic>.from(raw);
          if ((map['currency'] ?? '').toString().toUpperCase() == 'INR' &&
              map['price'] != null) {
            chosen = map;
            break;
          }
        }
      }
      chosen ??= Map<String, dynamic>.from(items.first as Map);

      final priceNum = (chosen['price'] as num?)?.toDouble();
      if (priceNum == null || priceNum <= 0) {
        _cache[cleanCode] = null;
        return null;
      }

      final currency = (chosen['currency'] ?? 'INR').toString().toUpperCase();
      final location = chosen['location'];
      String? store;
      if (location is Map) {
        store = location['osm_name']?.toString();
      }

      final quote = PriceQuote(
        price: priceNum,
        currency: currency,
        storeName: store,
      );
      _cache[cleanCode] = quote;
      return quote;
    } catch (_) {
      return null;
    }
  }
}
