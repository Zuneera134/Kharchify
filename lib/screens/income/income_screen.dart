import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../models/app_settings.dart';
import '../../models/income_entry.dart';
import '../../providers/income_provider.dart';
import '../../providers/settings_provider.dart';
import '../budget/budget_screen.dart';

class IncomeScreen extends StatefulWidget {
  const IncomeScreen({super.key});

  @override
  State<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends State<IncomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _job = TextEditingController();
  final _salary = TextEditingController();
  bool _prefilled = false;
  bool _saving = false;

  @override
  void dispose() {
    _job.dispose();
    _salary.dispose();
    super.dispose();
  }

  String _number(double value) => value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  void _prefill(AppSettings settings) {
    if (_prefilled) return;
    _prefilled = true;
    _job.text = settings.jobTitle;
    _salary.text = settings.salary <= 0 ? '' : _number(settings.salary);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final salary = _salary.text.trim().isEmpty ? 0.0 : parseAmount(_salary.text);
    setState(() => _saving = true);
    final provider = context.read<SettingsProvider>();
    await provider.update((s) => s.copyWith(jobTitle: _job.text.trim(), salary: salary));
    if (!mounted) return;
    setState(() => _saving = false);
    showAppSnack(context, provider.error ?? 'Income details saved');
  }

  Future<void> _addEarning() async {
    final added = await showAppSheet<bool>(context, (_) => const _AddIncomeSheet());
    if (added == true && mounted) showAppSnack(context, 'Earning added');
  }

  Future<void> _delete(IncomeEntry entry) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete earning?',
      message: 'Remove "${entry.title}" from extra earnings?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final provider = context.read<IncomeProvider>();
    final deleted = await provider.delete(entry.id);
    if (!mounted) return;
    showAppSnack(context, deleted ? 'Earning deleted' : provider.error ?? 'Could not delete earning');
  }

  Widget _tile(IncomeEntry entry, String currency) {
    const green = Color(0xFF16A34A);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: green.withValues(alpha: 0.14), shape: BoxShape.circle),
        child: const Icon(Icons.payments_rounded, color: green, size: 20),
      ),
      title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(dateLabel(entry.date), style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('+${money(entry.amount, currency)}', style: const TextStyle(fontWeight: FontWeight.w700, color: green)),
          IconButton(
            tooltip: 'Delete earning',
            onPressed: () => _delete(entry),
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsProvider = context.watch<SettingsProvider>();
    final settings = settingsProvider.settings;
    final income = context.watch<IncomeProvider>();
    final currency = settings.currency;
    if (settingsProvider.isLoaded) _prefill(settings);
    final extra = income.monthTotal;
    final entries = income.items;

    return Scaffold(
      appBar: AppBar(title: const Text('Income')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            heroCard(
              label: 'Income this month',
              value: money(settings.salary + extra, currency),
              subtitle: 'Salary ${money(settings.salary, currency)}  ·  Extra ${money(extra, currency)}',
            ),
            const SizedBox(height: 22),
            const SectionHeader('Job income'),
            const SizedBox(height: 8),
            AppCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _job,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Occupation / job title',
                        hintText: 'e.g. Teaching assistant',
                        prefixIcon: Icon(Icons.work_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _salary,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _save(),
                      decoration: InputDecoration(labelText: 'Monthly salary', prefixText: currencySymbol(currency)),
                      validator: (value) {
                        final text = (value ?? '').trim().replaceAll(',', '');
                        if (text.isEmpty) return null;
                        final parsed = double.tryParse(text);
                        if (parsed == null || parsed < 0) return 'Enter a valid amount';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: buttonLabel(context, _saving, 'Save income details'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            settings.autoBudget
                                ? 'Auto budget is on: monthly budget = salary + extra earnings − savings.'
                                : 'Auto budget is off: set your monthly limit from the Budget screen.',
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetScreen())),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        child: const Text('Open budget settings'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: Text('Extra earnings', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                Text('${money(extra, currency)} this month', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),
            if (entries.isEmpty)
              const AppCard(
                child: EmptyState(
                  compact: true,
                  icon: Icons.payments_outlined,
                  title: 'No extra earnings yet',
                  message: 'Freelance work, tutoring or gifts — add anything beyond your salary.',
                ),
              )
            else
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < entries.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _tile(entries[i], currency),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _addEarning,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add earning'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddIncomeSheet extends StatefulWidget {
  const _AddIncomeSheet();

  @override
  State<_AddIncomeSheet> createState() => _AddIncomeSheetState();
}

class _AddIncomeSheetState extends State<_AddIncomeSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final provider = context.read<IncomeProvider>();
    final ok = await provider.addEntry(title: _title.text.trim(), amount: parseAmount(_amount.text));
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _saving = false);
    showAppSnack(context, provider.error ?? 'Could not add earning');
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<SettingsProvider>().settings.currency;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add earning', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Source / title', hintText: 'e.g. Freelance project'),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter a title' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(labelText: 'Amount', prefixText: currencySymbol(currency)),
              validator: amountValidator,
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: buttonLabel(context, _saving, 'Save earning'),
            ),
          ],
        ),
      ),
    );
  }
}
