import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../providers/app_providers.dart';

class TailorWorkspaceScreen extends ConsumerWidget {
  const TailorWorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(firebaseAuthProvider).currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Sign in to open your studio.')));
    }
    final db = ref.watch(firestoreProvider);
    final requests = db.collection('booking_requests').where('tailorId', isEqualTo: uid).snapshots();
    final orders = db.collection('orders').where('tailorId', isEqualTo: uid).snapshots();

    return Scaffold(
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(color: AppConstants.primaryText, borderRadius: BorderRadius.circular(16)),
                      child: const Icon(Icons.content_cut_rounded, color: AppConstants.gold),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('FITCHECK / STUDIO', style: TextStyle(color: AppConstants.muted, fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
                      SizedBox(height: 4),
                      Text('Your workspace', style: TextStyle(color: AppConstants.primaryText, fontSize: 22, fontWeight: FontWeight.w900)),
                    ])),
                  ]),
                  const SizedBox(height: 25),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppConstants.primaryText, borderRadius: BorderRadius.circular(24)),
                    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('MAKE GREAT WORK. BUILD YOUR NAME.', style: TextStyle(color: AppConstants.gold, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
                      SizedBox(height: 10),
                      Text('Every fitting starts with a good conversation.', style: TextStyle(color: Colors.white, fontSize: 21, height: 1.2, fontWeight: FontWeight.w900)),
                      SizedBox(height: 8),
                      Text('Manage customer requests and keep every order moving from brief to final fitting.', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5)),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  const Text('STUDIO OVERVIEW', style: TextStyle(color: AppConstants.muted, fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: requests,
                    builder: (context, requestSnapshot) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: orders,
                      builder: (context, orderSnapshot) => Row(children: [
                        Expanded(child: _MetricTile(label: 'New requests', value: requestSnapshot.hasError ? '—' : requestSnapshot.hasData ? '${requestSnapshot.data!.docs.length}' : '…', icon: Icons.mark_email_unread_outlined)),
                        const SizedBox(width: 10),
                        Expanded(child: _MetricTile(label: 'Orders', value: orderSnapshot.hasError ? '—' : orderSnapshot.hasData ? '${orderSnapshot.data!.docs.length}' : '…', icon: Icons.checkroom_outlined)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 27),
                  const Text('Booking requests', style: TextStyle(color: AppConstants.primaryText, fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: requests,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return const _Notice(title: 'Requests are unavailable', body: 'Check your studio access and try again.');
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                      final docs = snapshot.data!.docs;
                      if (docs.isEmpty) return const _Notice(title: 'Your inbox is clear', body: 'New customer booking requests will appear here.');
                      return Column(children: docs.map((doc) => _RecordTile(data: doc.data(), icon: Icons.event_note_rounded)).toList());
                    },
                  ),
                  const SizedBox(height: 26),
                  const Text('ORDER PIPELINE', style: TextStyle(color: AppConstants.muted, fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: orders,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return const _Notice(title: 'Orders are unavailable', body: 'Your order access could not be loaded.');
                      if (!snapshot.hasData) return const LinearProgressIndicator();
                      if (snapshot.data!.docs.isEmpty) return const _Notice(title: 'No active orders yet', body: 'Accepted customer bookings will become orders here.');
                      return Column(children: snapshot.data!.docs.map((doc) => _RecordTile(data: doc.data(), icon: Icons.checkroom_outlined)).toList());
                    },
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value, required this.icon});
  final String label, value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEAE3DC))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: AppConstants.primary, size: 19),
      const SizedBox(height: 13),
      Text(value, style: const TextStyle(color: AppConstants.primaryText, fontSize: 25, fontWeight: FontWeight.w900)),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: AppConstants.muted, fontSize: 11, fontWeight: FontWeight.w700)),
    ]),
  );
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.data, required this.icon});
  final Map<String, dynamic> data;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFEAE3DC))),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      leading: CircleAvatar(backgroundColor: const Color(0xFFECE3EA), child: Icon(icon, color: AppConstants.primary)),
      title: Text('${data['styleId'] ?? 'Custom request'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppConstants.primaryText, fontWeight: FontWeight.w800, fontSize: 13)),
      subtitle: Text('Customer • ${data['customerId'] ?? 'Pending'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppConstants.muted, fontSize: 10)),
      trailing: Text('${data['status'] ?? 'submitted'}'.replaceAll('_', ' '), style: const TextStyle(color: AppConstants.primary, fontSize: 10, fontWeight: FontWeight.w900)),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.body});
  final String title, body;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEAE3DC))),
    child: Column(children: [
      const Icon(Icons.inbox_outlined, color: AppConstants.primary, size: 27),
      const SizedBox(height: 9),
      Text(title, style: const TextStyle(color: AppConstants.primaryText, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5),
      Text(body, textAlign: TextAlign.center, style: const TextStyle(color: AppConstants.muted, fontSize: 11, height: 1.5)),
    ]),
  );
}
