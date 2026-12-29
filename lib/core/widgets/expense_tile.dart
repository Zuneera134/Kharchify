import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../models/expense.dart';
import '../utils/formatters.dart';
import 'common.dart';

class ExpenseListTile extends StatelessWidget {
  const ExpenseListTile({super.key, required this.expense, required this.currency, this.onTap});

  final Expense expense;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final category = categoryById(expense.categoryId);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: CategoryAvatar(category),
      title: Text(expense.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        '${category.name} · ${shortDate(expense.date)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      trailing: Text('-${money(expense.amount, currency)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
    );
  }
}
