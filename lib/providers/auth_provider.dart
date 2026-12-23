import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_service.dart';
import '../models/app_user.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _sub = _service.authStateChanges().listen((user) {
      _user = user;
      _initialized = true;
      notifyListeners();
    });
  }

  final AuthService _service;
  StreamSubscription<AppUser?>? _sub;

  AppUser? _user;
  bool _initialized = false;
  bool _busy = false;
  String? _error;

  AppUser? get user => _user;
  bool get initialized => _initialized;
  bool get busy => _busy;
  String? get error => _error;
  bool get isCloud => _service.isCloud;

  Future<bool> _guard(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (error) {
      _error = authErrorMessage(error);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) => _guard(() async {
    _user = await _service.signIn(email.trim(), password);
  });

  Future<bool> register(String name, String email, String password) => _guard(() async {
    _user = await _service.register(name.trim(), email.trim(), password);
  });

  Future<bool> signInWithGoogle() => _guard(() async {
    _user = await _service.signInWithGoogle();
  });

  Future<bool> sendPasswordReset(String email) => _guard(() => _service.sendPasswordReset(email.trim()));

  Future<bool> signOut() => _guard(() async {
    await _service.signOut();
    _user = null;
  });

  Future<String?> uploadAvatar(Uint8List bytes) async {
    final user = _user;
    if (user == null) return null;
    try {
      return await _service.uploadAvatar(user.uid, bytes);
    } catch (error) {
      _error = 'Could not upload photo: $error';
      notifyListeners();
      return null;
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
