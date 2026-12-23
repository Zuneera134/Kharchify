import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../models/goal.dart';
import '../../providers/goal_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/settings_provider.dart';

const _goalEmojis = ['🎯', '💻', '✈️', '🚗', '🏠', '🎓', '📱', '🎁'];

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  Future<void> _create(BuildContext context) async {
    final created = await showAppSheet<bool>(context, (_) => const _CreateGoalSheet());
    if (created == true && context.mounted) showAppSnack(context, 'Goal created');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<GoalProvider>();
    final currency = context.watch<SettingsProvider>().settings.currency;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Savings goals',
                        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${provider.items.length} goals · '
                        '${money(provider.totalSaved, currency)} saved',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _create(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New goal'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (provider.items.isNotEmpty) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Total progress', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${money(provider.totalSaved, currency)} / '
                            '${money(provider.totalTarget, currency)}',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    MiniProgressBar(
                      value: provider.totalTarget <= 0 ? 0 : provider.totalSaved / provider.totalTarget,
                      height: 9,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (!provider.isLoaded)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (provider.items.isEmpty)
              EmptyState(
                icon: Icons.flag_rounded,
                title: 'No goals yet',
                message: 'Create a savings goal and watch your progress grow.',
                actionLabel: 'Create goal',
                onAction: () => _create(context),
              )
            else
              for (final goal in provider.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _GoalCard(goal: goal, currency: currency),
                ),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, required this.currency});

  final Goal goal;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const success = Color(0xFF16A34A);
    return AppCard(
      onTap: () => showAppSheet<void>(context, (_) => _GoalSheet(goalId: goal.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(goal.emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      goal.isCompleted ? 'Goal achieved 🎉' : '${money(goal.remaining, currency)} to go',
                      style: TextStyle(
                        fontSize: 12,
                        color: goal.isCompleted ? success : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${(goal.progress * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          MiniProgressBar(value: goal.progress, color: goal.isCompleted ? success : null, height: 8),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${money(goal.saved, currency)} saved',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Target ${money(goal.target, currency)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreateGoalSheet extends StatefulWidget {
  const _CreateGoalSheet();

  @override
  State<_CreateGoalSheet> createState() => _CreateGoalSheetState();
}

class _CreateGoalSheetState extends State<_CreateGoalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _target = TextEditingController();
  String _emoji = _goalEmojis.first;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final goals = context.read<GoalProvider>();
    final ok = await goals.createGoal(
      name: _name.text.trim(),
      emoji: _emoji,
      target: double.parse(_target.text.trim().replaceAll(',', '')),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _saving = false);
    showAppSnack(context, goals.error ?? 'Could not create goal');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = context.watch<SettingsProvider>().settings.currency;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New savings goal', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final emoji in _goalEmojis)
                  ChoiceChip(
                    label: Text(emoji, style: const TextStyle(fontSize: 18)),
                    selected: _emoji == emoji,
                    onSelected: (_) => setState(() => _emoji = emoji),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Goal name', hintText: 'e.g. New laptop'),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter a goal name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _target,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(labelText: 'Target amount', prefixText: currencySymbol(currency)),
              validator: (value) {
                final parsed = double.tryParse((value ?? '').trim().replaceAll(',', ''));
                if (parsed == null || parsed <= 0) return 'Enter a target greater than 0';
                return null;
              },
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    )
                  : const Text('Create goal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalSheet extends StatefulWidget {
  const _GoalSheet({required this.goalId});

  final String goalId;

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  final _amount = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _add(Goal goal, double raw, String currency) async {
    if (_busy) return;
    final amount = raw > goal.remaining ? goal.remaining : raw;
    if (amount <= 0) return;
    setState(() => _busy = true);
    final goals = context.read<GoalProvider>();
    final expenses = context.read<ExpenseProvider>();
    final notifications = context.read<NotificationProvider>();
    final ok = await addGoalSavings(goals, expenses, goal, amount);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      showAppSnack(context, goals.error ?? 'Could not add money');
      return;
    }
    _amount.clear();
    if (goal.saved + amount >= goal.target) {
      await notifications.addAlert(title: 'Goal achieved 🎉', body: '"${goal.name}" is fully funded!', type: 'goal');
      if (mounted) showAppSnack(context, 'Goal completed! 🎉');
    } else {
      showAppSnack(context, 'Added ${money(amount, currency)} to ${goal.name}');
    }
  }

  Future<void> _delete(Goal goal) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete goal?',
      message: 'Remove "${goal.name}" and its saved progress?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final goals = context.read<GoalProvider>();
    final deleted = await goals.delete(goal.id);
    if (!mounted) return;
    if (!deleted) {
      showAppSnack(context, goals.error ?? 'Could not delete goal');
      return;
    }
    showAppSnack(context, 'Goal deleted');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = context.watch<GoalProvider>().byId(widget.goalId);
    final currency = context.watch<SettingsProvider>().settings.currency;
    if (goal == null) return const SizedBox.shrink();
    const success = Color(0xFF16A34A);
    const quickAmounts = [500.0, 1000.0, 2500.0, 5000.0];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(goal.emoji, style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(goal.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Text(
                '${(goal.progress * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 16),
          MiniProgressBar(value: goal.progress, color: goal.isCompleted ? success : null, height: 10),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${money(goal.saved, currency)} saved',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Target ${money(goal.target, currency)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (goal.isCompleted)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.emoji_events_rounded, color: success),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Goal completed! This target is fully funded.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Text('Add money', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'Amount', prefixText: currencySymbol(currency)),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                          final value = double.tryParse(_amount.text.trim().replaceAll(',', ''));
                          if (value != null && value > 0) {
                            _add(goal, value, currency);
                          }
                        },
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                  child: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amount in quickAmounts)
                  ActionChip(
                    label: Text('+ ${money(amount, currency)}'),
                    onPressed: _busy ? null : () => _add(goal, amount, currency),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'This amount is deducted from this month’s budget.',
              style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _busy ? null : () => _delete(goal),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Delete goal'),
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          ),
        ],
      ),
    );
  }
}
