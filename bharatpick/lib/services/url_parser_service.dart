import 'package:http/http.dart' as http;

class ParsedLinkResult {
  final String? barcode;
  final String query;
  final String? storeName;

  const ParsedLinkResult({
    this.barcode,
    required this.query,
    this.storeName,
  });
}

class UrlParserService {
  final http.Client _client;

  UrlParserService({http.Client? client}) : _client = client ?? http.Client();

  /// Extracts a barcode or clean product search phrase from Amazon, Flipkart, Nykaa, BigBasket, or Open*Facts links.
  Future<ParsedLinkResult?> parseShoppingUrl(String rawInput) async {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    // Direct barcode pasted
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length >= 8 && digitsOnly.length <= 14 && !trimmed.contains('http')) {
      return ParsedLinkResult(barcode: digitsOnly, query: digitsOnly);
    }

    final uri = Uri.tryParse(trimmed.startsWith('http') ? trimmed : 'https://$trimmed');
    if (uri == null || uri.host.isEmpty) {
      return ParsedLinkResult(query: trimmed);
    }

    final host = uri.host.toLowerCase();
    final store = _detectStore(host);

    // Check if it is an Open*Facts URL containing a barcode
    if (host.contains('openfoodfacts') ||
        host.contains('openbeautyfacts') ||
        host.contains('openproductsfacts') ||
        host.contains('openpetfoodfacts')) {
      final match = RegExp(r'/product/(\d{8,14})').firstMatch(uri.path);
      if (match != null) {
        return ParsedLinkResult(
          barcode: match.group(1),
          query: match.group(1)!,
          storeName: 'Open Facts',
        );
      }
    }

    // Extract readable slug from URL path segments (e.g., amazon.in/Dove-Beauty-Bar/dp/B0...)
    final segments = uri.pathSegments
        .where((s) =>
            s.length > 3 &&
            s != 'dp' &&
            s != 'gp' &&
            s != 'product' &&
            s != 'p' &&
            s != 'pd' &&
            !RegExp(r'^[A-Z0-9]{8,12}$').hasMatch(s) &&
            !RegExp(r'^itm[a-z0-9]+$', caseSensitive: false).hasMatch(s))
        .toList();

    if (segments.isNotEmpty) {
      // Pick the longest descriptive slug segment
      segments.sort((a, b) => b.length.compareTo(a.length));
      final cleaned = _cleanSlug(segments.first);
      if (cleaned.length >= 3) {
        return ParsedLinkResult(query: cleaned, storeName: store);
      }
    }

    // Fallback: attempt to fetch page <title> for short links (amzn.in, dl.flipkart.com, etc.)
    final title = await _fetchPageTitle(uri);
    if (title != null && title.isNotEmpty) {
      return ParsedLinkResult(query: title, storeName: store);
    }

    return null;
  }

  String _cleanSlug(String slug) {
    final decoded = Uri.decodeComponent(slug);
    final words = decoded
        .replaceAll(RegExp(r'[-_+/]+'), ' ')
        .replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 1)
        .take(5)
        .toList();
    return words.join(' ').trim();
  }

  String? _detectStore(String host) {
    if (host.contains('amazon') || host.contains('amzn')) return 'Amazon.in';
    if (host.contains('flipkart')) return 'Flipkart';
    if (host.contains('nykaa')) return 'Nykaa';
    if (host.contains('bigbasket')) return 'BigBasket';
    if (host.contains('blinkit')) return 'Blinkit';
    if (host.contains('zepto')) return 'Zepto';
    return host.replaceFirst('www.', '');
  }

  Future<String?> _fetchPageTitle(Uri uri) async {
    try {
      final response = await _client.get(
        uri,
        headers: {
          'User-Agent': 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36',
        },
      ).timeout(const Duration(seconds: 7));

      if (response.statusCode != 200) return null;
      final match = RegExp(
        r'<title[^>]*>(.*?)</title>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(response.body);
      if (match == null) return null;

      final rawTitle = match.group(1) ?? '';
      final stripped = rawTitle
          .replaceAll(RegExp(r'Amazon\.in\s*[:|-]?', caseSensitive: false), '')
          .replaceAll(RegExp(r'Buy\s+', caseSensitive: false), '')
          .replaceAll(RegExp(r'Online at Low Prices.*', caseSensitive: false), '')
          .replaceAll(RegExp(r'Flipkart\.com.*', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

      return stripped.split(' ').take(5).join(' ');
    } catch (_) {
      return null;
    }
  }
}
