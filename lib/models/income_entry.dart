class IncomeEntry {
  const IncomeEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.createdAt,
  });

  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'title': title,
    'amount': amount,
    'date': date.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory IncomeEntry.fromMap(String id, Map<String, dynamic> map) => IncomeEntry(
    id: id,
    title: (map['title'] as String?) ?? 'Income',
    amount: (map['amount'] as num?)?.toDouble() ?? 0,
    date: DateTime.tryParse((map['date'] as String?) ?? '') ?? DateTime.now(),
    createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ?? DateTime.now(),
  );
}
