import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import 'auth/login_screen.dart';
import 'shell/main_shell.dart';

/// Decides what to show based on auth state: splash while restoring the
/// session, login when signed out, and the tabbed shell when signed in.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.initialized) return const SplashScreen();
    if (auth.user == null) return const LoginScreen();
    return const MainShell();
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: brandGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(color: brandLime, borderRadius: BorderRadius.circular(22)),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF14532D), size: 34),
              ),
              const SizedBox(height: 16),
              const Text(
                'Kharchify',
                style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(
                'Kharch samjho, bachat karo',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13),
              ),
              const SizedBox(height: 26),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.6, color: brandLime),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
