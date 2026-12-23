import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../models/category.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../providers/settings_provider.dart';

enum _Period { week, month, year }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  _Period _period = _Period.month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<ExpenseProvider>();
    final currency = context.watch<SettingsProvider>().settings.currency;
    final now = DateTime.now();
    final range = _range(now);
    final expenses = provider.inRange(range.$1, range.$2);
    final total = provider.total(expenses);
    final spanDays = range.$2.difference(range.$1).inDays;
    final average = spanDays == 0 ? 0.0 : total / spanDays;
    final byCategory = provider.byCategory(expenses).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final slices = [for (final entry in byCategory) ChartSlice(entry.key, entry.value, categoryById(entry.key).color)];
    final trend = _trend(expenses, range.$1, now);
    final highest = _highestDay(expenses);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Text('Analytics', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(range.$3, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            SegmentedButton<_Period>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Period.week, label: Text('Week')),
                ButtonSegment(value: _Period.month, label: Text('Month')),
                ButtonSegment(value: _Period.year, label: Text('Year')),
              ],
              selected: {_period},
              onSelectionChanged: (selection) => setState(() => _period = selection.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _StatCard('Total spent', money(total, currency))),
                const SizedBox(width: 10),
                Expanded(child: _StatCard('Avg / day', money(average, currency))),
                const SizedBox(width: 10),
                Expanded(child: _StatCard('Records', '${expenses.length}')),
              ],
            ),
            const SizedBox(height: 18),
            if (!provider.isLoaded)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (total <= 0)
              const EmptyState(
                icon: Icons.query_stats_rounded,
                title: 'No spending in this period',
                message: 'Add an expense or switch the period to see your insights.',
              )
            else ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Spending by category',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        DonutChart(
                          slices: slices,
                          centerValue: money(total, currency, compact: true),
                          centerLabel: 'total',
                          size: 150,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            children: [
                              for (final entry in byCategory.take(5))
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: categoryById(entry.key).color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          categoryById(entry.key).name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      Text(
                                        '${(entry.value / total * 100).round()}%',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SectionHeader('Trend'),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SimpleBarChart(values: trend.$1, labels: trend.$2, height: 170),
                    if (highest != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.trending_up_rounded, size: 16, color: theme.colorScheme.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Highest day: ${dateLabel(highest.$1)} · '
                              '${money(highest.$2, currency)}',
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SectionHeader('Top categories'),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < byCategory.length && i < 4; i++) ...[
                      if (i > 0) const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
                      _CategoryBreakdown(
                        categoryId: byCategory[i].key,
                        amount: byCategory[i].value,
                        total: total,
                        currency: currency,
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

  (DateTime, DateTime, String) _range(DateTime now) {
    switch (_period) {
      case _Period.week:
        final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
        return (start, start.add(const Duration(days: 7)), 'This week');
      case _Period.month:
        return (DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 1), 'This month');
      case _Period.year:
        return (DateTime(now.year, 1, 1), DateTime(now.year + 1, 1, 1), 'This year');
    }
  }

  (List<double>, List<String>) _trend(List<Expense> expenses, DateTime start, DateTime now) {
    switch (_period) {
      case _Period.week:
        final values = List<double>.filled(7, 0);
        final labels = <String>[];
        for (var i = 0; i < 7; i++) {
          final day = start.add(Duration(days: i));
          labels.add(weekdayLabel(day));
          for (final expense in expenses) {
            final date = DateTime(expense.date.year, expense.date.month, expense.date.day);
            if (date == day) values[i] += expense.amount;
          }
        }
        return (values, labels);
      case _Period.month:
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final weekCount = (daysInMonth / 7).ceil();
        final values = List<double>.filled(weekCount, 0);
        for (final expense in expenses) {
          final index = ((expense.date.day - 1) / 7).floor();
          values[index.clamp(0, weekCount - 1)] += expense.amount;
        }
        return (values, [for (var i = 0; i < weekCount; i++) 'W${i + 1}']);
      case _Period.year:
        final values = List<double>.filled(12, 0);
        for (final expense in expenses) {
          values[expense.date.month - 1] += expense.amount;
        }
        const letters = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
        return (values, letters);
    }
  }

  (DateTime, double)? _highestDay(List<Expense> expenses) {
    final daily = <DateTime, double>{};
    for (final expense in expenses) {
      final day = DateTime(expense.date.year, expense.date.month, expense.date.day);
      daily[day] = (daily[day] ?? 0) + expense.amount;
    }
    if (daily.isEmpty) return null;
    final best = daily.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return (best.key, best.value);
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({
    required this.categoryId,
    required this.amount,
    required this.total,
    required this.currency,
  });

  final String categoryId;
  final double amount;
  final double total;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final category = categoryById(categoryId);
    final share = total <= 0 ? 0.0 : amount / total;
    return Column(
      children: [
        Row(
          children: [
            CategoryAvatar(category, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    '${(share * 100).round()}% of spending',
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Text(money(amount, currency), style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 8),
        MiniProgressBar(value: share, color: category.color, height: 6),
      ],
    );
  }
}
