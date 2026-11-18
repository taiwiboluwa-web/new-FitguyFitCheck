import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../models/user_model.dart';
import '../../providers/app_providers.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});
  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final _phone = TextEditingController(text: '+234');
  final _otp = TextEditingController();
  String? _verificationId;
  int? _resendToken;
  ConfirmationResult? _webConfirmationResult;
  bool _otpSent = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  String _message(FirebaseAuthException e) => switch (e.code) {
    'invalid-phone-number' => 'Enter a valid international phone number.',
    'too-many-requests' => 'Too many attempts. Try again later.',
    'quota-exceeded' => 'SMS quota exceeded. Try again later.',
    'invalid-verification-code' => 'The verification code is incorrect.',
    'session-expired' => 'The code expired. Request another code.',
    'network-request-failed' => 'Check your internet connection.',
    _ => e.message ?? 'Authentication failed. Please try again.',
  };

  Future<void> _sendOtp({bool resend = false}) async {
    final phone = _phone.text.trim();
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      setState(() => _error = 'Use international format, e.g. +2348012345678.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      if (kIsWeb) {
        final confirmation = await ref.read(firebaseAuthProvider).signInWithPhoneNumber(phone);
        if (!mounted) return;
        setState(() {
          _webConfirmationResult = confirmation;
          _otpSent = true;
          _loading = false;
        });
        return;
      }
      await ref.read(firebaseAuthProvider).verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        forceResendingToken: resend ? _resendToken : null,
        verificationCompleted: (credential) async {
          try {
            await ref.read(firebaseAuthProvider).signInWithCredential(credential);
            if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
          } on FirebaseAuthException catch (e) {
            if (mounted) setState(() { _loading = false; _error = _message(e); });
          }
        },
        verificationFailed: (e) {
          if (mounted) setState(() { _loading = false; _error = _message(e); });
        },
        codeSent: (id, token) {
          if (!mounted) return;
          setState(() { _verificationId = id; _resendToken = token; _otpSent = true; _loading = false; });
        },
        codeAutoRetrievalTimeout: (id) => _verificationId = id,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() { _loading = false; _error = _message(e); });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not send the code. Please retry.'; });
    }
  }

  Future<void> _verify() async {
    if ((kIsWeb ? _webConfirmationResult == null : _verificationId == null) || _otp.text.trim().length != 6) {
      setState(() => _error = 'Enter the six-digit code.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      if (kIsWeb) {
        final confirmation = _webConfirmationResult;
        if (confirmation == null) {
          setState(() { _loading = false; _error = 'Request a new verification code and try again.'; });
          return;
        }
        await confirmation.confirm(_otp.text.trim());
      } else {
        final credential = PhoneAuthProvider.credential(
          verificationId: _verificationId!, smsCode: _otp.text.trim(),
        );
        await ref.read(firebaseAuthProvider).signInWithCredential(credential);
      }
      if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
      // AuthGate observes authStateChanges and routes to the final account-type step or home.
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() { _loading = false; _error = _message(e); });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Verification failed. Please retry.'; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 28),
        Container(
          width: 62, height: 62,
          decoration: BoxDecoration(color: AppConstants.primaryText, borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.checkroom_rounded, color: AppConstants.gold, size: 32),
        ),
        const SizedBox(height: 34),
        const Text('FITCHECK', style: TextStyle(letterSpacing: 4, fontWeight: FontWeight.w900, color: AppConstants.gold)),
        const SizedBox(height: 12),
        const Text('Your style.\nYour perfect fit.', style: TextStyle(fontSize: 34, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(_otpSent ? 'Enter the verification code sent to your phone.' : 'Discover Abuja tailors and bring your favourite styles to life.',
          style: const TextStyle(color: AppConstants.muted, height: 1.6)),
        const SizedBox(height: 32),
        Text(_otpSent ? 'Verification code' : 'Phone number', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        TextField(
          controller: _otpSent ? _otp : _phone,
          keyboardType: TextInputType.phone,
          textAlign: _otpSent ? TextAlign.center : TextAlign.start,
          maxLength: _otpSent ? 6 : 16,
          inputFormatters: [FilteringTextInputFormatter.allow(_otpSent ? RegExp(r'[0-9]') : RegExp(r'[0-9+]'))],
          style: _otpSent ? const TextStyle(fontSize: 25, letterSpacing: 12, fontWeight: FontWeight.bold) : null,
          decoration: InputDecoration(
            hintText: _otpSent ? '000000' : '+2348012345678',
            prefixIcon: _otpSent ? null : const Icon(Icons.phone_android),
            counterText: '',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
        ],
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _loading ? null : (_otpSent ? _verify : _sendOtp),
          child: _loading
            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(_otpSent ? 'Verify & Continue' : 'Send OTP'),
        ),
        if (_otpSent) ...[
          Center(child: TextButton(onPressed: _loading ? null : () => _sendOtp(resend: true), child: const Text('Resend code'))),
          Center(child: TextButton(onPressed: _loading ? null : () => setState(() {
            _otpSent = false; _verificationId = null; _webConfirmationResult = null; _otp.clear(); _error = null;
          }), child: const Text('Change phone number'))),
        ],
        const SizedBox(height: 28),
        const Text('By continuing, you agree to our Terms of Service and Privacy Policy.',
          textAlign: TextAlign.center, style: TextStyle(color: AppConstants.muted, fontSize: 11, height: 1.5)),
      ]),
    ))),
  );
}

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});
  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  String? _role;
  bool _loading = false;
  final _supplierBusiness = TextEditingController();
  final _supplierPhone = TextEditingController();
  final _supplierLocation = TextEditingController();
  final Set<String> _supplierCategories = {};

  @override
  void dispose() {
    _supplierBusiness.dispose();
    _supplierPhone.dispose();
    _supplierLocation.dispose();
    super.dispose();
  }

  Future<void> _saveRole() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null || _role == null) return;
    if (_role == 'supplier') {
      if (_supplierBusiness.text.trim().isEmpty || _supplierPhone.text.trim().isEmpty ||
          _supplierLocation.text.trim().isEmpty || _supplierCategories.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Complete the supplier business details and choose at least one category.')));
        return;
      }
    }
    setState(() => _loading = true);
    try {
      if (_role == 'supplier') {
        await FirebaseFunctions.instanceFor(region: 'africa-south1')
            .httpsCallable('submitSupplierApplication').call(<String, dynamic>{
          'businessName': _supplierBusiness.text.trim(),
          'contactPhone': _supplierPhone.text.trim(),
          'location': _supplierLocation.text.trim(),
          'categories': _supplierCategories.toList(),
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supplier application submitted. You can shop while FitCheck reviews your business details.')));
        }
      } else {
        final now = DateTime.now();
        await ref.read(userRepositoryProvider).saveUser(UserModel(
          uid: user.uid,
          phoneNumber: user.phoneNumber ?? '',
          role: _role!,
          fullName: user.displayName,
          photoUrl: user.photoURL,
          createdAt: now,
          updatedAt: now,
        ));
      }
      // AuthGate reacts to the Firestore profile stream.
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your account. Please retry.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false),
    body: ListView(
      padding: const EdgeInsets.all(25),
      children: [
        const SizedBox(height: 25),
        const Text('One last step: your FitCheck experience', style: TextStyle(fontSize: 27, height: 1.12, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        const Text('Choose how you will use FitCheck. This determines which tools and workspace you see after signup.', style: TextStyle(color: AppConstants.muted, height: 1.5)),
        const SizedBox(height: 35),
        _roleCard('customer', 'I’m here to find my fit', 'Discover designers, build your digital twin, try outfits and book tailoring services.', Icons.shopping_bag_outlined),
        const SizedBox(height: 18),
        _roleCard('tailor', 'I’m a tailor / fashion designer', 'Get every customer feature plus your own Fashion Studio to manage designs, clients and bookings.', Icons.content_cut_rounded),
        const SizedBox(height: 18),
        _roleCard('supplier', 'I supply tailoring materials', 'Sell fabrics, sewing machines, threads, mannequins and accessories to designers across FitCheck.', Icons.inventory_2_outlined),
        if (_role == 'supplier') ...[
          const SizedBox(height: 18),
          TextField(controller: _supplierBusiness, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Business name')),
          const SizedBox(height: 10),
          TextField(controller: _supplierPhone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'Business phone', hintText: user.phoneNumber ?? '+234…')),
          const SizedBox(height: 10),
          TextField(controller: _supplierLocation, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Business location', hintText: 'City / state')),
          const SizedBox(height: 12),
          const Text('What do you supply?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(spacing: 7, runSpacing: 7, children: ['Fabrics', 'Sewing Machines', 'Threads & Needles', 'Mannequins', 'Accessories'].map((category) => FilterChip(
            label: Text(category),
            selected: _supplierCategories.contains(category),
            onSelected: (selected) => setState(() {
              if (selected) { _supplierCategories.add(category); } else { _supplierCategories.remove(category); }
            }),
          )).toList()),
          const SizedBox(height: 8),
          const Text('Supplier publishing is enabled only after FitCheck verifies your application.', style: TextStyle(fontSize: 10, color: AppConstants.muted)),
        ],
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: _loading || _role == null ? null : _saveRole,
          child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Continue'),
        ),
        const SizedBox(height: 20),
      ],
    ),
  );

  Widget _roleCard(String role, String title, String subtitle, IconData icon) {
    final selected = _role == role;
    return InkWell(
      onTap: () => setState(() => _role = role),
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: selected ? AppConstants.blush : AppConstants.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppConstants.gold : const Color(0xFF403249), width: selected ? 2 : 1),
        ),
        child: Row(children: [
          Icon(icon, size: 30),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(color: AppConstants.muted, fontSize: 12)),
          ])),
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: AppConstants.gold),
        ]),
      ),
    );
  }
}
