import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart';

class OrderRepository {
  OrderRepository(this.db);
  final FirebaseFirestore db;

  // Production order creation/payment updates belong in a trusted Cloud Function.
  // These client methods intentionally only read orders.
  Stream<List<OrderModel>> watchCustomerOrders(String customerId) => db.collection('orders')
    .where('customerId', isEqualTo: customerId)
    .snapshots()
    .map((snapshot) => snapshot.docs.map((doc) =>
      OrderModel.fromMap({...doc.data(), 'id': doc.id})).toList());

  Future<OrderModel?> getOrder(String id) async {
    final doc = await db.collection('orders').doc(id).get();
    return doc.data() == null ? null : OrderModel.fromMap({...doc.data()!, 'id': doc.id});
  }
}
