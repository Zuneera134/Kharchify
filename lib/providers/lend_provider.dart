import '../models/lend_entry.dart';
import 'collection_provider.dart';

/// Reactive lend/borrow ledger. Outstanding totals only count entries that
/// have not been settled yet.
class LendProvider extends CollectionProvider<LendEntry> {
  LendProvider() : super(LendEntry.fromMap);

  @override
  String get collectionPath => 'lends';

  @override
  void sortItems(List<LendEntry> items) => items.sort((a, b) {
    if (a.settled != b.settled) return a.settled ? 1 : -1;
    return b.date.compareTo(a.date);
  });

  double _outstanding(bool lend) =>
      items.where((e) => e.isLend == lend && !e.settled).fold(0.0, (sum, e) => sum + e.amount);

  double get outstandingLent => _outstanding(true);

  double get outstandingBorrowed => _outstanding(false);

  /// Positive when people owe you more than you owe them.
  double get netPosition => outstandingLent - outstandingBorrowed;

  Future<bool> addEntry({required bool lend, required String person, required double amount, String note = ''}) async {
    final entry = LendEntry(
      id: '',
      type: lend ? 'lend' : 'borrow',
      person: person,
      amount: amount,
      note: note,
      date: DateTime.now(),
      settled: false,
      createdAt: DateTime.now(),
    );
    return await add(entry.toMap()) != null;
  }

  Future<bool> settle(LendEntry entry) => update(entry.id, {'settled': true});

  Future<bool> reopen(LendEntry entry) => update(entry.id, {'settled': false});
}
