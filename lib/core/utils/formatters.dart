import 'package:intl/intl.dart';

class CurrencyOption {
  const CurrencyOption(this.code, this.symbol, this.label);
  final String code;
  final String symbol;
  final String label;
}

const currencies = <CurrencyOption>[
  CurrencyOption('PKR', 'Rs ', 'Pakistani Rupee'),
  CurrencyOption('USD', r'$', 'US Dollar'),
  CurrencyOption('EUR', '€', 'Euro'),
];

String currencySymbol(String code) =>
    currencies.firstWhere((c) => c.code == code, orElse: () => currencies.first).symbol;

/// Simple, forgiving email check: something@domain.tld
final _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]{2,}$');

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email';
  if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address';
  return null;
}

/// Sign-up password policy: 8+ chars with upper, lower and a digit.
String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.length < 8) return 'Use at least 8 characters';
  if (!password.contains(RegExp(r'[A-Z]'))) return 'Add an uppercase letter';
  if (!password.contains(RegExp(r'[a-z]'))) return 'Add a lowercase letter';
  if (!password.contains(RegExp(r'\d'))) return 'Add a number';
  return null;
}

/// Display-only currency formatting: values are never converted.
String money(double value, String code, {bool compact = false}) {
  final symbol = currencySymbol(code);
  if (compact && value.abs() >= 1000) {
    final short = value.abs() >= 1000000
        ? '${(value / 1000000).toStringAsFixed(1)}M'
        : '${(value / 1000).toStringAsFixed(1)}K';
    return '$symbol$short';
  }
  final digits = value == value.roundToDouble() ? 0 : 2;
  return NumberFormat.currency(locale: 'en_US', symbol: symbol, decimalDigits: digits).format(value);
}

String dateLabel(DateTime date) => DateFormat('d MMM yyyy').format(date);
String shortDate(DateTime date) => DateFormat('d MMM').format(date);
String weekdayLabel(DateTime date) => DateFormat('EEE').format(date);
String monthLabel(DateTime date) => DateFormat('MMMM yyyy').format(date);
String timeLabel(DateTime date) => DateFormat('d MMM, h:mm a').format(date);

String greeting(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}
