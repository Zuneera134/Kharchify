class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    required this.read,
  });

  final String id;
  final String title;
  final String body;

  /// budget | goal | info
  final String type;
  final DateTime createdAt;
  final bool read;

  AppNotification copyWith({bool? read}) =>
      AppNotification(id: id, title: title, body: body, type: type, createdAt: createdAt, read: read ?? this.read);

  Map<String, dynamic> toMap() => {
    'title': title,
    'body': body,
    'type': type,
    'createdAt': createdAt.toIso8601String(),
    'read': read,
  };

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) => AppNotification(
    id: id,
    title: (map['title'] as String?) ?? 'Notification',
    body: (map['body'] as String?) ?? '',
    type: (map['type'] as String?) ?? 'info',
    createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ?? DateTime.now(),
    read: (map['read'] as bool?) ?? false,
  );
}
