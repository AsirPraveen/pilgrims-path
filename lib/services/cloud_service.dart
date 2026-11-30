import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../logic/daily_puzzle.dart';

class LeaderboardEntry {
  const LeaderboardEntry({required this.uid, required this.name, required this.score, required this.emoji});

  final String uid;
  final String name;
  final int score;
  final String emoji;
}

/// Optional online features (progress backup + daily leaderboard).
///
/// Everything here is best-effort: if Firebase is not configured, the device
/// is offline, or the free Spark quota is used up for the day, the game keeps
/// working with local progress only.
class CloudService {
  CloudService._();

  static final CloudService instance = CloudService._();

  bool _ready = false;
  bool get isAvailable => _ready;
  String? get uid => _ready ? FirebaseAuth.instance.currentUser?.uid : null;

  Timer? _debounce;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      final auth = FirebaseAuth.instance;
      if (auth.currentUser == null) {
        await auth.signInAnonymously().timeout(const Duration(seconds: 8));
      }
      _ready = auth.currentUser != null;
    } catch (e) {
      debugPrint('Cloud features disabled: $e');
      _ready = false;
    }
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  /// Fetches the progress backup for this player, if any.
  Future<Map<String, dynamic>?> fetchProgress() async {
    final id = uid;
    if (id == null) return null;
    try {
      final snap = await _userDoc(id).get().timeout(const Duration(seconds: 8));
      return (snap.data()?['progress'] as Map?)?.cast<String, dynamic>();
    } catch (e) {
      debugPrint('fetchProgress failed: $e');
      return null;
    }
  }

  /// Saves progress, debounced so rapid changes cost a single write.
  void saveProgress(Map<String, dynamic> snapshot) {
    final id = uid;
    if (id == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), () async {
      try {
        await _userDoc(id).set({'progress': snapshot, 'updatedAt': FieldValue.serverTimestamp()});
      } catch (e) {
        debugPrint('saveProgress failed: $e');
      }
    });
  }

  CollectionReference<Map<String, dynamic>> _scores(String dateKey) =>
      FirebaseFirestore.instance.collection('daily').doc(dateKey).collection('scores');

  /// Submits today's daily score once (rules forbid overwriting).
  Future<bool> submitDaily(String dateKey, String name, DailyOutcome outcome) async {
    final id = uid;
    if (id == null) return false;
    try {
      await _scores(dateKey).doc(id).set({
        'name': name,
        'score': outcome.score,
        'emoji': outcome.emojiLine,
        'at': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('submitDaily failed: $e');
      return false;
    }
  }

  Future<List<LeaderboardEntry>> topScores(String dateKey, {int limit = 25}) async {
    if (!_ready) return const [];
    final snap = await _scores(dateKey)
        .orderBy('score', descending: true)
        .limit(limit)
        .get()
        .timeout(const Duration(seconds: 8));
    return [
      for (final d in snap.docs)
        LeaderboardEntry(
          uid: d.id,
          name: (d.data()['name'] as String?) ?? 'Pilgrim',
          score: (d.data()['score'] as num?)?.toInt() ?? 0,
          emoji: (d.data()['emoji'] as String?) ?? '',
        ),
    ];
  }
}
