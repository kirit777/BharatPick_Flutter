import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product_model.dart';
import '../models/saved_swap_model.dart';

class SavedSwapsProvider extends ChangeNotifier {
  static const String _prefKey = 'bharatpick_saved_swaps_v1';
  final List<SavedSwapModel> _items = [];

  List<SavedSwapModel> get items => List.unmodifiable(_items);
  int get count => _items.length;

  double get totalEstimatedSavingsInr {
    double sum = 0;
    for (final item in _items) {
      final s = item.estimatedSavingsInr;
      if (s != null && s > 0) sum += s;
    }
    return sum;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_prefKey);
    if (rawList == null) return;

    _items.clear();
    for (final raw in rawList) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _items.add(SavedSwapModel.fromJson(map));
      } catch (_) {}
    }
    notifyListeners();
  }

  String swapIdFor(ProductModel original, ProductModel alternative) =>
      '${original.barcode}_${alternative.barcode}';

  bool isSaved(ProductModel original, ProductModel alternative) {
    final id = swapIdFor(original, alternative);
    return _items.any((e) => e.id == id);
  }

  Future<bool> toggleSwap(ProductModel original, ProductModel alternative) async {
    final id = swapIdFor(original, alternative);
    final existingIdx = _items.indexWhere((e) => e.id == id);
    bool added;

    if (existingIdx >= 0) {
      _items.removeAt(existingIdx);
      added = false;
    } else {
      _items.insert(
        0,
        SavedSwapModel(
          id: id,
          originalProduct: original,
          indianAlternative: alternative,
          savedAt: DateTime.now(),
        ),
      );
      added = true;
    }

    notifyListeners();
    await _persist();
    return added;
  }

  Future<void> removeById(String id) async {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _items.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_prefKey, encoded);
  }
}
