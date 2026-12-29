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
    final (start, end, subtitle) = _range(now);
    final expenses = provider.inRange(start, end);
    final total = provider.total(expenses);
    final average = total / end.difference(start).inDays;
    final byCategory = provider.byCategory(expenses).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final trend = _trend(expenses, start, now);
    final highest = _highestDay(expenses);
    final slices = [for (final e in byCategory) ChartSlice(e.key, e.value, categoryById(e.key).color)];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Text('Analytics', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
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
            Row(children: [
              Expanded(child: _stat('Total spent', money(total, currency))),
              const SizedBox(width: 10),
              Expanded(child: _stat('Avg / day', money(average, currency))),
              const SizedBox(width: 10),
              Expanded(child: _stat('Records', '${expenses.length}')),
            ]),
            const SizedBox(height: 18),
            if (!provider.isLoaded)
              const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator()))
            else if (total <= 0)
              const EmptyState(
                icon: Icons.query_stats_rounded,
                title: 'No spending in this period',
                message: 'Add an expense or switch the period to see your insights.',
              )
            else ...[
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Spending by category', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Row(children: [
                    DonutChart(slices: slices, centerValue: money(total, currency, compact: true), centerLabel: 'total', size: 150),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(children: [
                        for (final e in byCategory.take(5)) _legend(categoryById(e.key), '${(e.value / total * 100).round()}%'),
                      ]),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 18),
              const SectionHeader('Trend'),
              const SizedBox(height: 10),
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SimpleBarChart(values: trend.$1, labels: trend.$2, height: 170),
                  if (highest != null) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      Icon(Icons.trending_up_rounded, size: 16, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Highest day: ${dateLabel(highest.$1)} · ${money(highest.$2, currency)}',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ]),
                  ],
                ]),
              ),
              const SizedBox(height: 18),
              const SectionHeader('Top categories'),
              const SizedBox(height: 10),
              AppCard(
                child: Column(children: [
                  for (var i = 0; i < byCategory.length && i < 4; i++) ...[
                    if (i > 0) const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider()),
                    categoryRow(categoryById(byCategory[i].key), byCategory[i].value, total, currency),
                  ],
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      radius: 18,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 11)),
        const SizedBox(height: 6),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _legend(Category category, String percent) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(color: category.color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(category.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
          Text(percent, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );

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
        final weekCount = (DateTime(now.year, now.month + 1, 0).day / 7).ceil();
        final values = List<double>.filled(weekCount, 0);
        for (final expense in expenses) {
          values[((expense.date.day - 1) / 7).floor().clamp(0, weekCount - 1)] += expense.amount;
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
