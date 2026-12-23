/// One entry in the lend/borrow ledger. [type] is `lend` (you gave money) or
/// `borrow` (you took money); [settled] marks it as returned/settled.
class LendEntry {
  const LendEntry({
    required this.id,
    required this.type,
    required this.person,
    required this.amount,
    required this.note,
    required this.date,
    required this.settled,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String person;
  final double amount;
  final String note;
  final DateTime date;
  final bool settled;
  final DateTime createdAt;

  bool get isLend => type == 'lend';

  Map<String, dynamic> toMap() => {
    'type': type,
    'person': person,
    'amount': amount,
    'note': note,
    'date': date.toIso8601String(),
    'settled': settled,
    'createdAt': createdAt.toIso8601String(),
  };

  factory LendEntry.fromMap(String id, Map<String, dynamic> map) => LendEntry(
    id: id,
    type: (map['type'] as String?) == 'borrow' ? 'borrow' : 'lend',
    person: (map['person'] as String?) ?? 'Someone',
    amount: (map['amount'] as num?)?.toDouble() ?? 0,
    note: (map['note'] as String?) ?? '',
    date: DateTime.tryParse((map['date'] as String?) ?? '') ?? DateTime.now(),
    settled: (map['settled'] as bool?) ?? false,
    createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ?? DateTime.now(),
  );
}
