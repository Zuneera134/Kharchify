import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendsmart_firebase/data/auth_service.dart';
import 'package:spendsmart_firebase/data/backend.dart';
import 'package:spendsmart_firebase/data/bootstrap.dart';
import 'package:spendsmart_firebase/models/expense.dart';
import 'package:spendsmart_firebase/providers/expense_provider.dart';
import 'package:spendsmart_firebase/providers/goal_provider.dart';
import 'package:spendsmart_firebase/providers/income_provider.dart';
import 'package:spendsmart_firebase/providers/lend_provider.dart';
import 'package:spendsmart_firebase/providers/notification_provider.dart';
import 'package:spendsmart_firebase/providers/settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('LocalAuthService', () {
    test('register, sign in, sign out and google demo account', () async {
      final auth = LocalAuthService(prefs);
      expect(auth.isCloud, isFalse);
      expect(auth.currentUser, isNull);

      final created = await auth.register('Ali', 'Ali@Example.com', 'secret1');
      expect(created?.uid, 'local:ali@example.com');
      expect(auth.currentUser?.name, 'Ali');

      await auth.signOut();
      expect(auth.currentUser, isNull);

      expect(() => auth.signIn('ali@example.com', 'wrong-pass'), throwsA(isA<AuthException>()));
      final signedIn = await auth.signIn('ali@example.com', 'secret1');
      expect(signedIn?.name, 'Ali');

      await auth.signOut();
      final google = await auth.signInWithGoogle();
      expect(google?.email, 'demo.student@gmail.com');
      expect(google?.name, 'Demo Student');

      await expectLater(auth.register('Ali', 'ali@example.com', 'secret1'), throwsA(isA<AuthException>()));
    });

    test('authErrorMessage maps exceptions to friendly text', () {
      expect(authErrorMessage(const AuthException('Custom')), 'Custom');
      expect(authErrorMessage(StateError('x')), 'Something went wrong. Please try again.');
    });
  });

  group('Local mode providers', () {
    test('settings provider persists and streams changes', () async {
      final backend = LocalBackend('u1', prefs);
      final settings = SettingsProvider();
      settings.bind(backend, null);
      await pumpEventQueue();
      expect(settings.isLoaded, isTrue);
      expect(settings.settings.currency, 'PKR');

      await settings.update((s) => s.copyWith(currency: 'USD', salary: 50000));
      await pumpEventQueue();
      expect(settings.settings.currency, 'USD');

      final reread = SettingsProvider();
      reread.bind(LocalBackend('u1', prefs), null);
      await pumpEventQueue();
      expect(reread.settings.currency, 'USD');
      expect(reread.settings.salary, 50000);
      expect(reread.themeMode.name, 'light');
    });

    test('expense provider supports add, update, delete, filter and totals', () async {
      final backend = LocalBackend('u1', prefs);
      final expenses = ExpenseProvider();
      expenses.bind(backend);
      await pumpEventQueue();
      expect(expenses.isLoaded, isTrue);
      expect(expenses.items, isEmpty);

      final now = DateTime.now();
      final id = await expenses.add(
        Expense(
          id: '',
          title: 'Lunch',
          categoryId: 'food',
          amount: 500,
          date: now,
          note: 'cafeteria',
          createdAt: now,
        ).toMap(),
      );
      expect(id, isNotNull);
      await pumpEventQueue();

      final id2 = await expenses.add(
        Expense(
          id: '',
          title: 'Bus card',
          categoryId: 'transport',
          amount: 250,
          date: now.subtract(const Duration(days: 2)),
          createdAt: now,
        ).toMap(),
      );
      expect(id2, isNotNull);
      await pumpEventQueue();

      expect(expenses.items.length, 2);
      expect(expenses.items.first.title, 'Lunch');
      expect(expenses.totalForMonth(now), 750);
      expect(expenses.byCategory(expenses.items)['food'], 500);
      expect(expenses.filter(query: 'bus').single.id, id2);
      expect(expenses.filter(categoryId: 'food').single.id, id);
      expect(expenses.filter(query: 'cafeteria').length, 1);
      expect(expenses.last7Days(now).reduce((a, b) => a + b), 750);

      final updated = Expense(
        id: id!,
        title: 'Lunch with friends',
        categoryId: 'fun',
        amount: 800,
        date: now,
        note: '',
        createdAt: now,
      );
      expect(await expenses.update(id, updated.toMap()), isTrue);
      await pumpEventQueue();
      expect(expenses.items.first.amount, 800);
      expect(expenses.items.first.title, 'Lunch with friends');

      expect(await expenses.delete(id2!), isTrue);
      await pumpEventQueue();
      expect(expenses.items.length, 1);
    });

    test('goal and income providers create and update records', () async {
      final backend = LocalBackend('u2', prefs);
      final goals = GoalProvider();
      final incomes = IncomeProvider();
      goals.bind(backend);
      incomes.bind(backend);
      await pumpEventQueue();

      expect(await goals.createGoal(name: 'Laptop', emoji: '💻', target: 1000), isTrue);
      await pumpEventQueue();
      final goal = goals.items.single;
      expect(goal.progress, 0);

      expect(await goals.addSavings(goal, 400), isTrue);
      await pumpEventQueue();
      expect(goals.items.single.saved, 400);
      expect(goals.totalSaved, 400);
      expect(goals.totalTarget, 1000);

      expect(await incomes.addEntry(title: 'Freelance', amount: 5000), isTrue);
      await pumpEventQueue();
      expect(incomes.items.length, 1);
      expect(incomes.monthTotal, 5000);
      expect(incomes.totalAll, 5000);
    });

    test('lend provider tracks outstanding amounts until settled', () async {
      final backend = LocalBackend('u4', prefs);
      final lends = LendProvider();
      lends.bind(backend);
      await pumpEventQueue();
      expect(lends.isLoaded, isTrue);
      expect(lends.items, isEmpty);

      expect(await lends.addEntry(lend: true, person: 'Ahmed', amount: 1000, note: 'lunch split'), isTrue);
      expect(await lends.addEntry(lend: false, person: 'Sara', amount: 400), isTrue);
      await pumpEventQueue();
      expect(lends.items.length, 2);
      expect(lends.outstandingLent, 1000);
      expect(lends.outstandingBorrowed, 400);
      expect(lends.netPosition, 600);
      expect(lends.items.map((e) => e.person), containsAll(['Ahmed', 'Sara']));

      final lent = lends.items.firstWhere((e) => e.isLend);
      expect(await lends.settle(lent), isTrue);
      await pumpEventQueue();
      expect(lends.outstandingLent, 0);
      expect(lends.netPosition, -400);
      expect(lends.items.first.settled, isFalse); // settled entries sink to the bottom
      expect(lends.items.last.settled, isTrue);

      expect(await lends.reopen(lends.items.last), isTrue);
      await pumpEventQueue();
      expect(lends.outstandingLent, 1000);
    });

    test('notification provider raises budget alerts once per threshold', () async {
      final backend = LocalBackend('u3', prefs);
      final notifications = NotificationProvider();
      notifications.bind(backend);
      await pumpEventQueue();

      final now = DateTime.now();
      Future<void> evaluate(double spent) async {
        await notifications.evaluateBudgetAlert(spent: spent, limit: 4000, currency: 'USD', enabled: true, now: now);
        await pumpEventQueue();
      }

      await evaluate(0); // baseline
      expect(notifications.items, isEmpty);

      await evaluate(2100);
      expect(notifications.items.length, 1);
      expect(notifications.items.first.title, '50% of budget used');
      expect(notifications.unreadCount, 1);

      await evaluate(2400); // still in the same band: no duplicate alert
      expect(notifications.items.length, 1);

      await evaluate(4400); // jumps past 80% and 100%
      expect(notifications.items.length, 2);
      expect(notifications.items.first.title, 'Budget exceeded');
      expect(notifications.items.first.type, 'budget');

      await notifications.markRead(notifications.items.first);
      await pumpEventQueue();
      expect(notifications.unreadCount, 1);
      await notifications.markAllRead();
      await pumpEventQueue();
      expect(notifications.unreadCount, 0);

      await notifications.evaluateBudgetAlert(spent: 9000, limit: 4000, currency: 'USD', enabled: false, now: now);
      await pumpEventQueue();
      expect(notifications.items.length, 2);
    });

    test('bootstrap local exposes an unconfigured cloud flag', () async {
      final bootstrap = AppBootstrap.local(prefs);
      expect(bootstrap.cloud, isFalse);
      expect(bootstrap.authService, isA<LocalAuthService>());
      final backend = await bootstrap.backendFor('local:a@b.com');
      expect(backend, isA<LocalBackend>());
    });
  });
}
