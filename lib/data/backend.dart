import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Small per-user store: paths live under users/{uid} (Firestore) or a
// UID-prefixed key space (local mode).
abstract class Backend {
  Stream<Map<String, dynamic>?> watchDoc(String path);
  Stream<List<Map<String, dynamic>>> watchCollection(String path);
  Future<void> setDoc(String path, Map<String, dynamic> data);
  Future<String> addDoc(String path, Map<String, dynamic> data);
  Future<void> deleteDoc(String path);
}

class FirestoreBackend implements Backend {
  FirestoreBackend(this.uid);

  final String uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Firestore needs an even number of segments, so single-part paths go to meta/.
  DocumentReference<Map<String, dynamic>> _doc(String path) => _db.doc('users/$uid/${path.contains('/') ? path : 'meta/$path'}');

  CollectionReference<Map<String, dynamic>> _col(String path) => _db.collection('users/$uid/$path');

  @override
  Stream<Map<String, dynamic>?> watchDoc(String path) => _doc(path).snapshots().map((snap) => snap.exists ? snap.data() : null);

  @override
  Stream<List<Map<String, dynamic>>> watchCollection(String path) =>
      _col(path).snapshots().map((snap) => [for (final doc in snap.docs) {...doc.data(), 'id': doc.id}]);

  @override
  Future<void> setDoc(String path, Map<String, dynamic> data) => _doc(path).set(data, SetOptions(merge: true));

  @override
  Future<String> addDoc(String path, Map<String, dynamic> data) async {
    final ref = _col(path).doc();
    await ref.set(data);
    return ref.id;
  }

  @override
  Future<void> deleteDoc(String path) => _doc(path).delete();
}

// Local demo mode: data lives in SharedPreferences as JSON with a change stream.
class LocalBackend implements Backend {
  LocalBackend(this.uid, this._prefs);

  final String uid;
  final SharedPreferences _prefs;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final Random _random = Random();

  String _key(String path) => 'ss_local_data:$uid:$path';

  Map<String, dynamic>? _read(String path) {
    final raw = _prefs.getString(_key(path));
    return raw == null ? null : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  List<Map<String, dynamic>> _readCollection(String path) {
    final prefix = _key('$path/');
    final rows = <Map<String, dynamic>>[];
    for (final key in _prefs.getKeys().where((k) => k.startsWith(prefix))) {
      final raw = _prefs.getString(key);
      if (raw != null) rows.add({...Map<String, dynamic>.from(jsonDecode(raw) as Map), 'id': key.substring(prefix.length)});
    }
    return rows;
  }

  Future<void> _write(String path, Map<String, dynamic> data) async {
    await _prefs.setString(_key(path), jsonEncode(data));
    _changes.add(null);
  }

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  @override
  Stream<Map<String, dynamic>?> watchDoc(String path) => _watch(() => _read(path));

  @override
  Stream<List<Map<String, dynamic>>> watchCollection(String path) => _watch(() => _readCollection(path));

  @override
  Future<void> setDoc(String path, Map<String, dynamic> data) => _write(path, {...?_read(path), ...data});

  @override
  Future<String> addDoc(String path, Map<String, dynamic> data) async {
    final id = DateTime.now().microsecondsSinceEpoch.toRadixString(36) + _random.nextInt(1 << 20).toRadixString(36);
    await _write('$path/$id', data);
    return id;
  }

  @override
  Future<void> deleteDoc(String path) async {
    await _prefs.remove(_key(path));
    _changes.add(null);
  }
}
