import 'package:cloud_firestore/cloud_firestore.dart';

class OutfitListing {
  const OutfitListing({required this.id, required this.tailorId, required this.title, required this.category, required this.priceNGN, required this.productionDays, required this.garmentImageUrl, this.vendorName = 'Verified designer', this.vendorRating = 0});
  final String id, tailorId, title, category, garmentImageUrl, vendorName;
  final int priceNGN, productionDays;
  final double vendorRating;

  factory OutfitListing.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return OutfitListing(
      id: doc.id,
      tailorId: data['tailorId'] as String? ?? '',
      title: data['title'] as String? ?? 'Untitled outfit',
      category: data['category'] as String? ?? 'Ankara',
      priceNGN: (data['priceNGN'] as num?)?.round() ?? 0,
      productionDays: (data['productionDays'] as num?)?.round() ?? 7,
      garmentImageUrl: data['garmentImageUrl'] as String? ?? '',
      vendorName: data['vendorName'] as String? ?? 'Verified designer',
      vendorRating: (data['vendorRating'] as num?)?.toDouble() ?? 0,
    );
  }
}

class TailoringAssetListing {
  const TailoringAssetListing({required this.id, required this.supplierId, required this.title, required this.category, required this.priceNGN, required this.stockCount, required this.imageUrl, this.vendorName = 'FitCheck supplier', this.vendorRating = 0});
  final String id, supplierId, title, category, imageUrl, vendorName;
  final int priceNGN, stockCount;
  final double vendorRating;

  factory TailoringAssetListing.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return TailoringAssetListing(
      id: doc.id,
      supplierId: data['supplierId'] as String? ?? '',
      title: data['title'] as String? ?? 'Untitled supply',
      category: data['category'] as String? ?? 'Accessories',
      priceNGN: (data['priceNGN'] as num?)?.round() ?? 0,
      stockCount: (data['stockCount'] as num?)?.round() ?? 0,
      imageUrl: data['imageUrl'] as String? ?? '',
      vendorName: data['vendorName'] as String? ?? 'FitCheck supplier',
      vendorRating: (data['vendorRating'] as num?)?.toDouble() ?? 0,
    );
  }
}
