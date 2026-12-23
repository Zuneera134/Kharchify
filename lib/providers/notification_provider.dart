import '../core/utils/formatters.dart';
import '../data/backend.dart';
import '../models/app_notification.dart';
import 'collection_provider.dart';

class NotificationProvider extends CollectionProvider<AppNotification> {
  NotificationProvider() : super(AppNotification.fromMap);

  @override
  String get collectionPath => 'notifications';

  @override
  void sortItems(List<AppNotification> items) => items.sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int get unreadCount => items.where((n) => !n.read).length;

  String? _monthKey;
  final Set<int> _alerted = {};
  bool _baselineSet = false;

  @override
  void bind(Backend? backend) {
    _monthKey = null;
    _alerted.clear();
    _baselineSet = false;
    super.bind(backend);
  }

  Future<bool> markRead(AppNotification notification) =>
      notification.read ? Future.value(true) : update(notification.id, notification.copyWith(read: true).toMap());

  Future<void> markAllRead() async {
    for (final notification in items.where((n) => !n.read)) {
      await update(notification.id, notification.copyWith(read: true).toMap());
    }
  }

  Future<bool> addAlert({required String title, required String body, String type = 'info'}) {
    final alert = AppNotification(id: '', title: title, body: body, type: type, createdAt: DateTime.now(), read: false);
    return add(alert.toMap()).then((id) => id != null);
  }

  /// Adds a notification when spending crosses 50%, 80% or 100% of the
  /// monthly budget. The first evaluation per month only records the baseline
  /// so existing data does not spam alerts on app start.
  Future<void> evaluateBudgetAlert({
    required double spent,
    required double limit,
    required String currency,
    required bool enabled,
    required DateTime now,
  }) async {
    final key = '${now.year}-${now.month}';
    if (_monthKey != key) {
      _monthKey = key;
      _alerted.clear();
      _baselineSet = false;
    }
    if (!enabled || limit <= 0) return;
    final percent = spent / limit * 100;
    const thresholds = [50, 80, 100];
    if (!_baselineSet) {
      for (final threshold in thresholds) {
        if (percent >= threshold) _alerted.add(threshold);
      }
      _baselineSet = true;
      return;
    }
    int? crossed;
    for (final threshold in thresholds) {
      if (percent >= threshold && !_alerted.contains(threshold)) {
        _alerted.add(threshold);
        crossed = threshold;
      }
    }
    if (crossed == null) return;
    final title = crossed >= 100 ? 'Budget exceeded' : '$crossed% of budget used';
    final body =
        'You have spent ${money(spent, currency)} of your '
        '${money(limit, currency)} monthly budget.';
    await addAlert(title: title, body: body, type: 'budget');
  }
}
