import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/tailor_model.dart';

class TailorRepository {
  TailorRepository(this.db);
  final FirebaseFirestore db;

  Stream<List<TailorModel>> watchTailors({String? location}) {
    Query<Map<String, dynamic>> query = db.collection('tailors').where('isActive', isEqualTo: true);
    if (location != null && location.isNotEmpty) query = query.where('location', isEqualTo: location);
    return query.snapshots().map((snapshot) => snapshot.docs.map((doc) =>
      TailorModel.fromMap({...doc.data(), 'id': doc.id})).toList());
  }

  Future<TailorModel?> getTailor(String id) async {
    final doc = await db.collection('tailors').doc(id).get();
    return doc.data() == null ? null : TailorModel.fromMap({...doc.data()!, 'id': doc.id});
  }
}
