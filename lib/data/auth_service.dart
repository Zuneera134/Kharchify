import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

String authErrorMessage(Object error) {
  if (error is AuthException) return error.message;
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return 'Google sign-in was cancelled.';
      case 'operation-not-allowed':
        return 'Enable this sign-in method in the Firebase Console first.';
      default:
        return error.message ?? 'Authentication failed.';
    }
  }
  if (error is GoogleSignInException) {
    return 'Google sign-in was cancelled or unavailable.';
  }
  return 'Something went wrong. Please try again.';
}

abstract class AuthService {
  bool get isCloud;
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;
  Future<AppUser?> signIn(String email, String password);
  Future<AppUser?> register(String name, String email, String password);
  Future<AppUser?> signInWithGoogle();
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
  Future<String> uploadAvatar(String uid, Uint8List bytes);
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _googleReady = false;

  @override
  bool get isCloud => true;

  AppUser? _map(User? user) {
    if (user == null) return null;
    return AppUser(uid: user.uid, email: user.email ?? '', name: user.displayName ?? '', photoUrl: user.photoURL);
  }

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<AppUser?> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    return _map(cred.user);
  }

  @override
  Future<AppUser?> register(String name, String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await cred.user?.updateDisplayName(name);
    return _map(cred.user) == null
        ? null
        : AppUser(uid: cred.user!.uid, email: cred.user!.email ?? email, name: name, photoUrl: cred.user!.photoURL);
  }

  @override
  Future<AppUser?> signInWithGoogle() async {
    if (kIsWeb) {
      final cred = await _auth.signInWithPopup(GoogleAuthProvider());
      return _map(cred.user);
    }
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      const serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
      await google.initialize(serverClientId: serverClientId.isEmpty ? null : serverClientId);
      _googleReady = true;
    }
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const AuthException('Google did not return an ID token.');
    }
    final cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
    return _map(cred.user);
  }

  @override
  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email);

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<String> uploadAvatar(String uid, Uint8List bytes) async {
    final ref = FirebaseStorage.instance.ref('avatars/$uid.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }
}

/// Local demo accounts stored in SharedPreferences. Passwords are stored in
/// plain text on the device — this mode is for demos only, not production.
class LocalAuthService implements AuthService {
  LocalAuthService(this._prefs);

  final SharedPreferences _prefs;
  final StreamController<AppUser?> _controller = StreamController<AppUser?>.broadcast();

  static const _accountsKey = 'ss_local_accounts';
  static const _sessionKey = 'ss_local_session';
  static const _demoGoogleEmail = 'demo.student@gmail.com';

  @override
  bool get isCloud => false;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield currentUser;
    yield* _controller.stream;
  }

  Map<String, dynamic> _accounts() {
    final raw = _prefs.getString(_accountsKey);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> _saveAccounts(Map<String, dynamic> accounts) => _prefs.setString(_accountsKey, jsonEncode(accounts));

  String _uidFor(String email) => 'local:${email.toLowerCase()}';

  @override
  AppUser? get currentUser {
    final email = _prefs.getString(_sessionKey);
    if (email == null) return null;
    final account = _accounts()[email];
    if (account == null) return null;
    final map = Map<String, dynamic>.from(account as Map);
    return AppUser(uid: _uidFor(email), email: email, name: (map['name'] as String?) ?? '');
  }

  Future<AppUser?> _startSession(String email) async {
    await _prefs.setString(_sessionKey, email);
    final user = currentUser;
    _controller.add(user);
    return user;
  }

  @override
  Future<AppUser?> signIn(String email, String password) async {
    final key = email.toLowerCase();
    final account = _accounts()[key];
    if (account == null) {
      throw const AuthException('No local account found for this email.');
    }
    final map = Map<String, dynamic>.from(account as Map);
    if ((map['password'] as String?) != password) {
      throw const AuthException('Incorrect email or password.');
    }
    return _startSession(key);
  }

  @override
  Future<AppUser?> register(String name, String email, String password) async {
    final key = email.toLowerCase();
    final accounts = _accounts();
    if (accounts.containsKey(key)) {
      throw const AuthException('An account with this email already exists.');
    }
    accounts[key] = {'name': name, 'password': password};
    await _saveAccounts(accounts);
    return _startSession(key);
  }

  @override
  Future<AppUser?> signInWithGoogle() async {
    final accounts = _accounts();
    accounts.putIfAbsent(_demoGoogleEmail, () => {'name': 'Demo Student', 'password': 'google'});
    await _saveAccounts(accounts);
    return _startSession(_demoGoogleEmail);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (!_accounts().containsKey(email.toLowerCase())) {
      throw const AuthException('No local account found for this email.');
    }
  }

  @override
  Future<void> signOut() async {
    await _prefs.remove(_sessionKey);
    _controller.add(null);
  }

  @override
  Future<String> uploadAvatar(String uid, Uint8List bytes) async => 'data:image/jpeg;base64,${base64Encode(bytes)}';
}
