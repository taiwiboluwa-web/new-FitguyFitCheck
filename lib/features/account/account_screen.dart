import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/notification_service.dart';
import '../../services/better_auth_service.dart';
import '../fitcheck/measurement_profile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../models/user_model.dart';
import '../../providers/app_providers.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _busy = false;

  Future<void> _editName(UserModel profile) async {
    final controller = TextEditingController(text: profile.fullName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Full name',
            hintText: 'Enter your name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(userRepositoryProvider).saveUser(UserModel(
        uid: profile.uid,
        phoneNumber: profile.phoneNumber,
        role: profile.role,
        fullName: name,
        photoUrl: profile.photoUrl,
        createdAt: profile.createdAt,
        updatedAt: DateTime.now(),
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your profile has been updated.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('We could not update your profile. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyForVerification() async {
    final business = TextEditingController();
    final phone = TextEditingController(text: FirebaseAuth.instance.currentUser?.phoneNumber ?? '');
    final location = TextEditingController();
    final specialties = TextEditingController();
    final details = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Designer verification'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: business, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Business / studio name')),
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Contact phone')),
              TextField(controller: location, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Studio location')),
              TextField(controller: specialties, maxLines: 2, decoration: const InputDecoration(labelText: 'Specialties', hintText: 'Ankara, bridal, corporate')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, [business.text.trim(), phone.text.trim(), location.text.trim(), specialties.text.trim()]),
            child: const Text('Submit for review'),
          ),
        ],
      ),
    );
    final values = details;
    business.dispose();
    phone.dispose();
    location.dispose();
    specialties.dispose();
    if (values == null || !mounted) return;
    if (values.any((value) => value.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Complete all verification fields before submitting.')));
      return;
    }
    final tags = values[3].split(',').map((item) => item.trim()).where((item) => item.isNotEmpty).take(12).toList();
    if (tags.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one design specialty.')));
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable('submitTailorVerification').call({
        'businessName': values[0],
        'contactPhone': values[1],
        'location': values[2],
        'specialties': tags,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your designer application is submitted and awaiting review.')));
      }
    } on FirebaseFunctionsException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message ?? 'Verification could not be submitted.')));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification could not be submitted. Please retry.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await BetterAuthService.instance.signOut();
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAccount() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete your FitCheck account?'),
        content: const Text(
          'This permanently deletes your profile, measurements, body-scan photos, sketches, client records and designer catalogue. Financial order records are retained with your identity anonymised. You must have signed in again within the last five minutes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep my account'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable('deleteMyAccount').call();
      await BetterAuthService.instance.deleteAccount();
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your FitCheck account deletion has been processed.')),
        );
      }
    } on BetterAuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Your FitCheck data was deleted, but Better Auth credential cleanup needs support: ${error.message}')),
        );
      }
    } on FirebaseFunctionsException catch (error) {
      if (mounted) {
        final message = error.code == 'failed-precondition'
            ? 'For security, sign out and sign in again, then retry account deletion.'
            : (error.message ?? 'Account deletion could not be completed. Please contact FitCheck support.');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account deletion could not be completed. Please retry or contact support.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Your account')),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Your profile could not be loaded. Check your connection and retry.')),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Your account profile is not available.'));
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppConstants.surface,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('FITCHECK ACCOUNT', style: TextStyle(color: Color(0xFFD9B86C), fontSize: 9, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    Text(user.fullName?.isNotEmpty == true ? user.fullName! : 'Welcome to FitCheck', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 5),
                    Text(user.role == 'tailor' ? 'Tailor / Fashion designer' : 'Customer', style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _AccountRow(label: 'Full name', value: user.fullName?.isNotEmpty == true ? user.fullName! : 'Not added', icon: Icons.person_outline, onTap: _busy ? null : () => _editName(user)),
              _AccountRow(label: 'Phone number', value: user.phoneNumber.isEmpty ? 'Not available' : user.phoneNumber, icon: Icons.phone_outlined),
              _AccountRow(label: 'Account type', value: user.role == 'tailor' ? 'Tailor and customer access' : 'Customer', icon: Icons.badge_outlined),
              if (user.role == 'tailor') ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _applyForVerification,
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('Apply for designer verification'),
                ),
              ],
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _busy ? null : () async {
                  setState(() => _busy = true);
                  try {
                    final enabled = await NotificationService.enableForCurrentUser();
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(enabled ? 'FitCheck notifications are enabled on this device.' : 'Notification permission was not granted.')),
                    );
                  } catch (_) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Notifications could not be enabled. Check device permissions and Firebase messaging setup.')),
                    );
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Enable booking notifications'),
              ),
              const SizedBox(height: 18),
              const Text('Privacy & account control', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text(
                'Your measurements and body-reference photos remain private unless you explicitly choose to share them for a fitting. Account deletion removes personal profile data and private uploads; order audit records are retained in anonymised form.',
                style: TextStyle(fontSize: 12, height: 1.55, color: Color(0xFFB8AABD)),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MeasurementProfileScreen()),
                ),
                icon: const Icon(Icons.straighten_rounded),
                label: const Text('My measurement profile'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('My bookings and orders'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign out'),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: _busy ? null : _deleteAccount,
                style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('Delete my account and personal data'),
              ),
              if (_busy) const Padding(
                padding: EdgeInsets.only(top: 14),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.label, required this.value, required this.icon, this.onTap});
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: const Color(0xFF754A91)),
    title: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFFB8AABD))),
    subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
    trailing: onTap == null ? null : const Icon(Icons.edit_outlined, size: 17),
    onTap: onTap,
  );
}

