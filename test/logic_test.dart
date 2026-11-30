import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilgrims_path/data/content.dart';
import 'package:pilgrims_path/logic/daily_puzzle.dart';
import 'package:pilgrims_path/logic/verse_tokens.dart';

import 'test_content.dart';

void main() {
  final content = loadTestContent();

  group('content integrity', () {
    test('ids are unique in every file', () {
      for (final name in ['verses', 'events', 'characters']) {
        final list = (jsonDecode(File('assets/content/$name.json').readAsStringSync()) as Map).values.last as List;
        final ids = list.map((e) => (e as Map)['id']).toList();
        expect(ids.toSet().length, ids.length, reason: 'duplicate id in $name.json');
      }
    });

    test('every level references existing content', () {
      for (final level in content.allLevels) {
        for (final id in level.verseIds) {
          expect(content.verses.containsKey(id), isTrue, reason: '${level.id}: verse $id');
        }
        for (final id in level.characterIds) {
          expect(content.characters.containsKey(id), isTrue, reason: '${level.id}: character $id');
        }
        for (final id in level.eventIds) {
          expect(content.events.containsKey(id), isTrue, reason: '${level.id}: event $id');
        }
        final itemCount = switch (level.type) {
          LevelType.restore => level.verseIds.length,
          LevelType.whoami => level.characterIds.length,
          LevelType.timeline => level.eventIds.length,
        };
        expect(itemCount, greaterThanOrEqualTo(3), reason: '${level.id} has too little content');
      }
    });

    test('level ids are unique and every character has 4 clues', () {
      final ids = content.allLevels.map((l) => l.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final c in content.characters.values) {
        expect(c.clues.length, 4, reason: c.id);
      }
    });
  });

  group('daily puzzle', () {
    test('is identical for the same day and differs across days', () {
      final a = DailyPuzzle.forDay(content, 42);
      final b = DailyPuzzle.forDay(content, 42);
      final c = DailyPuzzle.forDay(content, 43);
      expect(a.verse.id, b.verse.id);
      expect(a.blankIndexes, b.blankIndexes);
      expect(a.bank, b.bank);
      expect(a.verse.id == c.verse.id && a.blankIndexes == c.blankIndexes, isFalse);
    });

    test('every day for a year is playable', () {
      for (var day = 1; day <= 366; day++) {
        final p = DailyPuzzle.forDay(content, day);
        expect(p.blankIndexes.length, inInclusiveRange(3, DailyPuzzle.maxBlanks), reason: 'day $day ${p.verse.id}');
        // Every hidden word must be in the bank.
        for (final i in p.blankIndexes) {
          expect(p.bank.any((w) => DailyPuzzle.matches(w, p.tokens[i].word)), isTrue);
        }
        expect(p.bank.length, p.blankIndexes.length + DailyPuzzle.decoyCount);
      }
    });

    test('no verse repeats before the pool is exhausted', () {
      final n = content.verses.length;
      final seen = {for (var d = 1; d <= n; d++) DailyPuzzle.forDay(content, d).verse.id};
      expect(seen.length, n);
    });

    test('day numbering starts at 1 on 1 Jan 2026', () {
      expect(DailyPuzzle.dayNumberFor(DateTime(2026, 1, 1, 23, 59)), 1);
      expect(DailyPuzzle.dayNumberFor(DateTime(2026, 11, 30)), 334);
      expect(DailyPuzzle.dateKey(DateTime(2026, 3, 7)), '2026-03-07');
    });

    test('scoring and share text', () {
      const o = DailyOutcome(
        dayNumber: 7,
        verseRef: 'Psalm 23:1',
        results: [BlankResult.firstTry, BlankResult.afterMistake, BlankResult.firstTry, BlankResult.failed],
      );
      expect(o.score, 63); // (2+1+2+0)/8
      expect(o.solved, isFalse);
      expect(o.emojiLine, '🟩🟨🟩🟥');
      expect(o.shareText('https://x.app'), contains('#7'));
      expect(DailyOutcome.fromJson(o.toJson()).results, o.results);
    });
  });

  group('verse tokens', () {
    test('splits punctuation from words', () {
      final t = VerseToken.parse('LORD;');
      expect(t.word, 'LORD');
      expect(t.suffix, ';');
      expect(VerseToken.parse("father's").word, "father's");
    });

    test('fragments rebuild the original verse', () {
      for (final v in content.verses.values) {
        final f = splitIntoFragments(v.text);
        expect(f.join(' '), v.text.split(RegExp(r'\s+')).join(' '));
        expect(f.length, greaterThanOrEqualTo(2), reason: v.id);
      }
    });

    test('stars', () {
      expect(starsForMistakes(0), 3);
      expect(starsForMistakes(2), 2);
      expect(starsForMistakes(5), 1);
    });
  });
}
