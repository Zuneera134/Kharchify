import 'app_settings.dart';
import 'income_entry.dart';

bool sameMonth(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;

double incomeInMonth(List<IncomeEntry> entries, DateTime month) =>
    entries.where((e) => sameMonth(e.date, month)).fold(0.0, (sum, e) => sum + e.amount);

double totalMonthlyIncome(AppSettings settings, List<IncomeEntry> extraEntries, DateTime now) =>
    settings.salary + incomeInMonth(extraEntries, now);

/// Manual budget, or income − monthly savings when auto-budget is enabled.
double budgetLimit(AppSettings settings, List<IncomeEntry> extraEntries, DateTime now) {
  if (!settings.autoBudget) return settings.monthlyBudget;
  return (totalMonthlyIncome(settings, extraEntries, now) - settings.monthlySavings)
      .clamp(0.0, double.infinity)
      .toDouble();
}
