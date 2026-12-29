import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/bootstrap.dart';
import 'models/app_user.dart';
import 'models/finance.dart';
import 'providers/auth_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/goal_provider.dart';
import 'providers/income_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/auth_gate.dart';

class KharchifyApp extends StatelessWidget {
  const KharchifyApp({super.key, required this.bootstrap});

  final AppBootstrap bootstrap;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppBootstrap>.value(value: bootstrap),
        ChangeNotifierProvider(create: (_) => AuthProvider(bootstrap.authService)),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => ExpenseProvider()),
        ChangeNotifierProvider(create: (_) => GoalProvider()),
        ChangeNotifierProvider(create: (_) => IncomeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  late final AuthProvider _auth;
  late final SettingsProvider _settings;
  late final ExpenseProvider _expenses;
  late final IncomeProvider _incomes;
  String? _boundUid;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _settings = context.read<SettingsProvider>();
    _expenses = context.read<ExpenseProvider>();
    _incomes = context.read<IncomeProvider>();
    _auth.addListener(_onAuthChanged);
    _settings.addListener(_evaluateBudget);
    _expenses.addListener(_evaluateBudget);
    _incomes.addListener(_evaluateBudget);
    _onAuthChanged();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _settings.removeListener(_evaluateBudget);
    _expenses.removeListener(_evaluateBudget);
    _incomes.removeListener(_evaluateBudget);
    super.dispose();
  }

  // Binds every provider to the signed-in user's data store.
  void _onAuthChanged() {
    final user = _auth.user;
    if (user?.uid == _boundUid) return;
    _boundUid = user?.uid;
    _bind(user);
  }

  Future<void> _bind(AppUser? user) async {
    final uid = user?.uid;
    if (uid == null) {
      _unbindAll();
      return;
    }
    try {
      final backend = await context.read<AppBootstrap>().backendFor(uid);
      if (!mounted || _boundUid != uid) return;
      context.read<SettingsProvider>().bind(backend, user);
      context.read<ExpenseProvider>().bind(backend);
      context.read<GoalProvider>().bind(backend);
      context.read<IncomeProvider>().bind(backend);
      context.read<NotificationProvider>().bind(backend);
    } catch (error) {
      debugPrint('Could not open user data: $error');
    }
  }

  void _unbindAll() {
    context.read<SettingsProvider>().bind(null, null);
    context.read<ExpenseProvider>().bind(null);
    context.read<GoalProvider>().bind(null);
    context.read<IncomeProvider>().bind(null);
    context.read<NotificationProvider>().bind(null);
  }

  // Raises budget alerts when spending, income or settings change.
  void _evaluateBudget() {
    final settings = context.read<SettingsProvider>();
    final expenses = context.read<ExpenseProvider>();
    final incomes = context.read<IncomeProvider>();
    if (!settings.isLoaded || !expenses.isLoaded || !incomes.isLoaded) return;
    final now = DateTime.now();
    unawaited(
      context.read<NotificationProvider>().evaluateBudgetAlert(
        spent: expenses.totalForMonth(now),
        limit: budgetLimit(settings.settings, incomes.items, now),
        currency: settings.settings.currency,
        enabled: settings.settings.budgetAlerts,
        now: now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<SettingsProvider, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      title: 'Kharchify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const AuthGate(),
      builder: (context, child) {
        // Keeps the app phone-shaped on wide screens.
        if (MediaQuery.sizeOf(context).width <= 600) return child ?? const SizedBox.shrink();
        return ColoredBox(
          color: const Color(0xFF0B1F13),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460, maxHeight: 880),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 36, offset: const Offset(0, 18))],
                  ),
                  child: ClipRRect(borderRadius: BorderRadius.circular(28), child: child),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
