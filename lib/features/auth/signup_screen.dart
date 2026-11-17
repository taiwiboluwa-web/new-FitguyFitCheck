import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/constants/app_constants.dart';
import '../fitcheck/fitcheck_screens.dart';
import 'phone_auth_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.demoMode = false});
  final bool demoMode;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _continueWithGoogle() async {
    if (widget.demoMode) {
      _openDemoRoleSelection('Google');
      return;
    }
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      } else {
        final webClientId = const String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
        final iosClientId = const String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
        final googleSignIn = GoogleSignIn(
          serverClientId: webClientId.isEmpty ? null : webClientId,
          clientId: defaultTargetPlatform == TargetPlatform.iOS && iosClientId.isNotEmpty
              ? iosClientId
              : null,
        );
        final googleUser = await googleSignIn.signIn();
        if (googleUser == null) return;
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
      }
      // AuthGate now takes the user to the final account-type step if needed.
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    } catch (_) {
      if (mounted) setState(() => _error = 'Google sign-in could not be completed. Check your connection and provider configuration.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continueWithApple() async {
    if (widget.demoMode) {
      _openDemoRoleSelection('Apple');
      return;
    }
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final provider = AppleAuthProvider()
        ..addScope('email')
        ..addScope('name');
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }
      // AuthGate now takes the user to the final account-type step if needed.
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    } catch (_) {
      if (mounted) setState(() => _error = 'Apple sign-in could not be completed. Check Apple provider setup and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(FirebaseAuthException error) => switch (error.code) {
    'account-exists-with-different-credential' => 'An account already exists with this email. Sign in using its original method, then link your provider.',
    'network-request-failed' => 'You appear to be offline. Check your connection and try again.',
    'operation-not-allowed' => 'This sign-in method has not been enabled for FitCheck yet.',
    'popup-closed-by-user' or 'web-context-cancelled' => 'Sign-in was cancelled.',
    'user-disabled' => 'This account has been disabled. Contact FitCheck support.',
    _ => error.message ?? 'Sign-in failed. Please try again.',
  };

  void _openPhone() {
    if (widget.demoMode) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => const _DemoPhoneSignupScreen(),
      ));
    } else {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => const PhoneAuthScreen(),
      ));
    }
  }

  void _openDemoRoleSelection(String provider) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _DemoRoleSelectionScreen(provider: provider),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(25, 30, 25, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppConstants.primaryText,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.checkroom_rounded, color: AppConstants.gold, size: 27),
                    ),
                    const SizedBox(width: 12),
                    const Text('FITCHECK', style: TextStyle(fontSize: 13, letterSpacing: 3, fontWeight: FontWeight.w900)),
                    const Spacer(),
                    if (widget.demoMode)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(color: const Color(0xFFF0E9F1), borderRadius: BorderRadius.circular(20)),
                        child: const Text('PREVIEW', style: TextStyle(fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
                      ),
                  ]),
                  const SizedBox(height: 54),
                  const Text('A better fit starts here.', style: TextStyle(fontSize: 34, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
                  const SizedBox(height: 12),
                  const Text(
                    'Discover your style, find talented designers and make every outfit feel like it was made for you.',
                    style: TextStyle(fontSize: 14, height: 1.65, color: Color(0xFF716B72)),
                  ),
                  if (widget.demoMode) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: const Color(0xFFF2EDF3), borderRadius: BorderRadius.circular(14)),
                      child: const Text(
                        'Preview mode: these options demonstrate the signup journey. No Google, Apple or phone account is created and no SMS is sent.',
                        style: TextStyle(fontSize: 11, height: 1.5, color: Color(0xFF4D4050)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 34),
                  const Text('CREATE YOUR ACCOUNT', style: TextStyle(fontSize: 10, letterSpacing: 1.7, fontWeight: FontWeight.w900, color: Color(0xFF817783))),
                  const SizedBox(height: 14),
                  _ProviderButton(
                    label: 'Continue with Google',
                    leading: const Text('G', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
                    onPressed: _busy ? null : _continueWithGoogle,
                  ),
                  const SizedBox(height: 11),
                  _ProviderButton(
                    label: 'Continue with Apple',
                    leading: const Text('A', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, fontFamily: 'serif', color: Colors.black)),
                    onPressed: _busy ? null : _continueWithApple,
                  ),
                  const SizedBox(height: 11),
                  _ProviderButton(
                    label: 'Continue with phone number',
                    leading: const Icon(Icons.phone_iphone_rounded, size: 21, color: AppConstants.primaryText),
                    onPressed: _busy ? null : _openPhone,
                  ),
                  if (_busy) ...[
                    const SizedBox(height: 18),
                    const LinearProgressIndicator(),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(13)),
                      child: Text(_error!, style: const TextStyle(color: Color(0xFF9B2525), fontSize: 12, height: 1.5)),
                    ),
                  ],
                  const SizedBox(height: 28),
                  const Center(
                    child: Text(
                      'By continuing, you agree to FitCheck’s Terms of Service and Privacy Policy.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, height: 1.6, color: Color(0xFF8B858D)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Center(
                    child: Text('YOUR STYLE. YOUR PEOPLE. YOUR PERFECT FIT.', style: TextStyle(fontSize: 8, letterSpacing: 1.5, fontWeight: FontWeight.w800, color: Color(0xFF9A929B))),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({required this.label, required this.leading, required this.onPressed});
  final String label;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 58,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF171419),
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFE5DFE6)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(children: [
        SizedBox(width: 34, child: Center(child: leading)),
        Expanded(child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
        const SizedBox(width: 34),
      ]),
    ),
  );
}

