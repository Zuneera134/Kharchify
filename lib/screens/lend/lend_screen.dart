import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../models/lend_entry.dart';
import '../../providers/lend_provider.dart';
import '../../providers/settings_provider.dart';

/// Lend / borrow ledger: track money you gave to or took from friends.
class LendScreen extends StatefulWidget {
  const LendScreen({super.key});

  @override
  State<LendScreen> createState() => _LendScreenState();
}

class _LendScreenState extends State<LendScreen> {
  String _filter = 'all';

  Future<void> _addEntry() async {
    final added = await showAppSheet<bool>(context, (_) => const _AddLendSheet());
    if (added == true && mounted) showAppSnack(context, 'Entry added');
  }

  Future<void> _toggleSettled(LendEntry entry) async {
    final provider = context.read<LendProvider>();
    final ok = await (entry.settled ? provider.reopen(entry) : provider.settle(entry));
    if (!mounted) return;
    showAppSnack(
      context,
      ok ? (entry.settled ? 'Entry reopened' : 'Marked as settled') : (provider.error ?? 'Could not update entry'),
    );
  }

  Future<void> _delete(LendEntry entry) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete entry?',
      message: 'Remove the ${entry.isLend ? 'lent' : 'borrowed'} entry for "${entry.person}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final provider = context.read<LendProvider>();
    final deleted = await provider.delete(entry.id);
    if (!mounted) return;
    showAppSnack(context, deleted ? 'Entry deleted' : (provider.error ?? 'Could not delete entry'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = context.watch<SettingsProvider>().settings.currency;
    final provider = context.watch<LendProvider>();
    final entries = provider.items.where((e) {
      if (_filter == 'lend') return e.isLend;
      if (_filter == 'borrow') return !e.isLend;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Lend & borrow')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          children: [
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    label: 'You lent (open)',
                    amount: money(provider.outstandingLent, currency),
                    color: const Color(0xFF16A34A),
                    icon: Icons.call_made_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    label: 'You borrowed (open)',
                    amount: money(provider.outstandingBorrowed, currency),
                    color: const Color(0xFFCA8A04),
                    icon: Icons.call_received_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.balance_rounded, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.netPosition >= 0
                          ? 'Net: people owe you ${money(provider.netPosition, currency)}'
                          : 'Net: you owe ${money(provider.netPosition.abs(), currency)}',
                      style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              children: [
                for (final (value, label) in [('all', 'All'), ('lend', 'Lent'), ('borrow', 'Borrowed')])
                  ChoiceChip(
                    label: Text(label),
                    selected: _filter == value,
                    onSelected: (_) => setState(() => _filter = value),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              const AppCard(
                child: EmptyState(
                  compact: true,
                  icon: Icons.handshake_rounded,
                  title: 'Nothing here yet',
                  message: 'Lent someone money or borrowed a little? Keep the ledger tidy.',
                ),
              )
            else
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < entries.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _LendTile(
                        entry: entries[i],
                        currency: currency,
                        onToggleSettled: () => _toggleSettled(entries[i]),
                        onDelete: () => _delete(entries[i]),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEntry,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add entry'),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.amount, required this.color, required this.icon});

  final String label;
  final String amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _LendTile extends StatelessWidget {
  const _LendTile({required this.entry, required this.currency, required this.onToggleSettled, required this.onDelete});

  final LendEntry entry;
  final String currency;
  final VoidCallback onToggleSettled;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = entry.isLend ? const Color(0xFF16A34A) : const Color(0xFFCA8A04);
    final subtitle = [
      if (entry.note.isNotEmpty) entry.note,
      dateLabel(entry.date),
      if (entry.settled) 'settled',
    ].join(' · ');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
        child: Icon(entry.isLend ? Icons.call_made_rounded : Icons.call_received_rounded, color: color, size: 20),
      ),
      title: Text(
        entry.person,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: FontWeight.w600, decoration: entry.settled ? TextDecoration.lineThrough : null),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${entry.isLend ? '+' : '-'}${money(entry.amount, currency)}',
            style: TextStyle(fontWeight: FontWeight.w700, color: entry.settled ? theme.colorScheme.outline : color),
          ),
          PopupMenuButton<String>(
            tooltip: 'Entry actions',
            onSelected: (value) => value == 'delete' ? onDelete() : onToggleSettled(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'settle', child: Text(entry.settled ? 'Reopen' : 'Mark as settled')),
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: theme.colorScheme.error)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddLendSheet extends StatefulWidget {
  const _AddLendSheet();

  @override
  State<_AddLendSheet> createState() => _AddLendSheetState();
}

class _AddLendSheetState extends State<_AddLendSheet> {
  final _formKey = GlobalKey<FormState>();
  final _person = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _lend = true;
  bool _saving = false;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final provider = context.read<LendProvider>();
    final ok = await provider.addEntry(
      lend: _lend,
      person: _person.text.trim(),
      amount: double.parse(_amount.text.trim().replaceAll(',', '')),
      note: _note.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _saving = false);
    showAppSnack(context, provider.error ?? 'Could not add entry');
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
            Text('New entry', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('I lent')),
                ButtonSegment(value: false, label: Text('I borrowed')),
              ],
              selected: {_lend},
              onSelectionChanged: (selection) => setState(() => _lend = selection.first),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _person,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Person',
                hintText: 'e.g. Ahmed',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: 'Amount', prefixText: currencySymbol(currency)),
              validator: (value) {
                final parsed = double.tryParse((value ?? '').trim().replaceAll(',', ''));
                if (parsed == null || parsed <= 0) return 'Enter an amount greater than 0';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(labelText: 'Note (optional)', hintText: 'e.g. lunch split'),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: theme.colorScheme.onPrimary),
                    )
                  : const Text('Save entry'),
            ),
          ],
        ),
      ),
    );
  }
}
