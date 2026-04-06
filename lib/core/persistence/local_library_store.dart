import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// Offline JSON persistence for library, reading positions, and annotation sync
/// simulation. Replace backing store with SQLite/Hive later if datasets grow.
class LocalLibraryStore {
  LocalLibraryStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kRecent = 'udr_recent_paths';
  static const _kPositions = 'udr_positions_v1';
  static const _kAnnotations = 'udr_annotations_v1';
  static const _kSyncMirror = 'udr_sync_mirror_v1';

  static Future<LocalLibraryStore> open() async {
    final p = await SharedPreferences.getInstance();
    return LocalLibraryStore(p);
  }

  List<String> recentFiles() {
    return _prefs.getStringList(_kRecent) ?? [];
  }

  Future<void> touchRecent(String path) async {
    final list = recentFiles().where((e) => e != path).toList();
    list.insert(0, path);
    if (list.length > 40) {
      list.removeRange(40, list.length);
    }
    await _prefs.setStringList(_kRecent, list);
  }

  Map<String, dynamic> positions() {
    final raw = _prefs.getString(_kPositions);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> savePosition(
    String path, {
    int? pdfPage,
    double? scrollOffset,
  }) async {
    final map = positions();
    map[_normalize(path)] = {
      if (pdfPage != null) 'pdfPage': pdfPage,
      if (scrollOffset != null) 'scroll': scrollOffset,
    };
    await _prefs.setString(_kPositions, jsonEncode(map));
  }

  Map<String, dynamic> annotationsByFile() {
    final raw = _prefs.getString(_kAnnotations);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> saveAnnotations(Map<String, dynamic> all) async {
    await _prefs.setString(_kAnnotations, jsonEncode(all));
  }

  /// Second "device" snapshot for local sync simulation.
  Future<void> writeSyncMirror(Map<String, dynamic> mirror) async {
    await _prefs.setString(_kSyncMirror, jsonEncode(mirror));
  }

  Map<String, dynamic>? readSyncMirror() {
    final raw = _prefs.getString(_kSyncMirror);
    if (raw == null) return null;
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  String _normalize(String path) => p.normalize(path).toLowerCase();
}
