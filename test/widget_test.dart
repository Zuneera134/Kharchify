import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendsmart_firebase/app.dart';
import 'package:spendsmart_firebase/data/bootstrap.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(KharchifyApp(bootstrap: AppBootstrap.local(prefs)));
  await tester.pumpAndSettle();
}

Future<void> _register(WidgetTester tester, {String name = 'Ayesha'}) async {
  await tester.tap(find.text('Create one'));
  await tester.pumpAndSettle();
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), name);
  await tester.enterText(fields.at(1), 'ayesha@example.com');
  await tester.enterText(fields.at(2), 'Passw0rd1');
  await tester.enterText(fields.at(3), 'Passw0rd1');
  final submit = find.widgetWithText(FilledButton, 'Create account');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
  // Creating an account lands back on the sign-in screen.
  expect(find.text('Welcome back'), findsOneWidget);
  final loginFields = find.byType(TextFormField);
  await tester.enterText(loginFields.at(0), 'ayesha@example.com');
  await tester.enterText(loginFields.at(1), 'Passw0rd1');
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pumpAndSettle();
}

Future<void> _signOut(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await tester.pumpAndSettle();
  final signOut = find.widgetWithText(OutlinedButton, 'Sign out');
  await tester.dragUntilVisible(signOut, find.byType(ListView), const Offset(0, -250));
  await tester.pumpAndSettle();
  await tester.tap(signOut);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows login screen with local mode banner', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.textContaining('Local demo mode'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Create one'), findsOneWidget);
  });

  testWidgets('register, add an expense and see it on the dashboard', (tester) async {
    await _pumpApp(tester);
    await _register(tester);

    expect(find.text('Ayesha'), findsWidgets);
    expect(find.text('Monthly budget'), findsOneWidget);
    expect(find.text('Top categories'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Add expense'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '500');
    await tester.enterText(fields.at(1), 'Lunch');
    final save = find.widgetWithText(FilledButton, 'Save expense');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final lunch = find.text('Lunch');
    await tester.scrollUntilVisible(lunch, 250, scrollable: find.byType(Scrollable).first);
    expect(lunch, findsWidgets);
    expect(find.text('-Rs 500'), findsWidgets);

    await tester.tap(find.text('Expenses').last);
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsWidgets);
    expect(find.textContaining('1 records'), findsOneWidget);

    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();
    expect(find.text('Spending by category'), findsOneWidget);
    expect(find.text('Food & Dining'), findsWidgets);
  });

  testWidgets('sign out from More and sign back in with the same account', (tester) async {
    await _pumpApp(tester);
    await _register(tester);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & settings'), findsOneWidget);
    expect(find.text('Local demo mode'), findsOneWidget);

    await _signOut(tester);
    expect(find.text('Welcome back'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ayesha@example.com');
    await tester.enterText(fields.at(1), 'Passw0rd1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly budget'), findsOneWidget);
    expect(find.text('Ayesha'), findsWidgets);
  });

  testWidgets('goals, income, budget, analytics and notifications screens work', (tester) async {
    await _pumpApp(tester);
    await _register(tester);

    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();
    expect(find.text('No spending in this period'), findsOneWidget);

    await tester.tap(find.text('Goals').last);
    await tester.pumpAndSettle();
    expect(find.text('Savings goals'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'New goal'));
    await tester.pumpAndSettle();
    final goalFields = find.byType(TextFormField);
    await tester.enterText(goalFields.at(0), 'New laptop');
    await tester.enterText(goalFields.at(1), '1000');
    await tester.tap(find.widgetWithText(FilledButton, 'Create goal').last);
    await tester.pumpAndSettle();
    expect(find.text('New laptop'), findsOneWidget);

    await tester.tap(find.text('New laptop'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '400');
    final addMoney = find.widgetWithText(FilledButton, 'Add');
    await tester.ensureVisible(addMoney);
    await tester.tap(addMoney);
    await tester.pumpAndSettle();
    expect(find.text('Rs 400 saved'), findsWidgets);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(find.text('Income this month'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '60000');
    final saveIncome = find.widgetWithText(FilledButton, 'Save income details');
    await tester.ensureVisible(saveIncome);
    await tester.tap(saveIncome);
    await tester.pumpAndSettle();
    expect(find.text('Rs 60,000'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.text('Budget settings'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('All caught up'), findsOneWidget);
  });

  testWidgets('login shows a friendly error for a wrong password', (tester) async {
    await _pumpApp(tester);
    await _register(tester);
    await _signOut(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ayesha@example.com');
    await tester.enterText(fields.at(1), 'wrongpass');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
