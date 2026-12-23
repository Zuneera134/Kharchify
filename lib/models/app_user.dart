/// Signed-in account (Firebase user or local demo account).
class AppUser {
  const AppUser({required this.uid, required this.email, this.name = '', this.photoUrl});

  final String uid;
  final String email;
  final String name;
  final String? photoUrl;

  String get displayName {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return email.split('@').first;
  }
}
