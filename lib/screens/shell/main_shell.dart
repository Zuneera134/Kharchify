import 'package:flutter/material.dart';

import '../analytics/analytics_screen.dart';
import '../expenses/expense_form_screen.dart';
import '../expenses/expenses_screen.dart';
import '../goals/goals_screen.dart';
import '../home/dashboard_screen.dart';
import '../more/more_screen.dart';

/// Bottom-navigation shell. IndexedStack keeps each tab's scroll/search state
/// alive while switching between them.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onSelectTab: _select),
          const ExpensesScreen(),
          const AnalyticsScreen(),
          const GoalsScreen(),
          const MoreScreen(),
        ],
      ),
      floatingActionButton: _index == 4
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'voiceExpense',
                  tooltip: 'Add by voice',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ExpenseFormScreen(listenOnOpen: true)),
                  ),
                  child: const Icon(Icons.mic_rounded),
                ),
                const SizedBox(width: 12),
                FloatingActionButton.extended(
                  heroTag: 'addExpense',
                  onPressed: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseFormScreen())),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Expense'),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag_rounded),
            label: 'Goals',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
