import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    final top = expensesProvider.byCategory(monthExpenses).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final recent = expensesProvider.items.take(5).toList();
    final remaining = limit - spent;
    final hasBudget = limit > 0;
    final percent = hasBudget ? (spent / limit * 100).round() : 0;
    void go(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    final subtitle = !hasBudget
        ? 'Set income or a budget to get started'
        : remaining >= 0
        ? 'remaining of ${money(limit, currency)}'
        : 'over budget by ${money(remaining.abs(), currency)}';
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          children: [
            _header(context, name, settings.photoUrl, notifications.unreadCount, () => go(const NotificationsScreen()), () => onSelectTab(4)),
            const SizedBox(height: 18),
            heroCard(
              label: 'Monthly budget',
              trailing: monthLabel(now),
              value: hasBudget ? money(remaining >= 0 ? remaining : remaining.abs(), currency) : 'Not set',
              subtitle: subtitle,
              progress: hasBudget ? spent / limit : 0,
              onTap: () => go(const BudgetScreen()),
              extra: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('Spent ${money(spent, currency)}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                    const Spacer(),
                    Text('$percent%', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
                if (!hasBudget) ...[
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () => go(const BudgetScreen()),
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
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
              child: Row(
                children: [
                  _quickAction(context, Icons.payments_rounded, 'Income', const Color(0xFF16A34A), () => go(const IncomeScreen())),
                  _quickAction(context, Icons.savings_rounded, 'Budget', const Color(0xFFA3B60F), () => go(const BudgetScreen())),
                  _quickAction(context, Icons.flag_rounded, 'Goals', const Color(0xFF0D9488), () => onSelectTab(3)),
                  _quickAction(context, Icons.pie_chart_rounded, 'Analytics', const Color(0xFFCA8A04), () => onSelectTab(2)),
                ],
              ),
            ),
            if (top.isNotEmpty) ...[
              const SizedBox(height: 14),
              _insight(context, categoryById(top.first.key).name, top.first.value, spent, currency),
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
            if (top.isEmpty)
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
                    for (var i = 0; i < top.length && i < 4; i++) ...[
                      if (i > 0) const Divider(),
                      categoryRow(categoryById(top[i].key), top[i].value, spent, currency),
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
                      ExpenseListTile(expense: recent[i], currency: currency, onTap: () => go(ExpenseFormScreen(expense: recent[i]))),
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

Widget _header(BuildContext context, String name, String photoUrl, int unread, VoidCallback onBell, VoidCallback onAvatar) {
  final theme = Theme.of(context);
  return Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${greeting(DateTime.now())},', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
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
      GestureDetector(onTap: onAvatar, child: AppAvatar(photoUrl: photoUrl, name: name, radius: 22)),
    ],
  );
}

Widget _quickAction(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
  return Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 7),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    ),
  );
}

Widget _insight(BuildContext context, String name, double amount, double total, String currency) {
  final theme = Theme.of(context);
  final share = total <= 0 ? 0 : (amount / total * 100).round();
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(18)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lightbulb_outline_rounded, color: theme.colorScheme.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '$name is your top category this month — ${money(amount, currency)} ($share% of spending).',
            style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ),
      ],
    ),
  );
}
