/// 本地音乐库：最近播放与我的收藏，持久化在 SharedPreferences。
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class LibraryController extends ChangeNotifier {
  static const _recentKey = 'recent_tracks';
  static const _likedKey = 'liked_tracks';

  List<Track> _recent = [];
  List<Track> get recent => List.unmodifiable(_recent);

  List<Track> _liked = [];
  List<Track> get liked => List.unmodifiable(_liked);

  static Future<LibraryController> load() async {
    final c = LibraryController();
    final prefs = await SharedPreferences.getInstance();
    c._recent = _decode(prefs.getString(_recentKey));
    c._liked = _decode(prefs.getString(_likedKey));
    return c;
  }

  static List<Track> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final rows = jsonDecode(raw) as List;
      return rows
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  bool isLiked(int id) => _liked.any((t) => t.id == id);

  Future<void> addRecent(Track track) async {
    _recent.removeWhere((t) => t.id == track.id);
    _recent.insert(0, track);
    if (_recent.length > 50) _recent = _recent.sublist(0, 50);
    notifyListeners();
    await _persist();
  }

  Future<void> toggleLike(Track track) async {
    if (isLiked(track.id)) {
      _liked.removeWhere((t) => t.id == track.id);
    } else {
      _liked.insert(0, track);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> clearRecent() async {
    _recent = [];
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _recentKey, jsonEncode(_recent.map((t) => t.toJson()).toList()));
    await prefs.setString(
        _likedKey, jsonEncode(_liked.map((t) => t.toJson()).toList()));
  }
}
