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
import 'providers/lend_provider.dart';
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
        ChangeNotifierProvider(create: (_) => LendProvider()),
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
  late final AppBootstrap _bootstrap;
  late final AuthProvider _auth;
  late final SettingsProvider _settings;
  late final ExpenseProvider _expenses;
  late final GoalProvider _goals;
  late final IncomeProvider _incomes;
  late final LendProvider _lends;
  late final NotificationProvider _notifications;
  String? _boundUid;

  @override
  void initState() {
    super.initState();
    _bootstrap = context.read<AppBootstrap>();
    _auth = context.read<AuthProvider>();
    _settings = context.read<SettingsProvider>();
    _expenses = context.read<ExpenseProvider>();
    _goals = context.read<GoalProvider>();
    _incomes = context.read<IncomeProvider>();
    _lends = context.read<LendProvider>();
    _notifications = context.read<NotificationProvider>();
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

  void _onAuthChanged() {
    final user = _auth.user;
    if (user?.uid == _boundUid) return;
    _boundUid = user?.uid;
    _bind(user);
  }

  Future<void> _bind(AppUser? user) async {
    final uid = user?.uid;
    if (uid == null) {
      _settings.bind(null, null);
      _expenses.bind(null);
      _goals.bind(null);
      _incomes.bind(null);
      _lends.bind(null);
      _notifications.bind(null);
      return;
    }
    try {
      final backend = await _bootstrap.backendFor(uid);
      if (!mounted || _boundUid != uid) return;
      _settings.bind(backend, user);
      _expenses.bind(backend);
      _goals.bind(backend);
      _incomes.bind(backend);
      _lends.bind(backend);
      _notifications.bind(backend);
    } catch (error) {
      debugPrint('Could not open user data: $error');
    }
  }

  void _evaluateBudget() {
    if (!_settings.isLoaded || !_expenses.isLoaded || !_incomes.isLoaded) return;
    final now = DateTime.now();
    final settings = _settings.settings;
    final limit = budgetLimit(settings, _incomes.items, now);
    unawaited(
      _notifications.evaluateBudgetAlert(
        spent: _expenses.totalForMonth(now),
        limit: limit,
        currency: settings.currency,
        enabled: settings.budgetAlerts,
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
        final width = MediaQuery.sizeOf(context).width;
        if (width <= 600) return child ?? const SizedBox.shrink();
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
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 36,
                        offset: const Offset(0, 18),
                      ),
                    ],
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
