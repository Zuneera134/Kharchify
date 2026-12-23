import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/expense_tile.dart';
import '../../models/category.dart';
import '../../models/finance.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/income_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/settings_provider.dart';
import '../budget/budget_screen.dart';
import '../expenses/expense_form_screen.dart';
import '../income/income_screen.dart';
import '../lend/lend_screen.dart';
import '../notifications/notifications_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final expensesProvider = context.watch<ExpenseProvider>();
    final incomeProvider = context.watch<IncomeProvider>();
    final notifications = context.watch<NotificationProvider>();
    if (!settingsProvider.isLoaded || !expensesProvider.isLoaded || !incomeProvider.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final settings = settingsProvider.settings;
    final currency = settings.currency;
    final now = DateTime.now();
    final name = settings.name.trim().isNotEmpty ? settings.name.trim() : (auth.user?.displayName ?? 'there');
    final limit = budgetLimit(settings, incomeProvider.items, now);
    final monthExpenses = expensesProvider.forMonth(now);
    final spent = expensesProvider.total(monthExpenses);
    final byteTotals = expensesProvider.byCategory(monthExpenses);
    final recent = expensesProvider.items.take(5).toList();
    final topCategories = byteTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          children: [
            _Header(
              name: name,
              photoUrl: settings.photoUrl,
              now: now,
              unread: notifications.unreadCount,
              onBell: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
              onAvatar: () => onSelectTab(4),
            ),
            const SizedBox(height: 18),
            _BudgetHero(
              limit: limit,
              spent: spent,
              currency: currency,
              now: now,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetScreen())),
            ),
            const SizedBox(height: 14),
            _QuickActions(
              onIncome: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomeScreen())),
              onBudget: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetScreen())),
              onGoals: () => onSelectTab(3),
              onAnalytics: () => onSelectTab(2),
              onLend: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LendScreen())),
            ),
            if (topCategories.isNotEmpty) ...[
              const SizedBox(height: 14),
              _InsightCard(topEntry: topCategories.first, spent: spent, currency: currency),
            ],
            const SizedBox(height: 22),
            const SectionHeader('Last 7 days'),
            const SizedBox(height: 10),
            AppCard(
              child: SimpleBarChart(
                values: expensesProvider.last7Days(now),
                labels: [for (var i = 6; i >= 0; i--) weekdayLabel(now.subtract(Duration(days: i))).substring(0, 2)],
              ),
            ),
            const SizedBox(height: 22),
            SectionHeader('Top categories', actionLabel: 'Analytics', onAction: () => onSelectTab(2)),
            const SizedBox(height: 10),
            if (topCategories.isEmpty)
              const AppCard(
                child: EmptyState(
                  compact: true,
                  icon: Icons.receipt_long_rounded,
                  title: 'No spending yet',
                  message: 'Tap the Expense button to record your first purchase.',
                ),
              )
            else
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < topCategories.length && i < 4; i++) ...[
                      if (i > 0) const Divider(),
                      _CategoryRow(
                        name: categoryById(topCategories[i].key).name,
                        amount: topCategories[i].value,
                        total: spent,
                        color: categoryById(topCategories[i].key).color,
                        currency: currency,
                      ),
                    ],
                  ],
                ),
              ),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 22),
              SectionHeader('Recent transactions', actionLabel: 'See all', onAction: () => onSelectTab(1)),
              const SizedBox(height: 10),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < recent.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ExpenseListTile(
                        expense: recent[i],
                        currency: currency,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ExpenseFormScreen(expense: recent[i])),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.photoUrl,
    required this.now,
    required this.unread,
    required this.onBell,
    required this.onAvatar,
  });

  final String name;
  final String photoUrl;
  final DateTime now;
  final int unread;
  final VoidCallback onBell;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${greeting(now)},',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: onBell,
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text(unread > 9 ? '9+' : '$unread'),
            child: const Icon(Icons.notifications_none_rounded),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onAvatar,
          child: AppAvatar(photoUrl: photoUrl, name: name, radius: 22),
        ),
      ],
    );
  }
}

class _BudgetHero extends StatelessWidget {
  const _BudgetHero({
    required this.limit,
    required this.spent,
    required this.currency,
    required this.now,
    required this.onTap,
  });

  final double limit;
  final double spent;
  final String currency;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasBudget = limit > 0;
    final remaining = limit - spent;
    final percent = hasBudget ? (spent / limit * 100).toStringAsFixed(0) : '0';
    const white70 = TextStyle(color: Colors.white70, fontSize: 13);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: brandGradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [BoxShadow(color: Color(0x3314532D), blurRadius: 24, offset: Offset(0, 12))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Monthly budget', style: TextStyle(color: Colors.white70, fontSize: 13)),
                ),
                Text(monthLabel(now), style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              hasBudget ? money(remaining >= 0 ? remaining : remaining.abs(), currency) : 'Not set',
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
            ),
            Text(
              !hasBudget
                  ? 'Set income or a budget to get started'
                  : remaining >= 0
                  ? 'remaining of ${money(limit, currency)}'
                  : 'over budget by ${money(remaining.abs(), currency)}',
              style: white70,
            ),
            const SizedBox(height: 16),
            MiniProgressBar(value: hasBudget ? spent / limit : 0, color: Colors.white, height: 9),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('Spent ${money(spent, currency)}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                const Spacer(),
                Text(
                  '$percent%',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            if (!hasBudget) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: const Text('Set up budget'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onIncome,
    required this.onBudget,
    required this.onGoals,
    required this.onAnalytics,
    required this.onLend,
  });

  final VoidCallback onIncome;
  final VoidCallback onBudget;
  final VoidCallback onGoals;
  final VoidCallback onAnalytics;
  final VoidCallback onLend;

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, VoidCallback, Color)>[
      (Icons.payments_rounded, 'Income', onIncome, const Color(0xFF16A34A)),
      (Icons.savings_rounded, 'Budget', onBudget, const Color(0xFFA3B60F)),
      (Icons.flag_rounded, 'Goals', onGoals, const Color(0xFF0D9488)),
      (Icons.handshake_rounded, 'Lend', onLend, const Color(0xFF7E22CE)),
      (Icons.pie_chart_rounded, 'Analytics', onAnalytics, const Color(0xFFCA8A04)),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      child: Row(
        children: [
          for (final action in actions)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: action.$3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: action.$4.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(action.$1, color: action.$4, size: 22),
                      ),
                      const SizedBox(height: 7),
                      Text(action.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.topEntry, required this.spent, required this.currency});

  final MapEntry<String, double> topEntry;
  final double spent;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = categoryById(topEntry.key);
    final share = spent <= 0 ? 0 : (topEntry.value / spent * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: theme.colorScheme.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${category.name} is your top category this month — '
              '${money(topEntry.value, currency)} ($share% of spending).',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.amount,
    required this.total,
    required this.color,
    required this.currency,
  });

  final String name;
  final double amount;
  final double total;
  final Color color;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Text(money(amount, currency), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        SizedBox(
          width: 42,
          child: Text(
            total <= 0 ? '0%' : '${(amount / total * 100).round()}%',
            textAlign: TextAlign.right,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
