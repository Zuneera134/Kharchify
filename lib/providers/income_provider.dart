import '../models/finance.dart';
import '../models/income_entry.dart';
import 'collection_provider.dart';

class IncomeProvider extends CollectionProvider<IncomeEntry> {
  IncomeProvider() : super(IncomeEntry.fromMap);

  @override
  String get collectionPath => 'incomes';

  @override
  void sortItems(List<IncomeEntry> items) => items.sort((a, b) => b.date.compareTo(a.date));

  double get totalAll => items.fold(0.0, (sum, entry) => sum + entry.amount);

  double get monthTotal => incomeInMonth(items, DateTime.now());

  Future<bool> addEntry({required String title, required double amount}) async {
    final entry = IncomeEntry(id: '', title: title, amount: amount, date: DateTime.now(), createdAt: DateTime.now());
    return await add(entry.toMap()) != null;
  }
}
