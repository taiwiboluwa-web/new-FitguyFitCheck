import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';

class MarketplaceSellerOrdersSection extends StatelessWidget {
  const MarketplaceSellerOrdersSection({super.key, required this.sellerUid});
  final String sellerUid;

  String _money(Object? value) => NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0).format((value as num?)?.round() ?? 0);

  Future<void> _advance(BuildContext context, String orderId, String nextStatus) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'africa-south1')
          .httpsCallable('updateMarketplaceOrderStatus')
          .call(<String, dynamic>{'orderId': orderId, 'nextStatus': nextStatus});
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(nextStatus == 'delivered' ? 'Order marked as delivered.' : 'Production marked as started.')));
    } on FirebaseFunctionsException catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message ?? 'Order status could not be updated.')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order status could not be updated.')));
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('MARKETPLACE ORDERS', style: TextStyle(fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
    const SizedBox(height: 10),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').where('sellerId', isEqualTo: sellerUid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Marketplace orders could not be loaded.', style: TextStyle(fontSize: 11, color: AppConstants.muted));
        if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
        final docs = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final at = a.data()['createdAt'];
            final bt = b.data()['createdAt'];
            final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
            final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
            return bm.compareTo(am);
          });
        if (docs.isEmpty) return const Text('New marketplace orders will appear here.', style: TextStyle(fontSize: 11, color: AppConstants.muted));
        return Column(children: docs.map((doc) {
          final data = doc.data();
          final status = data['paymentStatus'] as String? ?? 'pending';
          final next = status == 'paid' ? 'in_progress' : status == 'in_progress' ? 'delivered' : null;
          final itemType = data['itemType'] == 'asset' ? 'SUPPLY' : 'CUSTOM OUTFIT';
          return Container(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppConstants.border)),
            child: Row(children: [
              Container(width: 37, height: 37, decoration: BoxDecoration(color: AppConstants.blush, borderRadius: BorderRadius.circular(11)), child: Icon(data['itemType'] == 'asset' ? Icons.inventory_2_outlined : Icons.checkroom_outlined, color: AppConstants.primary, size: 19)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(data['itemTitle'] as String? ?? 'Marketplace order', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
                const SizedBox(height: 3),
                Text(itemType + ' · Qty ' + (data['quantity'] ?? 1).toString(), style: const TextStyle(fontSize: 9, color: AppConstants.muted)),
                const SizedBox(height: 3),
                Text(_money(data['depositAmountNGN']) + ' paid · ' + status.replaceAll('_', ' ').toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppConstants.primary)),
              ])),
              if (next != null) PopupMenuButton<String>(
                tooltip: 'Update order',
                onSelected: (value) => _advance(context, doc.id, value),
                itemBuilder: (_) => [
                  PopupMenuItem(value: next, child: Text(next == 'in_progress' ? 'Mark in production' : 'Mark delivered')),
                ],
                child: const Padding(padding: EdgeInsets.all(7), child: Icon(Icons.more_vert_rounded)),
              ),
            ]),
          );
        }).toList());
      },
    ),
  ]);
}
