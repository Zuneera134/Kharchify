import '../models/goal.dart';
import 'collection_provider.dart';

class GoalProvider extends CollectionProvider<Goal> {
  GoalProvider() : super(Goal.fromMap);

  @override
  String get collectionPath => 'goals';

  @override
  void sortItems(List<Goal> items) => items.sort((a, b) => b.createdAt.compareTo(a.createdAt));

  double get totalSaved => items.fold(0.0, (sum, goal) => sum + goal.saved);
  double get totalTarget => items.fold(0.0, (sum, goal) => sum + goal.target);

  Goal? byId(String id) {
    for (final goal in items) {
      if (goal.id == id) return goal;
    }
    return null;
  }

  Future<bool> createGoal({required String name, required String emoji, required double target}) async {
    final goal = Goal(id: '', name: name, emoji: emoji, target: target, saved: 0, createdAt: DateTime.now());
    return await add(goal.toMap()) != null;
  }

  Future<bool> addSavings(Goal goal, double amount) {
    final updated = goal.copyWith(saved: goal.saved + amount);
    return update(goal.id, updated.toMap());
  }
}
