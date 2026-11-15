import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/style_model.dart';

class StyleRepository {
  StyleRepository(this.db);
  final FirebaseFirestore db;

  Stream<List<StyleModel>> watchStyles() => db.collection('styles')
    .where('isActive', isEqualTo: true)
    .snapshots()
    .map((snapshot) => snapshot.docs.map((doc) =>
      StyleModel.fromMap({...doc.data(), 'id': doc.id})).toList());

  Future<StyleModel?> getStyle(String id) async {
    final doc = await db.collection('styles').doc(id).get();
    return doc.data() == null ? null : StyleModel.fromMap({...doc.data()!, 'id': doc.id});
  }

  Future<void> createStyle(StyleModel style) =>
    db.collection('styles').doc(style.id).set(style.toMap());
}
