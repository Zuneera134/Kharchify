import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/bootstrap.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/settings_provider.dart';
import '../budget/budget_screen.dart';
import '../income/income_screen.dart';
import '../notifications/notifications_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final controller = TextEditingController(text: settings.settings.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!context.mounted || name == null) return;
    if (name.isEmpty) {
      showAppSnack(context, 'Name cannot be empty');
      return;
    }
    await settings.update((s) => s.copyWith(name: name));
    if (context.mounted) showAppSnack(context, 'Name updated');
  }

  Future<void> _pickAvatar(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final settings = context.read<SettingsProvider>();
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, imageQuality: 75);
    if (file == null || !context.mounted) return;
    final bytes = await file.readAsBytes();
    final url = await auth.uploadAvatar(bytes);
    if (!context.mounted) return;
    if (url == null) {
      showAppSnack(context, auth.error ?? 'Photo upload failed');
      return;
    }
    await settings.update((s) => s.copyWith(photoUrl: url));
    if (context.mounted) showAppSnack(context, 'Profile photo updated');
  }

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in anytime — your data stays in your account.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.signOut();
    if (!ok && context.mounted) showAppSnack(context, auth.error ?? 'Sign out failed');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final settings = settingsProvider.settings;
    final unread = context.watch<NotificationProvider>().unreadCount;
    final bootstrap = context.read<AppBootstrap>();
    final name = settings.name.trim().isNotEmpty ? settings.name.trim() : (auth.user?.displayName ?? 'Student');
    final isDark = theme.brightness == Brightness.dark;
    final badgeText = auth.isCloud
        ? (isDark ? const Color(0xFFB7E86B) : const Color(0xFF14532D))
        : (isDark ? const Color(0xFFD9F36A) : const Color(0xFF52700A));
    final badgeBg = auth.isCloud
        ? (isDark ? const Color(0xFF4CAF50) : const Color(0xFF16A34A))
        : const Color(0xFFB7DA1B);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
          children: [
            Text('Profile & settings', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            AppCard(
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _pickAvatar(context),
                    child: Stack(
                      children: [
                        AppAvatar(photoUrl: settings.photoUrl, name: name, radius: 30),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.cardTheme.color ?? Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt_rounded, size: 11, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          settings.email.isNotEmpty ? settings.email : (auth.user?.email ?? ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeBg.withValues(alpha: isDark ? 0.2 : 0.22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            auth.isCloud ? 'Firebase cloud sync' : 'Local demo mode',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: badgeText),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit name',
                    onPressed: () => _editName(context),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
            if (bootstrap.initError != null && !auth.isCloud) ...[
              const SizedBox(height: 10),
              Text(
                'Firebase could not start, so the app switched to local mode.',
                style: TextStyle(fontSize: 12, color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 22),
            Text('Money', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.payments_rounded),
                    title: const Text('Income'),
                    subtitle: const Text('Salary and extra earnings'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomeScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.savings_rounded),
                    title: const Text('Budget'),
                    subtitle: const Text('Monthly limit, savings and alerts'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_none_rounded),
                    title: const Text('Notifications'),
                    subtitle: Text(unread > 0 ? '$unread unread alerts' : 'No unread alerts'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text('Appearance', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Theme', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'system', label: Text('System')),
                      ButtonSegment(value: 'light', label: Text('Light')),
                      ButtonSegment(value: 'dark', label: Text('Dark')),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (selection) =>
                        settingsProvider.update((s) => s.copyWith(themeMode: selection.first)),
                  ),
                  const SizedBox(height: 18),
                  const Text('Display currency', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in currencies)
                        ChoiceChip(
                          label: Text('${option.code} (${option.symbol.trim()})'),
                          selected: settings.currency == option.code,
                          onSelected: (_) => settingsProvider.update((s) => s.copyWith(currency: option.code)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Display only — recorded amounts are not converted.',
                    style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: auth.busy ? null : () => _signOut(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                'Kharchify · Firebase edition · v1.0.0',
                style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
