import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/daily_puzzle.dart';
import 'content.dart';

/// Player progress. Stored on the device first (works offline, forever);
/// optionally mirrored to Firestore by [CloudService] when Firebase is set up.
class ProgressStore extends ChangeNotifier {
  ProgressStore._(this._prefs);

  static const _key = 'progress_v1';
  final SharedPreferences _prefs;

  final Map<String, int> _stars = {};
  final Map<String, DailyOutcome> _daily = {};
  String? _lastDailyKey;
  int _streak = 0;
  int _bestStreak = 0;
  String _displayName = '';

  /// Called after every change so the cloud mirror can sync (set by main.dart).
  void Function(Map<String, dynamic> snapshot)? onChanged;

  static Future<ProgressStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final store = ProgressStore._(prefs);
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        store._apply(jsonDecode(raw) as Map<String, dynamic>, merge: false);
      } catch (e) {
        debugPrint('Ignoring corrupt progress: $e');
      }
    }
    if (store._displayName.isEmpty) {
      store._displayName = 'Pilgrim ${1000 + Random().nextInt(9000)}';
      store._save(notifyCloud: false);
    }
    return store;
  }

  // ---- Reads ---------------------------------------------------------------

  int starsFor(String levelId) => _stars[levelId] ?? 0;
  int get totalStars => _stars.values.fold(0, (a, b) => a + b);
  String get displayName => _displayName;
  int get bestStreak => _bestStreak;

  /// Current streak, which drops to 0 once a day has been missed.
  int currentStreak(DateTime now) {
    if (_lastDailyKey == null) return 0;
    final today = DailyPuzzle.dateKey(now);
    final yesterday = DailyPuzzle.dateKey(now.subtract(const Duration(days: 1)));
    return (_lastDailyKey == today || _lastDailyKey == yesterday) ? _streak : 0;
  }

  DailyOutcome? dailyFor(String dateKey) => _daily[dateKey];

  /// A level is open when it is the first one or the one before it has a star.
  bool isUnlocked(GameContent content, Level level) {
    final all = content.allLevels;
    final i = all.indexWhere((l) => l.id == level.id);
    return i <= 0 || starsFor(all[i - 1].id) > 0;
  }

  // ---- Writes --------------------------------------------------------------

  void recordLevel(String levelId, int stars) {
    if (stars > starsFor(levelId)) {
      _stars[levelId] = stars;
      _save();
    }
  }

  void recordDaily(DateTime now, DailyOutcome outcome) {
    final today = DailyPuzzle.dateKey(now);
    if (_daily.containsKey(today)) return;
    _daily[today] = outcome;

    final yesterday = DailyPuzzle.dateKey(now.subtract(const Duration(days: 1)));
    _streak = (_lastDailyKey == yesterday) ? _streak + 1 : 1;
    _lastDailyKey = today;
    _bestStreak = max(_bestStreak, _streak);

    // Keep only the most recent 60 days on the device.
    if (_daily.length > 60) {
      final keys = _daily.keys.toList()..sort();
      for (final k in keys.take(_daily.length - 60)) {
        _daily.remove(k);
      }
    }
    _save();
  }

  void setDisplayName(String name) {
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 20) return;
    _displayName = clean;
    _save();
  }

  /// Merges progress pulled from the cloud (e.g. after reinstalling the app).
  void mergeFromCloud(Map<String, dynamic> data) {
    _apply(data, merge: true);
    _save(notifyCloud: false);
  }

  // ---- Serialization -------------------------------------------------------

  Map<String, dynamic> toJson() => {
        'stars': _stars,
        'daily': _daily.map((k, v) => MapEntry(k, v.toJson())),
        'lastDaily': _lastDailyKey,
        'streak': _streak,
        'bestStreak': _bestStreak,
        'name': _displayName,
      };

  void _apply(Map<String, dynamic> j, {required bool merge}) {
    final stars = (j['stars'] as Map?)?.cast<String, dynamic>() ?? {};
    stars.forEach((k, v) => _stars[k] = merge ? max(_stars[k] ?? 0, v as int) : v as int);

    final daily = (j['daily'] as Map?)?.cast<String, dynamic>() ?? {};
    daily.forEach((k, v) => _daily.putIfAbsent(k, () => DailyOutcome.fromJson((v as Map).cast<String, dynamic>())));

    final last = j['lastDaily'] as String?;
    if (!merge || (last != null && (_lastDailyKey == null || last.compareTo(_lastDailyKey!) > 0))) {
      _lastDailyKey = last;
      _streak = (j['streak'] as int?) ?? 0;
    }
    _bestStreak = max(merge ? _bestStreak : 0, (j['bestStreak'] as int?) ?? 0);
    final name = j['name'] as String?;
    if (name != null && name.isNotEmpty && (!merge || _displayName.startsWith('Pilgrim '))) {
      _displayName = name;
    }
  }

  void _save({bool notifyCloud = true}) {
    final snapshot = toJson();
    _prefs.setString(_key, jsonEncode(snapshot));
    notifyListeners();
    if (notifyCloud) onChanged?.call(snapshot);
  }
}
