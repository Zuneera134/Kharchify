import 'dart:convert';

import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.color, this.radius = 22});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: Padding(padding: padding, child: child)),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction, this.compact = false});

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 20 : 44, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 52 : 72,
              height: compact ? 52 : 72,
              decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, size: compact ? 26 : 34, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded),
                label: Text(actionLabel!),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 46), padding: const EdgeInsets.symmetric(horizontal: 22)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar(this.category, {super.key, this.size = 42});

  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: category.color.withValues(alpha: 0.16), shape: BoxShape.circle),
      child: Icon(category.icon, color: category.color, size: size * 0.5),
    );
  }
}

class MiniProgressBar extends StatelessWidget {
  const MiniProgressBar({super.key, required this.value, this.color, this.height = 8});

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final barColor = color ?? Theme.of(context).colorScheme.primary;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(value: value.clamp(0.0, 1.0), minHeight: height, color: barColor, backgroundColor: barColor.withValues(alpha: 0.14)),
    );
  }
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, this.photoUrl, required this.name, this.radius = 24});

  final String? photoUrl;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl ?? '';
    ImageProvider? image;
    if (url.startsWith('data:image') && url.contains(',')) {
      try {
        image = MemoryImage(base64Decode(url.split(',').last));
      } catch (_) {}
    } else if (url.startsWith('http')) {
      image = NetworkImage(url);
    }
    final initials = name.trim().isEmpty ? '?' : name.trim().split(RegExp(r'\s+')).take(2).map((w) => w[0].toUpperCase()).join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
      foregroundImage: image,
      onForegroundImageError: image == null ? null : (_, _) {},
      child: Text(
        initials,
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: radius * 0.7, color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

// Shared pieces used across screens ---------------------------------------

// Content of a saving button: spinner while busy, otherwise the label.
Widget buttonLabel(BuildContext context, bool busy, String text) => busy
    ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Theme.of(context).colorScheme.onPrimary))
    : Text(text);

// Parses an amount field, ignoring thousand separators.
double parseAmount(String text) => double.parse(text.trim().replaceAll(',', ''));

String? amountValidator(String? value, {bool allowEmpty = false}) {
  final text = (value ?? '').trim().replaceAll(',', '');
  if (text.isEmpty) return allowEmpty ? null : 'Enter an amount greater than 0';
  final parsed = double.tryParse(text);
  if (parsed == null || parsed <= 0) return 'Enter an amount greater than 0';
  return null;
}

// Green gradient summary card used on Dashboard, Budget and Income.
Widget heroCard({
  required String label,
  String? trailing,
  required String value,
  String? subtitle,
  double? progress,
  VoidCallback? onTap,
  List<Widget> extra = const [],
}) {
  const hint = TextStyle(color: Colors.white70, fontSize: 13);
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x3314532D), blurRadius: 24, offset: Offset(0, 12))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: hint)),
              if (trailing != null) Text(trailing, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
          if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle, style: hint)],
          if (progress != null) ...[const SizedBox(height: 14), MiniProgressBar(value: progress, color: Colors.white, height: 9)],
          ...extra,
        ],
      ),
    ),
  );
}

// Category breakdown row (avatar, name, amount, share bar) used on the
// Dashboard, Budget and Analytics screens.
Widget categoryRow(Category category, double amount, double total, String currency) {
  final share = total <= 0 ? 0.0 : amount / total;
  return Column(
    children: [
      Row(
        children: [
          CategoryAvatar(category, size: 36),
          const SizedBox(width: 12),
          Expanded(child: Text(category.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
          Text(money(amount, currency), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          SizedBox(
            width: 42,
            child: Text('${(share * 100).round()}%', textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ),
        ],
      ),
      const SizedBox(height: 8),
      MiniProgressBar(value: share, color: category.color, height: 6),
    ],
  );
}

void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final compact = FilledButton.styleFrom(minimumSize: const Size(88, 44));
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: destructive ? compact.copyWith(backgroundColor: WidgetStatePropertyAll(scheme.error)) : compact,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

// Bottom sheet that stays above the keyboard.
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SingleChildScrollView(child: builder(ctx)),
    ),
  );
}
