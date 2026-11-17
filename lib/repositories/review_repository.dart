import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewRepository {
  ReviewRepository(this.db);
  final FirebaseFirestore db;

  Future<void> createReview({
    required String customerId,
    required String tailorId,
    required String orderId,
    required double rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating must be from 1 to 5.');
    }
    await db.collection('reviews').doc(orderId).set({
      'customerId': customerId,
      'tailorId': tailorId,
      'orderId': orderId,
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
