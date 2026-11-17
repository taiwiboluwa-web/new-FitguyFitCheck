import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../models/tailor_model.dart';
import '../../providers/app_providers.dart';
import 'booking_request_screen.dart';

class TailorDirectoryScreen extends ConsumerWidget {
  const TailorDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(firestoreProvider)
        .collection('tailors')
        .where('isActive', isEqualTo: true)
        .snapshots();

    return Scaffold(
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snapshot) {
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const Text('THE FITCHECK DIRECTORY',
                          style: TextStyle(color: AppConstants.gold, fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 10),
                      const Text('Meet your maker.',
                          style: TextStyle(color: AppConstants.primaryText, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1)),
                      const SizedBox(height: 8),
                      const Text('Discover approved designers and tailors who can bring your ideas to life.',
                          style: TextStyle(color: AppConstants.muted, fontSize: 13, height: 1.5)),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(color: AppConstants.primaryText, borderRadius: BorderRadius.circular(22)),
                        child: const Row(children: [
                          Icon(Icons.verified_user_outlined, color: AppConstants.gold, size: 22),
                          SizedBox(width: 12),
                          Expanded(child: Text('Every maker shown here has an approved FitCheck profile.',
                              style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4, fontWeight: FontWeight.w700))),
                        ]),
                      ),
                      const SizedBox(height: 24),
                      if (snapshot.hasError)
                        const _DirectoryNotice(title: 'We could not load the directory', body: 'Please check your connection and try again.')
                      else if (!snapshot.hasData)
                        const Padding(padding: EdgeInsets.all(35), child: Center(child: CircularProgressIndicator()))
                      else ...[
                        ...snapshot.data!.docs
                            .where((doc) => doc.data()['isVerified'] == true)
                            .map((doc) => _MakerCard(
                                  maker: TailorModel.fromMap({...doc.data(), 'id': doc.id}),
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => BookingRequestScreen(
                                      tailor: TailorModel.fromMap({...doc.data(), 'id': doc.id}),
                                    ),
                                  )),
                                )),
                        if (snapshot.data!.docs.where((doc) => doc.data()['isVerified'] == true).isEmpty)
                          const _DirectoryNotice(title: 'The directory is growing', body: 'Approved makers will appear here as they complete verification.'),
                      ],
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MakerCard extends StatelessWidget {
  const _MakerCard({required this.maker, required this.onTap});
  final TailorModel maker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 13),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(21), border: Border.all(color: const Color(0xFFEAE3DC))),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(21),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: maker.photoUrl.isNotEmpty
                ? Image.network(maker.photoUrl, width: 88, height: 104, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _MakerPlaceholder())
                : const _MakerPlaceholder(),
          ),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(maker.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppConstants.primaryText, fontSize: 14, fontWeight: FontWeight.w900))),
              const Icon(Icons.verified_rounded, color: AppConstants.primary, size: 17),
            ]),
            const SizedBox(height: 5),
            Text(maker.location, style: const TextStyle(color: AppConstants.muted, fontSize: 11)),
            const SizedBox(height: 8),
            Text(maker.specialties.take(3).join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppConstants.primaryText, fontSize: 10, height: 1.4)),
            const SizedBox(height: 8),
            Text(maker.priceRange.isEmpty ? 'Request a quote' : maker.priceRange,
                style: const TextStyle(color: AppConstants.primary, fontSize: 11, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('VIEW MAKER  →', style: TextStyle(color: AppConstants.gold, fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
          ])),
        ]),
      ),
    ),
  );
}

class _MakerPlaceholder extends StatelessWidget {
  const _MakerPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    width: 88, height: 104, color: const Color(0xFFECE3EA),
    child: const Icon(Icons.design_services_outlined, color: AppConstants.primary, size: 34),
  );
}

class _DirectoryNotice extends StatelessWidget {
  const _DirectoryNotice({required this.title, required this.body});
  final String title, body;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(19), border: Border.all(color: const Color(0xFFEAE3DC))),
    child: Column(children: [
      const Icon(Icons.storefront_outlined, color: AppConstants.primary, size: 28),
      const SizedBox(height: 10),
      Text(title, style: const TextStyle(color: AppConstants.primaryText, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5),
      Text(body, textAlign: TextAlign.center, style: const TextStyle(color: AppConstants.muted, fontSize: 11, height: 1.5)),
    ]),
  );
}
