import 'product_model.dart';

class SavedSwapModel {
  final String id;
  final ProductModel originalProduct;
  final ProductModel indianAlternative;
  final DateTime savedAt;

  const SavedSwapModel({
    required this.id,
    required this.originalProduct,
    required this.indianAlternative,
    required this.savedAt,
  });

  double? get estimatedSavingsInr {
    if (originalProduct.price != null &&
        indianAlternative.price != null &&
        originalProduct.priceCurrency.toUpperCase() == 'INR' &&
        indianAlternative.priceCurrency.toUpperCase() == 'INR') {
      final diff = originalProduct.price! - indianAlternative.price!;
      return diff > 0 ? diff : 0;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'originalProduct': originalProduct.toJson(),
        'indianAlternative': indianAlternative.toJson(),
        'savedAt': savedAt.toIso8601String(),
      };

  factory SavedSwapModel.fromJson(Map<String, dynamic> json) {
    return SavedSwapModel(
      id: (json['id'] ?? '').toString(),
      originalProduct: ProductModel.fromJson(
        Map<String, dynamic>.from(json['originalProduct'] as Map),
      ),
      indianAlternative: ProductModel.fromJson(
        Map<String, dynamic>.from(json['indianAlternative'] as Map),
      ),
      savedAt: DateTime.tryParse((json['savedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
