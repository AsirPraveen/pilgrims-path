import 'dart:math';

import '../data/content.dart';
import 'verse_tokens.dart';

/// The Daily Verse puzzle is generated on-device from the date, so every
/// player worldwide gets the same puzzle without any server or Cloud Function.
class DailyPuzzle {
  DailyPuzzle._({
    required this.dayNumber,
    required this.verse,
    required this.tokens,
    required this.blankIndexes,
    required this.bank,
  });

  static final DateTime epoch = DateTime.utc(2026, 1, 1);
  static const maxBlanks = 5;
  static const decoyCount = 3;
  static const lives = 3;

  /// Puzzle number, counted from [epoch] (puzzle #1 on 1 Jan 2026).
  final int dayNumber;
  final Verse verse;
  final List<VerseToken> tokens;

  /// Indexes into [tokens] that are hidden, in reading order.
  final List<int> blankIndexes;

  /// Shuffled word chips: the hidden words plus a few decoys.
  final List<String> bank;

  static int dayNumberFor(DateTime localNow) {
    final today = DateTime.utc(localNow.year, localNow.month, localNow.day);
    return today.difference(epoch).inDays + 1;
  }

  /// Date key used for storage and the leaderboard, e.g. `2026-11-30`.
  static String dateKey(DateTime localNow) =>
      '${localNow.year.toString().padLeft(4, '0')}-${localNow.month.toString().padLeft(2, '0')}-${localNow.day.toString().padLeft(2, '0')}';

  factory DailyPuzzle.forDay(GameContent content, int dayNumber) {
    // A fixed shuffle of all verses; walking through it day by day means no
    // verse repeats until the whole pool has been used.
    final ids = content.verses.keys.toList()..sort();
    final order = seededShuffle(ids, 7331);
    final verse = content.verses[order[(dayNumber - 1) % order.length]]!;

    final rnd = Random(dayNumber * 7919);
    final tokens = tokenize(verse.text);

    final candidates = [
      for (var i = 0; i < tokens.length; i++)
        if (isGoodBlank(tokens[i].word)) i,
    ];
    // Short verses with few good words: fall back to any word of 3+ letters.
    if (candidates.length < 3) {
      for (var i = 0; i < tokens.length; i++) {
        if (tokens[i].word.length >= 3 && !candidates.contains(i)) candidates.add(i);
      }
    }
    candidates.shuffle(rnd);
    final blanks = candidates.take(maxBlanks).toList()..sort();

    final hidden = blanks.map((i) => tokens[i].word).toList();
    final hiddenLower = hidden.map((w) => w.toLowerCase()).toSet();

    // Decoys come from other verses so they sound "biblical" too.
    final decoyPool = <String>{};
    for (final v in content.verses.values) {
      if (v.id == verse.id) continue;
      for (final t in tokenize(v.text)) {
        if (isGoodBlank(t.word) && !hiddenLower.contains(t.word.toLowerCase())) {
          decoyPool.add(t.word);
        }
      }
    }
    final decoys = (decoyPool.toList()..sort()..shuffle(rnd)).take(decoyCount);

    final bank = [...hidden, ...decoys]..shuffle(rnd);

    return DailyPuzzle._(
      dayNumber: dayNumber,
      verse: verse,
      tokens: tokens,
      blankIndexes: blanks,
      bank: bank,
    );
  }

  static bool matches(String a, String b) => a.toLowerCase() == b.toLowerCase();
}

/// Outcome of one hidden word.
enum BlankResult { firstTry, afterMistake, failed }

class DailyOutcome {
  const DailyOutcome({required this.dayNumber, required this.results, required this.verseRef});

  final int dayNumber;
  final List<BlankResult> results;
  final String verseRef;

  bool get solved => !results.contains(BlankResult.failed);

  /// Score out of 100.
  int get score {
    if (results.isEmpty) return 0;
    var pts = 0;
    for (final r in results) {
      pts += switch (r) {
        BlankResult.firstTry => 2,
        BlankResult.afterMistake => 1,
        BlankResult.failed => 0,
      };
    }
    return (pts * 100 / (results.length * 2)).round();
  }

  String get emojiLine => results
      .map((r) => switch (r) {
            BlankResult.firstTry => '🟩',
            BlankResult.afterMistake => '🟨',
            BlankResult.failed => '🟥',
          })
      .join();

  String shareText(String appUrl) =>
      "Pilgrim's Path · Daily Verse #$dayNumber\n$emojiLine  $score/100\n$verseRef\n$appUrl";

  Map<String, dynamic> toJson() => {
        'day': dayNumber,
        'ref': verseRef,
        'r': results.map((r) => r.index).toList(),
      };

  factory DailyOutcome.fromJson(Map<String, dynamic> j) => DailyOutcome(
        dayNumber: j['day'] as int,
        verseRef: j['ref'] as String,
        results: (j['r'] as List).map((i) => BlankResult.values[i as int]).toList(),
      );
}