class _DemoPhoneSignupScreen extends StatefulWidget {
  const _DemoPhoneSignupScreen();

  @override
  State<_DemoPhoneSignupScreen> createState() => _DemoPhoneSignupScreenState();
}

class _DemoPhoneSignupScreenState extends State<_DemoPhoneSignupScreen> {
  final _phone = TextEditingController(text: '+234');
  final _otp = TextEditingController();
  bool _codeSent = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Phone signup')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 20),
        Text(
          _codeSent ? 'You’re almost in.' : 'Use your phone number.',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        const Text(
          'Preview only. FitCheck will use phone verification in the live app. No SMS is sent in this preview.',
          style: TextStyle(color: Color(0xFF716B72), height: 1.5),
        ),
        const SizedBox(height: 24),
        if (!_codeSent)
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number', hintText: '+2348012345678'),
          )
        else
          TextField(
            controller: _otp,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            decoration: const InputDecoration(labelText: 'Preview verification code', hintText: '123456', counterText: ''),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: () {
              if (!_codeSent) {
                final phone = _phone.text.trim();
                final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
                if (!phone.startsWith('+') || digits.length < 8 || digits.length > 15) {
                  setState(() => _error = 'Enter a valid international number, e.g. +2348012345678.');
                  return;
                }
                setState(() { _codeSent = true; _error = null; });
                return;
              }
              if (!RegExp(r'^[0-9]{6}$').hasMatch(_otp.text.trim())) {
                setState(() => _error = 'Enter any six digits to continue this preview.');
                return;
              }
              Navigator.of(context).pushReplacement(MaterialPageRoute(
                builder: (_) => const _DemoRoleSelectionScreen(provider: 'Phone number'),
              ));
            },
            child: Text(_codeSent ? 'Continue to account type' : 'Continue'),
          ),
        ),
      ]),
    ),
  );
}

class _DemoRoleSelectionScreen extends StatefulWidget {
  const _DemoRoleSelectionScreen({required this.provider});
  final String provider;

  @override
  State<_DemoRoleSelectionScreen> createState() => _DemoRoleSelectionScreenState();
}

class _DemoRoleSelectionScreenState extends State<_DemoRoleSelectionScreen> {
  String? _role;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false, title: const Text('One last step')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
      children: [
        const Text('How will you use FitCheck?', style: TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Text('You continued with ${widget.provider}. Choose your account type to shape your FitCheck experience.', style: const TextStyle(color: Color(0xFF716B72), height: 1.5)),
        const SizedBox(height: 26),
        _RoleChoice(
          selected: _role == 'customer',
          title: 'I’m here to find my fit',
          description: 'Discover designers, build your digital twin, try outfits and book tailoring services.',
          icon: Icons.shopping_bag_outlined,
          onTap: () => setState(() => _role = 'customer'),
        ),
        const SizedBox(height: 14),
        _RoleChoice(
          selected: _role == 'tailor',
          title: 'I’m a tailor / fashion designer',
          description: 'Get the complete customer experience plus your own Fashion Studio to manage designs and clients.',
          icon: Icons.content_cut_rounded,
          onTap: () => setState(() => _role = 'tailor'),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: _role == null ? null : () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => FitCheckShell(demoRole: _role!)),
              (route) => false,
            ),
            child: const Text('Enter FitCheck'),
          ),
        ),
        const SizedBox(height: 8),
        const Center(child: Text('This is a preview. Your selection is not saved.', style: TextStyle(fontSize: 10, color: Color(0xFF817783)))),
      ],
    ),
  );
}

