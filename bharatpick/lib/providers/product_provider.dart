import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../services/product_repository.dart';

class ProductProvider extends ChangeNotifier {
  final ProductRepository _repository;

  ProductProvider({ProductRepository? repository})
      : _repository = repository ?? ProductRepository();

  String _selectedCategory = 'All';
  List<ProductModel> _feedProducts = [];
  List<ProductModel> _searchResults = [];
  bool _isLoadingFeed = false;
  bool _isSearching = false;
  bool _isLookingUp = false;
  bool _isLoadingAlternatives = false;
  String? _error;

  ProductModel? _activeProduct;
  List<ProductModel> _activeAlternatives = [];

  String get selectedCategory => _selectedCategory;
  List<ProductModel> get feedProducts => _feedProducts;
  List<ProductModel> get searchResults => _searchResults;
  bool get isLoadingFeed => _isLoadingFeed;
  bool get isSearching => _isSearching;
  bool get isLookingUp => _isLookingUp;
  bool get isLoadingAlternatives => _isLoadingAlternatives;
  String? get error => _error;
  ProductModel? get activeProduct => _activeProduct;
  List<ProductModel> get activeAlternatives => _activeAlternatives;

  Future<void> loadLiveFeed({String? category, bool force = false}) async {
    final targetCategory = category ?? _selectedCategory;
    if (!force &&
        _feedProducts.isNotEmpty &&
        targetCategory == _selectedCategory) {
      return;
    }

    _selectedCategory = targetCategory;
    _isLoadingFeed = true;
    _error = null;
    notifyListeners();

    try {
      _feedProducts = await _repository.fetchLiveFeed(category: targetCategory);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingFeed = false;
      notifyListeners();
    }
  }

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _error = null;
    notifyListeners();

    try {
      _searchResults = await _repository.searchProducts(trimmed);
    } catch (e) {
      _error = e.toString();
      _searchResults = [];
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchResults = [];
    _isSearching = false;
    notifyListeners();
  }

  Future<ProductModel?> lookupBarcode(String barcode) async {
    _isLookingUp = true;
    _error = null;
    notifyListeners();

    try {
      final product = await _repository.lookupByBarcode(barcode);
      if (product != null) {
        _activeProduct = product;
      }
      return product;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLookingUp = false;
      notifyListeners();
    }
  }

  Future<ProductModel?> lookupShoppingUrl(String url) async {
    _isLookingUp = true;
    _error = null;
    notifyListeners();

    try {
      final product = await _repository.lookupFromShoppingUrl(url);
      if (product != null) {
        _activeProduct = product;
      }
      return product;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLookingUp = false;
      notifyListeners();
    }
  }

  /// Selects a product, enriches its origin/price/Wikidata brand HQ, and fetches similar Made-in-India products.
  Future<void> loadAlternativesFor(ProductModel product) async {
    _activeProduct = product;
    _activeAlternatives = [];
    _isLoadingAlternatives = true;
    _error = null;
    notifyListeners();

    try {
      final enrichedBase = await _repository.enrichProduct(product);
      _activeProduct = enrichedBase;
      notifyListeners();

      final alternatives = await _repository.findIndianAlternatives(enrichedBase);
      _activeAlternatives = alternatives;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingAlternatives = false;
      notifyListeners();
    }
  }

  Future<ProductModel> enrichSingle(ProductModel product) {
    return _repository.enrichProduct(product);
  }
}
