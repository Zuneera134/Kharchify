import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../models/app_settings.dart';
import '../../models/category.dart';
import '../../providers/expense_provider.dart';
import '../../providers/income_provider.dart';
import '../../providers/settings_provider.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _budget = TextEditingController();
  final _savings = TextEditingController();
  bool _auto = true;
  bool _alerts = true;
  bool _prefilled = false;
  bool _saving = false;

  @override
  void dispose() {
    _budget.dispose();
    _savings.dispose();
    super.dispose();
  }

  String _number(double value) => value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  void _prefill(AppSettings settings) {
    if (_prefilled) return;
    _prefilled = true;
    _auto = settings.autoBudget;
    _alerts = settings.budgetAlerts;
    _budget.text = settings.monthlyBudget <= 0 ? '' : _number(settings.monthlyBudget);
    _savings.text = settings.monthlySavings <= 0 ? '' : _number(settings.monthlySavings);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final manualText = _budget.text.trim().replaceAll(',', '');
    final savingsText = _savings.text.trim().replaceAll(',', '');
    final manual = manualText.isEmpty ? 0.0 : double.parse(manualText);
    final savings = savingsText.isEmpty ? 0.0 : double.parse(savingsText);
    if (!_auto && manual <= 0) {
      showAppSnack(context, 'Enter a monthly budget or turn on auto budget');
      return;
    }
    setState(() => _saving = true);
    final settings = context.read<SettingsProvider>();
    await settings.update(
      (s) => s.copyWith(autoBudget: _auto, monthlyBudget: manual, monthlySavings: savings, budgetAlerts: _alerts),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    showAppSnack(context, settings.error ?? 'Budget updated');
  }

  String? _optionalAmount(String? value) {
    final text = (value ?? '').trim().replaceAll(',', '');
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed < 0) return 'Enter a valid amount';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsProvider = context.watch<SettingsProvider>();
    final settings = settingsProvider.settings;
    final incomeProvider = context.watch<IncomeProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final currency = settings.currency;
    if (settingsProvider.isLoaded) _prefill(settings);

    final now = DateTime.now();
    final extra = incomeProvider.monthTotal;
    final manual = double.tryParse(_budget.text.trim().replaceAll(',', '')) ?? 0;
    final savings = double.tryParse(_savings.text.trim().replaceAll(',', '')) ?? 0;
    final limit = _auto ? math.max(0.0, settings.salary + extra - savings) : manual;
    final monthExpenses = expenseProvider.forMonth(now);
    final spent = expenseProvider.total(monthExpenses);
    final byCategory = expenseProvider.byCategory(monthExpenses).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final hasBudget = limit > 0;
    final remaining = limit - spent;

    return Scaffold(
      appBar: AppBar(title: const Text('Budget')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(24)),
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
                  const SizedBox(height: 8),
                  Text(
                    hasBudget ? money(limit, currency) : 'Not set',
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    !hasBudget
                        ? 'Set a limit below to track your spending'
                        : remaining >= 0
                        ? '${money(remaining, currency)} remaining · ${money(spent, currency)} spent'
                        : 'Over budget by ${money(remaining.abs(), currency)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  MiniProgressBar(value: hasBudget ? spent / limit : 0, color: Colors.white, height: 9),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader('Budget settings'),
            const SizedBox(height: 8),
            AppCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto budget from income', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Budget = salary + extra earnings − monthly savings'),
                      value: _auto,
                      onChanged: (value) => setState(() => _auto = value),
                    ),
                    if (_auto)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Calculated budget: ${money(limit, currency)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Salary ${money(settings.salary, currency)} + Extra '
                              '${money(extra, currency)} − Savings ${money(savings, currency)}',
                              style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      TextFormField(
                        controller: _budget,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: 'Monthly budget', prefixText: currencySymbol(currency)),
                        validator: _optionalAmount,
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _savings,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Monthly savings target',
                        prefixText: currencySymbol(currency),
                        helperText: 'Set aside before calculating your budget',
                      ),
                      validator: _optionalAmount,
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Budget alerts', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Notify at 50%, 80% and 100% of budget'),
                      value: _alerts,
                      onChanged: (value) => setState(() => _alerts = value),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: theme.colorScheme.onPrimary),
                            )
                          : const Text('Save budget'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            SectionHeader('Spending this month', actionLabel: money(spent, currency)),
            const SizedBox(height: 8),
            if (monthExpenses.isEmpty)
              const AppCard(
                child: EmptyState(
                  compact: true,
                  icon: Icons.receipt_long_rounded,
                  title: 'Nothing spent yet',
                  message: 'Category breakdown appears here as you add expenses.',
                ),
              )
            else
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < byCategory.length; i++) ...[
                      if (i > 0) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
                      _BudgetCategoryRow(
                        categoryId: byCategory[i].key,
                        amount: byCategory[i].value,
                        total: spent,
                        currency: currency,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetCategoryRow extends StatelessWidget {
  const _BudgetCategoryRow({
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
            CategoryAvatar(category, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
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
