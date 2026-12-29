class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.amount,
    required this.date,
    this.note = '',
    required this.createdAt,
  });

  final String id;
  final String title;
  final String categoryId;
  final double amount;
  final DateTime date;
  final String note;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'title': title,
    'categoryId': categoryId,
    'amount': amount,
    'date': date.toIso8601String(),
    'note': note,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Expense.fromMap(String id, Map<String, dynamic> map) => Expense(
    id: id,
    title: map['title'] ?? 'Expense',
    categoryId: map['categoryId'] ?? 'other',
    amount: (map['amount'] as num?)?.toDouble() ?? 0,
    date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
    note: map['note'] ?? '',
    createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
  );
}
