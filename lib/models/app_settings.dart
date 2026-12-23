import 'app_user.dart';

/// Profile + app preferences + budget configuration, stored in one document
/// at users/{uid}/settings.
class AppSettings {
  const AppSettings({
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.currency,
    required this.themeMode,
    required this.monthlyBudget,
    required this.monthlySavings,
    required this.autoBudget,
    required this.jobTitle,
    required this.salary,
    required this.budgetAlerts,
  });

  final String name;
  final String email;
  final String photoUrl;
  final String currency;

  /// system | light | dark
  final String themeMode;
  final double monthlyBudget;
  final double monthlySavings;
  final bool autoBudget;
  final String jobTitle;
  final double salary;
  final bool budgetAlerts;

  factory AppSettings.defaults(AppUser? user) => AppSettings(
    name: user?.name ?? '',
    email: user?.email ?? '',
    photoUrl: user?.photoUrl ?? '',
    currency: 'PKR',
    themeMode: 'system',
    monthlyBudget: 0,
    monthlySavings: 0,
    autoBudget: true,
    jobTitle: '',
    salary: 0,
    budgetAlerts: true,
  );

  AppSettings copyWith({
    String? name,
    String? email,
    String? photoUrl,
    String? currency,
    String? themeMode,
    double? monthlyBudget,
    double? monthlySavings,
    bool? autoBudget,
    String? jobTitle,
    double? salary,
    bool? budgetAlerts,
  }) => AppSettings(
    name: name ?? this.name,
    email: email ?? this.email,
    photoUrl: photoUrl ?? this.photoUrl,
    currency: currency ?? this.currency,
    themeMode: themeMode ?? this.themeMode,
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
    monthlySavings: monthlySavings ?? this.monthlySavings,
    autoBudget: autoBudget ?? this.autoBudget,
    jobTitle: jobTitle ?? this.jobTitle,
    salary: salary ?? this.salary,
    budgetAlerts: budgetAlerts ?? this.budgetAlerts,
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'photoUrl': photoUrl,
    'currency': currency,
    'themeMode': themeMode,
    'monthlyBudget': monthlyBudget,
    'monthlySavings': monthlySavings,
    'autoBudget': autoBudget,
    'jobTitle': jobTitle,
    'salary': salary,
    'budgetAlerts': budgetAlerts,
  };

  factory AppSettings.fromMap(Map<String, dynamic> map, AppSettings fallback) {
    final name = (map['name'] as String?) ?? '';
    return AppSettings(
      name: name.trim().isEmpty ? fallback.name : name,
      email: ((map['email'] as String?) ?? '').trim().isEmpty ? fallback.email : map['email'] as String,
      photoUrl: (map['photoUrl'] as String?) ?? fallback.photoUrl,
      currency: (map['currency'] as String?) ?? fallback.currency,
      themeMode: (map['themeMode'] as String?) ?? fallback.themeMode,
      monthlyBudget: (map['monthlyBudget'] as num?)?.toDouble() ?? fallback.monthlyBudget,
      monthlySavings: (map['monthlySavings'] as num?)?.toDouble() ?? fallback.monthlySavings,
      autoBudget: (map['autoBudget'] as bool?) ?? fallback.autoBudget,
      jobTitle: (map['jobTitle'] as String?) ?? fallback.jobTitle,
      salary: (map['salary'] as num?)?.toDouble() ?? fallback.salary,
      budgetAlerts: (map['budgetAlerts'] as bool?) ?? fallback.budgetAlerts,
    );
  }
}
