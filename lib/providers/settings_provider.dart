import 'dart:async';

import 'package:flutter/material.dart';

import '../data/backend.dart';
import '../models/app_settings.dart';
import '../models/app_user.dart';

/// Profile, preferences and budget configuration (users/{uid}/settings).
class SettingsProvider extends ChangeNotifier {
  Backend? _backend;
  StreamSubscription<Map<String, dynamic>?>? _sub;
  AppSettings _settings = AppSettings.defaults(null);
  bool _loaded = false;
  String? _error;

  AppSettings get settings => _settings;
  bool get isLoaded => _loaded;
  String? get error => _error;

  ThemeMode get themeMode => switch (_settings.themeMode) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  void bind(Backend? backend, AppUser? user) {
    _sub?.cancel();
    _sub = null;
    _backend = backend;
    final fallback = AppSettings.defaults(user);
    _settings = fallback;
    _loaded = backend == null;
    _error = null;
    notifyListeners();
    if (backend == null) return;
    _sub = backend
        .watchDoc('settings')
        .listen(
          (data) {
            _settings = data == null ? fallback : AppSettings.fromMap(data, fallback);
            _loaded = true;
            _error = null;
            notifyListeners();
          },
          onError: (Object error) {
            _error = error.toString();
            _loaded = true;
            notifyListeners();
          },
        );
  }

  Future<void> save(AppSettings next) async {
    _settings = next;
    notifyListeners();
    final backend = _backend;
    if (backend == null) return;
    try {
      await backend.setDoc('settings', next.toMap());
    } catch (error) {
      _error = error.toString();
      notifyListeners();
    }
  }

  Future<void> update(AppSettings Function(AppSettings current) transform) => save(transform(_settings));

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
