import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/expense_tile.dart';
import '../../models/category.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../providers/settings_provider.dart';
import 'expense_form_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _categoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openForm([Expense? expense]) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseFormScreen(expense: expense)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final currency = context.watch<SettingsProvider>().settings.currency;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final monthTotal = provider.totalForMonth(now);
    final filtersActive = _query.trim().isNotEmpty || _categoryId != null;
    final expenses = provider.filter(query: _query, categoryId: _categoryId);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Expenses', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    '${provider.items.length} records · ${money(monthTotal, currency)} this month',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search title or note',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _categoryId == null,
                      onSelected: (_) => setState(() => _categoryId = null),
                    ),
                  ),
                  for (final category in categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(category.icon, size: 16, color: category.color),
                        label: Text(category.name.split(' ').first),
                        selected: _categoryId == category.id,
                        onSelected: (_) =>
                            setState(() => _categoryId = _categoryId == category.id ? null : category.id),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: !provider.isLoaded
                  ? const Center(child: CircularProgressIndicator())
                  : expenses.isEmpty
                  ? EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: filtersActive ? 'No matching expenses' : 'No expenses yet',
                      message: filtersActive
                          ? 'Try a different search or clear the filters.'
                          : 'Tap the Expense button to add your first record.',
                      actionLabel: filtersActive ? null : 'Add expense',
                      onAction: filtersActive ? null : _openForm,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                      itemCount: expenses.length,
                      itemBuilder: (context, index) {
                        final expense = expenses[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Dismissible(
                            key: ValueKey(expense.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 22),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.error,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                            ),
                            confirmDismiss: (_) => showConfirmDialog(
                              context,
                              title: 'Delete expense?',
                              message: 'Remove "${expense.title}" permanently?',
                              confirmLabel: 'Delete',
                              destructive: true,
                            ),
                            onDismissed: (_) async {
                              final expensesProvider = context.read<ExpenseProvider>();
                              final deleted = await expensesProvider.delete(expense.id);
                              if (context.mounted) {
                                showAppSnack(
                                  context,
                                  deleted ? 'Expense deleted' : expensesProvider.error ?? 'Could not delete expense',
                                );
                              }
                            },
                            child: AppCard(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ExpenseListTile(
                                expense: expense,
                                currency: currency,
                                onTap: () => _openForm(expense),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
