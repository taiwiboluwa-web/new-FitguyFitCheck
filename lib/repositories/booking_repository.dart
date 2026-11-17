import 'package:cloud_firestore/cloud_firestore.dart';

class BookingRepository {
  BookingRepository(this.db);
  final FirebaseFirestore db;

  Future<String> createRequest({
    required String customerId,
    required String tailorId,
    required String brief,
    required DateTime requestedDate,
    String? styleId,
  }) async {
    final request = <String, dynamic>{
      'customerId': customerId,
      'tailorId': tailorId,
      'brief': brief.trim(),
      'requestedDate': Timestamp.fromDate(requestedDate),
      'status': 'submitted',
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (styleId != null && styleId.trim().isNotEmpty) {
      request['styleId'] = styleId.trim();
    }
    final doc = await db.collection('booking_requests').add(request);
    return doc.id;
  }
}
