import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// All game content ships inside the app (assets/content/*.json), so the game
/// works fully offline and costs nothing in Firestore reads.

class Verse {
  const Verse({required this.id, required this.chapter, required this.ref, required this.text});

  final String id;
  final int chapter;
  final String ref;
  final String text;

  factory Verse.fromJson(Map<String, dynamic> j) => Verse(
        id: j['id'] as String,
        chapter: j['chapter'] as int,
        ref: j['ref'] as String,
        text: j['text'] as String,
      );
}

class BibleEvent {
  const BibleEvent({required this.id, required this.title, required this.ref, required this.emoji});

  final String id;
  final String title;
  final String ref;
  final String emoji;

  factory BibleEvent.fromJson(Map<String, dynamic> j) => BibleEvent(
        id: j['id'] as String,
        title: j['title'] as String,
        ref: j['ref'] as String,
        emoji: j['emoji'] as String,
      );
}

class Character {
  const Character({required this.id, required this.name, required this.ref, required this.clues});

  final String id;
  final String name;
  final String ref;
  final List<String> clues;

  factory Character.fromJson(Map<String, dynamic> j) => Character(
        id: j['id'] as String,
        name: j['name'] as String,
        ref: j['ref'] as String,
        clues: (j['clues'] as List).cast<String>(),
      );
}

enum LevelType { restore, whoami, timeline }

class Level {
  const Level({
    required this.id,
    required this.type,
    required this.title,
    required this.chapterId,
    this.verseIds = const [],
    this.characterIds = const [],
    this.eventIds = const [],
  });

  final String id;
  final LevelType type;
  final String title;
  final int chapterId;
  final List<String> verseIds;
  final List<String> characterIds;

  /// Event ids in the CORRECT chronological order.
  final List<String> eventIds;

  factory Level.fromJson(Map<String, dynamic> j, int chapterId) => Level(
        id: j['id'] as String,
        type: LevelType.values.byName(j['type'] as String),
        title: j['title'] as String,
        chapterId: chapterId,
        verseIds: (j['verses'] as List?)?.cast<String>() ?? const [],
        characterIds: (j['characters'] as List?)?.cast<String>() ?? const [],
        eventIds: (j['events'] as List?)?.cast<String>() ?? const [],
      );
}

class Chapter {
  const Chapter({
    required this.id,
    required this.title,
    required this.books,
    required this.emoji,
    required this.levels,
  });

  final int id;
  final String title;
  final String books;
  final String emoji;
  final List<Level> levels;

  factory Chapter.fromJson(Map<String, dynamic> j) {
    final id = j['id'] as int;
    return Chapter(
      id: id,
      title: j['title'] as String,
      books: j['books'] as String,
      emoji: j['emoji'] as String,
      levels: (j['levels'] as List).map((l) => Level.fromJson(l as Map<String, dynamic>, id)).toList(),
    );
  }
}

class GameContent {
  GameContent({
    required this.translation,
    required List<Verse> verses,
    required List<BibleEvent> events,
    required List<Character> characters,
    required this.chapters,
  })  : verses = {for (final v in verses) v.id: v},
        events = {for (final e in events) e.id: e},
        characters = {for (final c in characters) c.id: c};

  final String translation;
  final Map<String, Verse> verses;
  final Map<String, BibleEvent> events;
  final Map<String, Character> characters;
  final List<Chapter> chapters;

  /// Every level across all chapters, in play order.
  late final List<Level> allLevels = [for (final c in chapters) ...c.levels];

  static Future<GameContent> load() async {
    Future<Map<String, dynamic>> read(String name) async =>
        jsonDecode(await rootBundle.loadString('assets/content/$name.json')) as Map<String, dynamic>;

    final results = await Future.wait([read('verses'), read('events'), read('characters'), read('journey')]);
    return GameContent.fromJson(
      verses: results[0],
      events: results[1],
      characters: results[2],
      journey: results[3],
    );
  }

  factory GameContent.fromJson({
    required Map<String, dynamic> verses,
    required Map<String, dynamic> events,
    required Map<String, dynamic> characters,
    required Map<String, dynamic> journey,
  }) =>
      GameContent(
        translation: verses['translation'] as String,
        verses: (verses['verses'] as List).map((v) => Verse.fromJson(v as Map<String, dynamic>)).toList(),
        events: (events['events'] as List).map((e) => BibleEvent.fromJson(e as Map<String, dynamic>)).toList(),
        characters:
            (characters['characters'] as List).map((c) => Character.fromJson(c as Map<String, dynamic>)).toList(),
        chapters: (journey['chapters'] as List).map((c) => Chapter.fromJson(c as Map<String, dynamic>)).toList(),
      );
}
