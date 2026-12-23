import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../models/category.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../providers/settings_provider.dart';

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key, this.expense});

  final Expense? expense;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _categoryId;
  late DateTime _date;
  bool _dirty = false;
  bool _saving = false;

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    _title = TextEditingController(text: expense?.title ?? '');
    _amount = TextEditingController(
      text: expense == null
          ? ''
          : (expense.amount == expense.amount.roundToDouble()
                ? expense.amount.toStringAsFixed(0)
                : expense.amount.toString()),
    );
    _note = TextEditingController(text: expense?.note ?? '');
    _categoryId = expense?.categoryId ?? 'food';
    _date = expense?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _markDirty([String? _]) {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dirty = true;
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _dirty = false;
    });
    final provider = context.read<ExpenseProvider>();
    final current = widget.expense;
    final expense = Expense(
      id: current?.id ?? '',
      title: _title.text.trim(),
      categoryId: _categoryId,
      amount: double.parse(_amount.text.trim().replaceAll(',', '')),
      date: _date,
      note: _note.text.trim(),
      createdAt: current?.createdAt ?? DateTime.now(),
    );
    final saved = current == null
        ? await provider.add(expense.toMap()) != null
        : await provider.update(current.id, expense.toMap());
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      showAppSnack(context, current == null ? 'Expense added' : 'Expense updated');
      Navigator.pop(context);
    } else {
      setState(() => _dirty = true);
      showAppSnack(context, provider.error ?? 'Could not save expense');
    }
  }

  Future<void> _delete() async {
    final current = widget.expense;
    if (current == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete expense?',
      message: 'Remove "${current.title}" permanently?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final provider = context.read<ExpenseProvider>();
    final deleted = await provider.delete(current.id);
    if (!mounted) return;
    if (!deleted) {
      showAppSnack(context, provider.error ?? 'Could not delete expense');
      return;
    }
    setState(() => _dirty = false);
    showAppSnack(context, 'Expense deleted');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = context.watch<SettingsProvider>().settings.currency;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final confirmed = await showConfirmDialog(
          context,
          title: 'Discard changes?',
          message: 'Your unsaved expense will be lost.',
          confirmLabel: 'Discard',
          destructive: true,
        );
        if (!mounted) return;
        if (confirmed) {
          setState(() => _dirty = false);
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit expense' : 'Add expense'),
          actions: [
            if (_isEditing)
              IconButton(tooltip: 'Delete expense', onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded)),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _amount,
                    autofocus: !_isEditing,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    onChanged: _markDirty,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(labelText: 'Amount', prefixText: currencySymbol(currency)),
                    validator: (value) {
                      final parsed = double.tryParse((value ?? '').trim().replaceAll(',', ''));
                      if (parsed == null || parsed <= 0) return 'Enter an amount greater than 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    onChanged: _markDirty,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'e.g. Lunch at the cafeteria',
                      prefixIcon: Icon(Icons.edit_outlined),
                    ),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter a title' : null,
                  ),
                  const SizedBox(height: 18),
                  Text('Category', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in categories)
                        ChoiceChip(
                          avatar: Icon(category.icon, size: 16, color: category.color),
                          label: Text(category.name.split(' ').first),
                          selected: _categoryId == category.id,
                          onSelected: (_) => setState(() {
                            _categoryId = category.id;
                            _dirty = true;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('Date', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  AppCard(
                    padding: EdgeInsets.zero,
                    onTap: _pickDate,
                    child: ListTile(
                      leading: const Icon(Icons.calendar_month_rounded),
                      title: Text(dateLabel(_date)),
                      trailing: const Icon(Icons.edit_calendar_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _note,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: _markDirty,
                    decoration: const InputDecoration(labelText: 'Note (optional)', alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? Builder(
                            builder: (context) => SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Theme.of(context).colorScheme.onPrimary,
                              ),
                            ),
                          )
                        : Text(_isEditing ? 'Save changes' : 'Save expense'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