class _RoleChoice extends StatelessWidget {
  const _RoleChoice({required this.selected, required this.title, required this.description, required this.icon, required this.onTap});
  final bool selected;
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(19),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFF8E7) : Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: selected ? AppConstants.gold : const Color(0xFFE5DFE6), width: selected ? 2 : 1),
      ),
      child: Row(children: [
        Container(width: 43, height: 43, decoration: BoxDecoration(color: const Color(0xFFF2EDF3), borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 22)),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 5),
          Text(description, style: const TextStyle(fontSize: 11, height: 1.45, color: Color(0xFF716B72))),
        ])),
        Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? AppConstants.primaryText : const Color(0xFFB6ADB8)),
      ]),
    ),
  );
}
).hasMatch(_otp.text.trim())) {
                  setState(() => _error = 'Enter any six digits to continue this preview.');
                  return;
                }
                Navigator.of(context).pushReplacement(MaterialPageRoute(
                  builder: (_) => const _DemoRoleSelectionScreen(provider: 'Phone number'),
                ));
              }
            },
            child: Text(_codeSent ? 'Continue to account type' : 'Continue'),
          ),
        ),
      ]),
    ),
  );
}

class _DemoRoleSelectionScreen extends StatefulWidget {
  const _DemoRoleSelectionScreen({required this.provider});
  final String provider;

  @override
  State<_DemoRoleSelectionScreen> createState() => _DemoRoleSelectionScreenState();
}

class _DemoRoleSelectionScreenState extends State<_DemoRoleSelectionScreen> {
  String? _role;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false, title: const Text('One last step')),
    body: Padding(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('How will you use FitCheck?', style: TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Text('You continued with ${widget.provider}. Choose your account type to shape your FitCheck experience.', style: const TextStyle(color: Color(0xFF716B72), height: 1.5)),
        const SizedBox(height: 26),
        _RoleChoice(
          selected: _role == 'customer',
          title: 'I’m here to find my fit',
          description: 'Discover designers, build your digital twin, try outfits and book tailoring services.',
          icon: Icons.shopping_bag_outlined,
          onTap: () => setState(() => _role = 'customer'),
        ),
        const SizedBox(height: 14),
        _RoleChoice(
          selected: _role == 'tailor',
          title: 'I’m a tailor / fashion designer',
          description: 'Get the complete customer experience plus your own Fashion Studio to manage designs and clients.',
          icon: Icons.content_cut_rounded,
          onTap: () => setState(() => _role = 'tailor'),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: _role == null ? null : () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => FitCheckShell(demoRole: _role!)),
              (route) => false,
            ),
            child: const Text('Enter FitCheck'),
          ),
        ),
        const SizedBox(height: 8),
        const Center(child: Text('This is a preview. Your selection is not saved.', style: TextStyle(fontSize: 10, color: Color(0xFF817783)))),
      ]),
    ),
  );
}

class _RoleChoice extends StatelessWidget {
  const _RoleChoice({required this.selected, required this.title, required this.description, required this.icon, required this.onTap});
  final bool selected;
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(19),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFF8E7) : Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: selected ? AppConstants.gold : const Color(0xFFE5DFE6), width: selected ? 2 : 1),
      ),
      child: Row(children: [
        Container(width: 43, height: 43, decoration: BoxDecoration(color: const Color(0xFFF2EDF3), borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 22)),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 5),
          Text(description, style: const TextStyle(fontSize: 11, height: 1.45, color: Color(0xFF716B72))),
        ])),
        Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? AppConstants.primaryText : const Color(0xFFB6ADB8)),
      ]),
    ),
  );
}
