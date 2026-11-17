import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/phone_auth_screen.dart';
import 'features/fitcheck/fitcheck_shell.dart';
import 'features/tailor/tailor_workspace_screen.dart';
import 'firebase_options.dart';
import 'providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Browser preview is intentionally backend-free until the client enables Firebase.
  if (kIsWeb && const bool.fromEnvironment('FITCHECK_DEMO')) {
    runApp(const ProviderScope(child: FitCheckDemoApp()));
    return;
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: FitCheckApp()));
}

class FitCheckApp extends StatelessWidget {
  const FitCheckApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FitCheck',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(),
      );
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    return auth.when(
      loading: () => const _LoadingScreen(),
      error: (error, stack) => _ErrorScreen(message: 'Authentication error: $error'),
      data: (firebaseUser) {
        if (firebaseUser == null) return const PhoneAuthScreen();
        final profile = ref.watch(currentUserProvider);
        return profile.when(
          loading: () => const _LoadingScreen(),
          error: (error, stack) => _ErrorScreen(message: 'Profile error: $error'),
          data: (user) => user == null || (user.role != 'customer' && user.role != 'tailor')
              ? const RoleSelectionScreen()
              : user.role == 'tailor'
                  ? const TailorWorkspaceScreen()
                  : const FitCheckShell(),
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(message, textAlign: TextAlign.center),
          ),
        ),
      );
}

/// A browser-only UI preview. It does not initialise Firebase or process payments.
class FitCheckDemoApp extends StatelessWidget {
  const FitCheckDemoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FitCheck Preview',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const FitCheckShell(),
      );
}
