class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.emoji,
    required this.target,
    required this.saved,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String emoji;
  final double target;
  final double saved;
  final DateTime createdAt;

  double get progress => target <= 0 ? 0 : (saved / target).clamp(0.0, 1.0);
  double get remaining => (target - saved).clamp(0.0, double.infinity).toDouble();
  bool get isCompleted => target > 0 && saved >= target;

  Goal copyWith({double? saved}) =>
      Goal(id: id, name: name, emoji: emoji, target: target, saved: saved ?? this.saved, createdAt: createdAt);

  Map<String, dynamic> toMap() => {
    'name': name,
    'emoji': emoji,
    'target': target,
    'saved': saved,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Goal.fromMap(String id, Map<String, dynamic> map) => Goal(
    id: id,
    name: (map['name'] as String?) ?? 'Goal',
    emoji: (map['emoji'] as String?) ?? '🎯',
    target: (map['target'] as num?)?.toDouble() ?? 0,
    saved: (map['saved'] as num?)?.toDouble() ?? 0,
    createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ?? DateTime.now(),
  );
}
