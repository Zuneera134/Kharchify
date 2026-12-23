import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import 'auth_service.dart';
import 'backend.dart';

/// Decides at startup whether Firebase is configured. With real options the
/// app runs in cloud mode; with the placeholder options it falls back to a
/// fully working local demo mode (SharedPreferences + local accounts).
class AppBootstrap {
  AppBootstrap._({required this.prefs, required this.authService, required this.cloud, this.initError});

  final SharedPreferences prefs;
  final AuthService authService;
  final bool cloud;
  final String? initError;

  static bool _looksConfigured(FirebaseOptions o) =>
      o.apiKey.isNotEmpty && !o.apiKey.startsWith('REPLACE_') && !o.projectId.startsWith('REPLACE_');

  static Future<AppBootstrap> init() async {
    final prefs = await SharedPreferences.getInstance();
    final options = DefaultFirebaseOptions.currentPlatform;
    if (!_looksConfigured(options)) {
      return AppBootstrap._(prefs: prefs, authService: LocalAuthService(prefs), cloud: false);
    }
    try {
      await Firebase.initializeApp(options: options);
      if (kIsWeb) {
        try {
          FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
        } catch (_) {
          // Multi-tab web setups can reject persistence; cloud sync still works.
        }
      }
      return AppBootstrap._(prefs: prefs, authService: FirebaseAuthService(), cloud: true);
    } catch (error) {
      debugPrint('Firebase init failed, using local mode: $error');
      return AppBootstrap._(
        prefs: prefs,
        authService: LocalAuthService(prefs),
        cloud: false,
        initError: error.toString(),
      );
    }
  }

  /// Test helper: local mode with injected SharedPreferences.
  factory AppBootstrap.local(SharedPreferences prefs) =>
      AppBootstrap._(prefs: prefs, authService: LocalAuthService(prefs), cloud: false);

  Future<Backend> backendFor(String uid) async => cloud ? FirestoreBackend(uid) : LocalBackend(uid, prefs);
}
