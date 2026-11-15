import 'package:cloud_firestore/cloud_firestore.dart';

class SavedLookRepository {
  SavedLookRepository(this.db);
  final FirebaseFirestore db;

  Future<String> saveLook({
    required String userId,
    required String styleId,
    required String bodyShape,
    required int skinTone,
    required String fabric,
    required String color,
    required String avatarImage,
    required String garmentImage,
  }) async {
    final doc = await db.collection('saved_looks').add({
      'userId': userId, 'styleId': styleId, 'bodyShape': bodyShape,
      'skinTone': skinTone, 'fabric': fabric, 'color': color,
      'avatarImage': avatarImage, 'garmentImage': garmentImage,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }
}
