class AppUser {
  const AppUser({required this.uid, required this.email, this.name = '', this.photoUrl});

  final String uid;
  final String email;
  final String name;
  final String? photoUrl;

  String get displayName {
    final n = name.trim();
    return n.isNotEmpty ? n : email.split('@').first;
  }
}