class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen> {
  bool _customerView = false;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Bookings & orders')),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Your account could not be loaded.')),
        data: (user) {
          if (user == null) return const Center(child: Text('Sign in to view your bookings.'));
          final hasTailorAccess = user.role == 'tailor';
          final isTailorView = hasTailorAccess && !_customerView;
          final stream = FirebaseFirestore.instance.collection('orders')
              .where(isTailorView ? 'tailorId' : 'customerId', isEqualTo: user.uid)
              .snapshots();
          return Column(children: [
            if (hasTailorAccess)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'tailor', label: Text('Studio requests'), icon: Icon(Icons.design_services_outlined)),
                    ButtonSegment(value: 'customer', label: Text('My orders'), icon: Icon(Icons.shopping_bag_outlined)),
                  ],
                  selected: {_customerView ? 'customer' : 'tailor'},
                  onSelectionChanged: (selection) => setState(() => _customerView = selection.first == 'customer'),
                ),
              ),
            Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('Bookings could not be loaded. Check your connection.'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = [...snapshot.data!.docs]
                  ..sort((a, b) {
                    final aDate = a.data()['createdAt'];
                    final bDate = b.data()['createdAt'];
                    final aTime = aDate is Timestamp ? aDate.millisecondsSinceEpoch : 0;
                    final bTime = bDate is Timestamp ? bDate.millisecondsSinceEpoch : 0;
                    return bTime.compareTo(aTime);
                  });
                if (docs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 38, color: Color(0xFF754A91)),
                          const SizedBox(height: 12),
                          Text(isTailorView ? 'No booking requests yet' : 'Your next great fit starts here', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                          const SizedBox(height: 6),
                          Text(isTailorView ? 'New customer requests will appear here.' : 'When you request an appointment, its status will appear here.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB8AABD))),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _BookingCard(order: docs[index], isTailor: isTailorView),
                );
              },
            )),
          ]);
        },
      ),
    );
  }
}

class _BookingCard extends StatefulWidget {
  const _BookingCard({required this.order, required this.isTailor});
  final QueryDocumentSnapshot<Map<String, dynamic>> order;
  final bool isTailor;

  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  bool _busy = false;

