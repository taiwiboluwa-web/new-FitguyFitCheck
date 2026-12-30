import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/app_constants.dart';
import '../fitcheck/fitcheck_screens.dart';
import 'phone_auth_screen.dart';
import '../../services/better_auth_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.demoMode = false});
  final bool demoMode;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscurePassword = true;
  bool _isLogin = false;
  String? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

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
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    } catch (_) {
      if (mounted) setState(() => _error = 'Apple sign-in could not be completed. Check Apple provider setup and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitEmail() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() { _busy = true; _error = null; });
    try {
      if (widget.demoMode) {
        _openDemoRoleSelection('Email');
        return;
      }

      final email = _email.text.trim();
      final password = _password.text;
      if (_isLogin) {
        // Better Auth is the primary email/password identity provider. The
        // Firebase fallback exists only for accounts created before this
        // migration; it preserves those users without bypassing Better Auth
        // for newly registered accounts.
        try {
          await BetterAuthService.instance.signIn(
            email: email,
            password: password,
          );
        } on BetterAuthException catch (betterAuthError) {
          try {
            await FirebaseAuth.instance.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
          } on FirebaseAuthException {
            throw betterAuthError;
          }
        }
      } else {
        final fullName = '${_firstName.text.trim()} ${_lastName.text.trim()}'.trim();
        await BetterAuthService.instance.signUp(
          name: fullName,
          email: email,
          password: password,
        );
      }
    } on BetterAuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    } catch (_) {
      if (mounted) setState(() => _error = 'We could not complete that request. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(FirebaseAuthException error) => switch (error.code) {
    'account-exists-with-different-credential' => 'An account already exists with this email. Sign in using its original method, then link your provider.',
    'email-already-in-use' => 'An account already exists with this email. Log in instead.',
    'invalid-email' => 'Enter a valid email address.',
    'weak-password' => 'Choose a stronger password with at least 8 characters.',
    'user-not-found' || 'wrong-password' || 'invalid-credential' => 'The email or password is incorrect.',
    'network-request-failed' => 'You appear to be offline. Check your connection and try again.',
    'operation-not-allowed' => 'This sign-in method has not been enabled for FitCheck yet.',
    'popup-closed-by-user' || 'web-context-cancelled' => 'Sign-in was cancelled.',
    'user-disabled' => 'This account has been disabled. Contact FitCheck support.',
    _ => error.message ?? 'Sign-in failed. Please try again.',
  };

  void _openPhone() {
    if (widget.demoMode) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _DemoPhoneSignupScreen()));
    } else {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PhoneAuthScreen()));
    }
  }

  void _openDemoRoleSelection(String provider) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _DemoRoleSelectionScreen(provider: provider),
    ));
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffix,
    bool obscure = false,
    TextCapitalization capitalization = TextCapitalization.none,
  }) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppConstants.primaryText)),
          const SizedBox(height: 7),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscure,
            textCapitalization: capitalization,
            validator: validator,
            style: const TextStyle(fontSize: 13, color: AppConstants.primaryText),
            decoration: InputDecoration(
              hintText: hint,
              suffixIcon: suffix,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              filled: true,
              fillColor: const Color(0xFFFFFDFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF38313D)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF38313D)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppConstants.gold, width: 1.2),
              ),
              errorStyle: const TextStyle(fontSize: 10),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          'assets/branding/fitcheck-logo.svg',
                          width: 48,
                          height: 48,
                          fit: BoxFit.contain,
                          semanticsLabel: 'Official FitCheck emblem',
                        ),
                        const SizedBox(width: 10),
                        const Text('FITCHECK', style: TextStyle(fontSize: 12, letterSpacing: 2.5, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
                        if (widget.demoMode) ...[
                          const SizedBox(width: 10),
                          const Text('PREVIEW', style: TextStyle(fontSize: 9, color: AppConstants.gold, letterSpacing: 1)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 34),
                    Text(
                      _isLogin ? 'Welcome Back' : 'Sign Up Account',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.5),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _isLogin ? 'Sign in securely to continue your FitCheck journey.' : 'Enter your personal data to create your account.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: Color(0xFFAAA2AD)),
                    ),
                    if (widget.demoMode) ...[
                      const SizedBox(height: 13),
                      const Text(
                        'Preview only — no account is created and no SMS is sent.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10, color: AppConstants.gold),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _SocialButton(
                            label: 'Google',
                            icon: const Text('G', style: TextStyle(color: Color(0xFF4285F4), fontWeight: FontWeight.w900, fontSize: 15)),
                            onPressed: _busy ? null : _continueWithGoogle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SocialButton(
                            label: 'Apple',
                            icon: const Icon(Icons.apple_rounded, size: 17, color: AppConstants.primaryText),
                            onPressed: _busy ? null : _continueWithApple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(child: Divider(color: Color(0xFF37313A))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('or', style: TextStyle(fontSize: 10, color: const Color(0xFF827985))),
                        ),
                        const Expanded(child: Divider(color: Color(0xFF37313A))),
                      ],
                    ),
                    const SizedBox(height: 19),
                    if (!_isLogin) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _field(
                              label: 'First Name',
                              controller: _firstName,
                              hint: 'e.g. Taiwo',
                              capitalization: TextCapitalization.words,
                              validator: (value) => value == null || value.trim().isEmpty ? 'Enter first name' : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _field(
                              label: 'Last Name',
                              controller: _lastName,
                              hint: 'e.g. Boluwatife',
                              capitalization: TextCapitalization.words,
                              validator: (value) => value == null || value.trim().isEmpty ? 'Enter last name' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    _field(
                      label: 'Email',
                      controller: _email,
                      hint: 'you@example.com',
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ? null : 'Enter a valid email';
                      },
                    ),
                    const SizedBox(height: 14),
                    _field(
                      label: 'Password',
                      controller: _password,
                      hint: _isLogin ? 'Enter your password' : 'At least 8 characters',
                      obscure: _obscurePassword,
                      validator: (value) {
                        final password = value ?? '';
                        return password.length >= 8 ? null : 'Password must be at least 8 characters';
                      },
                      suffix: IconButton(
                        tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 17, color: AppConstants.muted),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!_isLogin)
                      const Text('Must be at least 8 characters', style: TextStyle(fontSize: 9, color: Color(0xFFAAA2AD))),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(fontSize: 11, color: Color(0xFFFF9BA2))),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _busy ? null : _submitEmail,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppConstants.primaryText,
                          foregroundColor: const Color(0xFF17121B),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                        ),
                        child: _busy
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(_isLogin ? 'Log In' : 'Sign Up', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          Text(
                            _isLogin ? "Don't have an account? " : 'Already have an account? ',
                            style: const TextStyle(fontSize: 10, color: Color(0xFFAAA2AD)),
                          ),
                          GestureDetector(
                            onTap: _busy ? null : () => setState(() { _isLogin = !_isLogin; _error = null; }),
                            child: Text(
                              _isLogin ? 'Sign Up' : 'Log in',
                              style: const TextStyle(fontSize: 10, color: AppConstants.primaryText, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: _busy ? null : _openPhone,
                        child: const Text('Continue with phone number', style: TextStyle(fontSize: 10)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.label, required this.icon, required this.onPressed});
  final String label;
  final Widget icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 43,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xFFFFFDFC),
            foregroundColor: AppConstants.primaryText,
            side: const BorderSide(color: Color(0xFFE7DFD8)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 7),
              Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ],
          ),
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
          style: TextStyle(color: Color(0xFFB8AABD), height: 1.5),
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
        Text('You continued with ${widget.provider}. Choose your account type to shape your FitCheck experience.', style: const TextStyle(color: Color(0xFFB8AABD), height: 1.5)),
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
        const Center(child: Text('This is a preview. Your selection is not saved.', style: TextStyle(fontSize: 10, color: Color(0xFFB8AABD)))),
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
        color: selected ? AppConstants.blush : AppConstants.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: selected ? AppConstants.gold : const Color(0xFF51415B), width: selected ? 2 : 1),
      ),
      child: Row(children: [
        Container(width: 43, height: 43, decoration: BoxDecoration(color: const Color(0xFF2B2035), borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 22)),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 5),
          Text(description, style: const TextStyle(fontSize: 11, height: 1.45, color: Color(0xFFB8AABD))),
        ])),
        Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? AppConstants.primaryText : const Color(0xFFB6ADB8)),
      ]),
    ),
  );
}
