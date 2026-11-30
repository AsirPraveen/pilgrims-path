// Prints which date shows which Daily Verse, and the hidden words.
// Mirrors DailyPuzzle.forDay (lib/logic/daily_puzzle.dart) without Flutter.
// Run: dart run design/daily_lookup.dart [days]
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pilgrims_path/logic/verse_tokens.dart';

void main(List<String> args) {
  final days = args.isEmpty ? 60 : int.parse(args.first);
  final verses = {
    for (final v in (jsonDecode(File('assets/content/verses.json').readAsStringSync())['verses'] as List))
      v['id'] as String: v['text'] as String,
  };
  final ids = verses.keys.toList()..sort();
  final order = seededShuffle(ids, 7331);
  final epoch = DateTime.utc(2026, 1, 1);

  for (var day = 1; day <= days; day++) {
    final id = order[(day - 1) % order.length];
    final rnd = Random(day * 7919);
    final tokens = tokenize(verses[id]!);
    final candidates = [
      for (var i = 0; i < tokens.length; i++)
        if (isGoodBlank(tokens[i].word)) i,
    ];
    if (candidates.length < 3) {
      for (var i = 0; i < tokens.length; i++) {
        if (tokens[i].word.length >= 3 && !candidates.contains(i)) candidates.add(i);
      }
    }
    candidates.shuffle(rnd);
    final blanks = candidates.take(5).toList()..sort();
    final date = epoch.add(Duration(days: day - 1)).toIso8601String().substring(0, 10);
    print('$date  #$day  $id  ${blanks.map((i) => tokens[i].word).join(' | ')}');
  }
}
