import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      await FirebaseFunctions.instance.httpsCallable('submitTailorVerification').call({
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
      await FirebaseAuth.instance.signOut();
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
      await FirebaseFunctions.instance.httpsCallable('deleteMyAccount').call();
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your FitCheck account deletion has been processed.')),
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
                  color: const Color(0xFF21152A),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('FITCHECK ACCOUNT', style: TextStyle(color: Color(0xFFE6D5B7), fontSize: 9, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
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
              const Text('Privacy & account control', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text(
                'Your measurements and body-reference photos remain private unless you explicitly choose to share them for a fitting. Account deletion removes personal profile data and private uploads; order audit records are retained in anonymised form.',
                style: TextStyle(fontSize: 12, height: 1.55, color: Color(0xFF77717A)),
              ),
              const SizedBox(height: 24),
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
    leading: Icon(icon, color: const Color(0xFF68436F)),
    title: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF77717A))),
    subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
    trailing: onTap == null ? null : const Icon(Icons.edit_outlined, size: 17),
    onTap: onTap,
  );
}
