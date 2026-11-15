import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/measurements_model.dart';

class UserRepository {
  UserRepository(this.db);
  final FirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> get _users => db.collection('users');

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    final data = doc.data();
    return data == null ? null : UserModel.fromMap(data);
  }

  Stream<UserModel?> watchUser(String uid) => _users.doc(uid).snapshots().map(
    (doc) => doc.data() == null ? null : UserModel.fromMap(doc.data()!),
  );

  Future<void> saveUser(UserModel user) => _users.doc(user.uid).set(
    user.toMap()..['updatedAt'] = DateTime.now().toUtc().toIso8601String(),
    SetOptions(merge: true),
  );

  Future<void> saveMeasurements(MeasurementsModel value) async {
    await _users.doc(value.userId).collection('measurements').doc(value.id).set(value.toMap());
  }

  Future<MeasurementsModel?> getLatestMeasurements(String uid) async {
    final result = await _users.doc(uid).collection('measurements')
      .orderBy('createdAt', descending: true).limit(1).get();
    if (result.docs.isEmpty) return null;
    return MeasurementsModel.fromMap({...result.docs.first.data(), 'id': result.docs.first.id});
  }
}