  String _money(dynamic value) => NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0)
      .format(value is num ? value : 0);

  Future<void> _call(String name, Map<String, dynamic> data) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable(name).call(data);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking updated successfully.')));
    } on FirebaseFunctionsException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message ?? 'This action could not be completed.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Connection issue. Please retry.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _accept() async {
    final amount = TextEditingController(text: (widget.order.data()['tailoringPrice'] ?? widget.order.data()['totalPrice'] ?? '').toString());
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm tailoring price'),
        content: TextField(
          controller: amount,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Final price (NGN)', prefixText: '₦ '),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, int.tryParse(amount.text.trim())), child: const Text('Accept & set price')),
        ],
      ),
    );
    amount.dispose();
    if (value == null || value < 1000) {
      if (mounted && value != null) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid final price of at least ₦1,000.')));
      return;
    }
    await _call('respondToBooking', {'orderId': widget.order.id, 'decision': 'accepted', 'finalPrice': value});
  }

  Future<void> _pay() async {
    final email = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Payment receipt email'),
        content: TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email address', hintText: 'you@example.com'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, email.text.trim()), child: const Text('Continue to Paystack')),
        ],
      ),
    );
    email.dispose();
    if (value == null || value.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable('initializeBookingPayment').call({
        'orderId': widget.order.id,
        'email': value,
      });
      final url = Uri.tryParse(result.data['authorizationUrl'] as String? ?? '');
      if (url == null || !await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not open Paystack checkout.');
      }
    } on FirebaseFunctionsException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message ?? 'Payment could not be started.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open secure checkout. Please retry.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _dispute() async {
    final description = TextEditingController();
    final category = TextEditingController(text: 'Order quality');
    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Open a booking dispute'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: category, decoration: const InputDecoration(labelText: 'Issue category')),
            TextField(controller: description, maxLines: 4, decoration: const InputDecoration(labelText: 'Describe the issue')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, [category.text.trim(), description.text.trim()]), child: const Text('Submit dispute')),
        ],
      ),
    );
    category.dispose();
    description.dispose();
    if (result == null || result.any((v) => v.isEmpty)) return;
    await _call('openOrderDispute', {'orderId': widget.order.id, 'category': result[0], 'description': result[1]});
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.order.data();
    final status = data['status']?.toString() ?? 'unknown';
    final payment = data['paymentStatus']?.toString() ?? 'unpaid';
    final date = DateTime.tryParse(data['appointmentDate']?.toString() ?? '');
    final statusLabel = status.replaceAll('_', ' ');
    final isTailor = widget.isTailor;
    final canRespond = isTailor && status == 'awaiting_tailor_confirmation';
    final canReviewCancellation = isTailor && status == 'cancellation_requested';
    final canCancel = !isTailor && ['awaiting_tailor_confirmation', 'accepted'].contains(status);
    final canPay = !isTailor && status == 'accepted' && payment != 'paid';
    final canStartWork = isTailor && status == 'accepted' && payment == 'paid';
    final canMarkReady = isTailor && status == 'in_progress';
    final canConfirmComplete = !isTailor && status == 'ready_for_collection';
    final canDispute = payment == 'paid' && status != 'disputed' && status != 'refunded';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF403249)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(isTailor ? 'Customer booking' : 'Tailoring appointment', style: const TextStyle(fontWeight: FontWeight.w900))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF33253D), borderRadius: BorderRadius.circular(20)),
                child: Text(statusLabel.toUpperCase(), style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Color(0xFF754A91))),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(date == null ? 'Appointment date pending' : DateFormat('EEE, d MMM yyyy · h:mm a').format(date.toLocal()), style: const TextStyle(fontSize: 12, color: Color(0xFFB8AABD))),
          const SizedBox(height: 5),
          Text('Total estimate: ${_money(data['totalPrice'])}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
          Text('Amount due: ${_money(data['depositAmount'])} · Payment: ${payment.replaceAll('_', ' ')}', style: const TextStyle(fontSize: 11, color: Color(0xFFB8AABD))),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
          if (canRespond) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _call('respondToBooking', {'orderId': widget.order.id, 'decision': 'declined'}), child: const Text('Decline'))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton(onPressed: _busy ? null : _accept, child: const Text('Accept & set price'))),
            ]),
          ],
          if (canReviewCancellation) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _call('reviewCancellationRequest', {'orderId': widget.order.id, 'decision': 'declined'}), child: const Text('Keep booking'))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton(onPressed: _busy ? null : () => _call('reviewCancellationRequest', {'orderId': widget.order.id, 'decision': 'approved'}), child: const Text('Approve cancellation'))),
            ]),
          ],
          if (canPay) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _pay, child: const Text('Pay accepted booking amount securely'))),
          ],
          if (canStartWork) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : () => _call('updateOrderProgress', {'orderId': widget.order.id, 'status': 'in_progress'}), child: const Text('Start tailoring work'))),
          ],
          if (canMarkReady) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : () => _call('updateOrderProgress', {'orderId': widget.order.id, 'status': 'ready_for_collection'}), child: const Text('Mark ready for collection'))),
          ],
          if (canConfirmComplete) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : () => _call('confirmOrderCompletion', {'orderId': widget.order.id}), child: const Text('Confirm order received'))),
          ],
          if (canCancel) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : () => _call('requestBookingCancellation', {'orderId': widget.order.id}), child: const Text('Request cancellation'))),
          ],
          if (canDispute) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : _dispute, child: const Text('Report an issue'))),
          ],
          if (payment == 'refunded') const Padding(padding: EdgeInsets.only(top: 8), child: Text('Refund processed', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }
}
