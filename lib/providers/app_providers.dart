import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/style_model.dart';
import '../models/user_model.dart';
import '../repositories/user_repository.dart';
import '../repositories/style_repository.dart';
import '../repositories/tailor_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/review_repository.dart';
import '../repositories/saved_look_repository.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);
final userRepositoryProvider = Provider((ref) => UserRepository(ref.watch(firestoreProvider)));
final styleRepositoryProvider = Provider((ref) => StyleRepository(ref.watch(firestoreProvider)));
final tailorRepositoryProvider = Provider((ref) => TailorRepository(ref.watch(firestoreProvider)));
final orderRepositoryProvider = Provider((ref) => OrderRepository(ref.watch(firestoreProvider)));
final reviewRepositoryProvider = Provider((ref) => ReviewRepository(ref.watch(firestoreProvider)));
final savedLookRepositoryProvider = Provider((ref) => SavedLookRepository(ref.watch(firestoreProvider)));

final authStateProvider = StreamProvider<User?>((ref) =>
  ref.watch(firebaseAuthProvider).authStateChanges());

final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final auth = ref.watch(authStateProvider).valueOrNull;
  if (auth == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchUser(auth.uid);
});

final stylesProvider = StreamProvider<List<StyleModel>>((ref) =>
  ref.watch(styleRepositoryProvider).watchStyles());

/// Public tailor-made pieces appear alongside curated FitCheck styles.
final tailorProductsProvider = StreamProvider<List<StyleModel>>((ref) =>
  ref.watch(firestoreProvider).collection('tailor_products')
    .where('isActive', isEqualTo: true)
    .snapshots()
    .map((snapshot) => snapshot.docs.map((doc) {
      final data = doc.data();
      return StyleModel.fromMap({
        ...data,
        'id': doc.id,
        'startingPrice': data['price'] ?? 0,
        'isTrending': false,
        'sizeLabel': data['sizeLabel'] ?? '',
        'unit': data['unit'] ?? 'cm',
        'sizeMeasurements': data['sizeMeasurements'] ?? const <String, dynamic>{},
      });
    }).toList()));
