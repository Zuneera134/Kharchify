import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/backend.dart';

/// Shared reactive list backed by a [Backend] collection. Handles binding to
/// the signed-in user, live stream updates, error reporting and CRUD writes.
abstract class CollectionProvider<T> extends ChangeNotifier {
  CollectionProvider(this._fromMap);

  final T Function(String id, Map<String, dynamic> data) _fromMap;

  String get collectionPath;

  Backend? _backend;
  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  List<T> _items = const [];
  bool _loaded = false;
  String? _error;

  List<T> get items => _items;
  bool get isLoaded => _loaded;
  String? get error => _error;

  void bind(Backend? backend) {
    _sub?.cancel();
    _sub = null;
    _backend = backend;
    _items = const [];
    _loaded = false;
    _error = null;
    if (backend == null) {
      notifyListeners();
      return;
    }
    _sub = backend
        .watchCollection(collectionPath)
        .listen(
          (rows) {
            final next = rows.map((row) {
              final id = row['id'] as String? ?? '';
              final map = Map<String, dynamic>.from(row)..remove('id');
              return _fromMap(id, map);
            }).toList();
            sortItems(next);
            _items = next;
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

  void sortItems(List<T> items) {}

  Future<String?> add(Map<String, dynamic> data) async {
    final backend = _backend;
    if (backend == null) return null;
    try {
      return await backend.addDoc(collectionPath, data);
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> update(String id, Map<String, dynamic> data) async {
    final backend = _backend;
    if (backend == null) return false;
    try {
      await backend.setDoc('$collectionPath/$id', data);
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> delete(String id) async {
    final backend = _backend;
    if (backend == null) return false;
    try {
      await backend.deleteDoc('$collectionPath/$id');
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
