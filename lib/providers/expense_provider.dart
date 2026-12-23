import '../models/expense.dart';
import '../models/finance.dart';
import 'collection_provider.dart';

class ExpenseProvider extends CollectionProvider<Expense> {
  ExpenseProvider() : super(Expense.fromMap);

  @override
  String get collectionPath => 'expenses';

  @override
  void sortItems(List<Expense> items) => items.sort((a, b) {
    final byDate = b.date.compareTo(a.date);
    return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
  });

  double total(Iterable<Expense> list) => list.fold(0.0, (sum, expense) => sum + expense.amount);

  List<Expense> forMonth(DateTime month) => items.where((e) => sameMonth(e.date, month)).toList();

  double totalForMonth(DateTime month) => total(forMonth(month));

  List<Expense> inRange(DateTime start, DateTime end) =>
      items.where((e) => !e.date.isBefore(start) && e.date.isBefore(end)).toList();

  Map<String, double> byCategory(Iterable<Expense> list) {
    final totals = <String, double>{};
    for (final expense in list) {
      totals[expense.categoryId] = (totals[expense.categoryId] ?? 0) + expense.amount;
    }
    return totals;
  }

  /// Totals for the last seven days, oldest first (index 6 is today).
  List<double> last7Days(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));
    final days = List<double>.filled(7, 0);
    for (final expense in items) {
      final day = DateTime(expense.date.year, expense.date.month, expense.date.day);
      final index = day.difference(start).inDays;
      if (index >= 0 && index < 7) days[index] += expense.amount;
    }
    return days;
  }

  List<Expense> filter({String query = '', String? categoryId}) {
    final needle = query.trim().toLowerCase();
    return items.where((expense) {
      if (categoryId != null && expense.categoryId != categoryId) return false;
      if (needle.isEmpty) return true;
      return expense.title.toLowerCase().contains(needle) || expense.note.toLowerCase().contains(needle);
    }).toList();
  }
}
