import 'package:flutter_test/flutter_test.dart';
import 'package:spendsmart_firebase/core/utils/formatters.dart';
import 'package:spendsmart_firebase/models/app_settings.dart';
import 'package:spendsmart_firebase/models/app_user.dart';
import 'package:spendsmart_firebase/models/category.dart';
import 'package:spendsmart_firebase/models/expense.dart';
import 'package:spendsmart_firebase/models/finance.dart';
import 'package:spendsmart_firebase/models/goal.dart';
import 'package:spendsmart_firebase/models/income_entry.dart';

void main() {
  const settings = AppSettings(
    name: 'Ali',
    email: 'ali@example.com',
    photoUrl: '',
    currency: 'PKR',
    themeMode: 'system',
    monthlyBudget: 45000,
    monthlySavings: 5000,
    autoBudget: true,
    jobTitle: 'Developer',
    salary: 60000,
    budgetAlerts: true,
  );

  IncomeEntry earning(String id, double amount, DateTime date) =>
      IncomeEntry(id: id, title: 'Earning', amount: amount, date: date, createdAt: date);

  test('budgetLimit uses auto income minus savings when autoBudget is on', () {
    final now = DateTime(2026, 3, 15);
    final entries = [earning('a', 10000, DateTime(2026, 3, 2)), earning('b', 7000, DateTime(2026, 2, 20))];
    expect(totalMonthlyIncome(settings, entries, now), 70000);
    expect(budgetLimit(settings, entries, now), 65000);
  });

  test('budgetLimit never goes negative and honours manual mode', () {
    final now = DateTime(2026, 3, 15);
    final poor = settings.copyWith(salary: 1000, monthlySavings: 5000);
    expect(budgetLimit(poor, const [], now), 0);
    final manual = settings.copyWith(autoBudget: false);
    expect(budgetLimit(manual, const [], now), 45000);
  });

  test('sameMonth and incomeInMonth ignore other months', () {
    final entries = [
      earning('a', 1000, DateTime(2026, 3, 1)),
      earning('b', 500, DateTime(2026, 3, 31)),
      earning('c', 9000, DateTime(2026, 4, 1)),
    ];
    expect(incomeInMonth(entries, DateTime(2026, 3, 10)), 1500);
    expect(sameMonth(DateTime(2026, 3, 1), DateTime(2026, 3, 31)), isTrue);
    expect(sameMonth(DateTime(2026, 3, 1), DateTime(2025, 3, 1)), isFalse);
  });

  test('AppSettings round-trips through toMap/fromMap', () {
    final restored = AppSettings.fromMap(settings.toMap(), AppSettings.defaults(null));
    expect(restored.name, 'Ali');
    expect(restored.salary, 60000);
    expect(restored.autoBudget, isTrue);
    expect(restored.monthlySavings, 5000);
    expect(restored.jobTitle, 'Developer');
  });

  test('AppSettings.fromMap fills missing fields from the fallback', () {
    final fallback = AppSettings.defaults(const AppUser(uid: 'u1', email: 'sara@example.com', name: 'Sara'));
    final restored = AppSettings.fromMap({'themeMode': 'dark'}, fallback);
    expect(restored.name, 'Sara');
    expect(restored.email, 'sara@example.com');
    expect(restored.currency, 'PKR');
    expect(restored.themeMode, 'dark');
  });

  test('Expense and Goal map parsing handles missing fields', () {
    final expense = Expense.fromMap('e1', {'title': 'Chai', 'amount': 120, 'categoryId': 'food'});
    expect(expense.id, 'e1');
    expect(expense.amount, 120);
    expect(expense.note, '');

    final goal = Goal.fromMap('g1', {'name': 'Laptop', 'target': 100000, 'saved': 25000});
    expect(goal.progress, 0.25);
    expect(goal.remaining, 75000);
    expect(goal.isCompleted, isFalse);
    expect(goal.copyWith(saved: 120000).isCompleted, isTrue);
  });

  test('categoryById falls back to Other', () {
    expect(categoryById('food').name, 'Food & Dining');
    expect(categoryById('unknown').id, 'other');
  });

  test('formatters render money, dates and greetings', () {
    expect(money(1500, 'USD'), r'$1,500');
    expect(money(12.5, 'USD'), r'$12.50');
    expect(money(1500, 'PKR'), 'Rs 1,500');
    expect(money(1500000, 'USD', compact: true), r'$1.5M');
    expect(dateLabel(DateTime(2026, 12, 23)), '23 Dec 2026');
    expect(weekdayLabel(DateTime(2026, 12, 23)), 'Wed');
    expect(monthLabel(DateTime(2026, 12, 23)), 'December 2026');
    expect(greeting(DateTime(2026, 1, 1, 8)), 'Good morning');
    expect(greeting(DateTime(2026, 1, 1, 14)), 'Good afternoon');
    expect(greeting(DateTime(2026, 1, 1, 21)), 'Good evening');
  });
}
