import 'dart:math';

/// A word of a verse split into leading punctuation, the word itself, and
/// trailing punctuation, e.g. `"thee,"` -> ('', 'thee', ',').
class VerseToken {
  const VerseToken(this.prefix, this.word, this.suffix);

  final String prefix;
  final String word;
  final String suffix;

  String get display => '$prefix$word$suffix';

  static final _re = RegExp(r"^([^A-Za-z0-9']*)([A-Za-z0-9'\-]*?)([^A-Za-z0-9']*)$");

  factory VerseToken.parse(String raw) {
    final m = _re.firstMatch(raw);
    if (m == null) return VerseToken('', raw, '');
    return VerseToken(m.group(1)!, m.group(2)!, m.group(3)!);
  }
}

List<VerseToken> tokenize(String text) =>
    text.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).map(VerseToken.parse).toList();

/// Common words that make poor blanks in the daily puzzle.
const stopWords = {
  'the', 'and', 'that', 'thee', 'thou', 'thy', 'thine', 'unto', 'with', 'from', 'shall', 'have', 'hath',
  'this', 'they', 'them', 'their', 'there', 'which', 'will', 'were', 'when', 'what', 'then', 'into', 'upon',
  'also', 'been', 'your', 'ye', 'for', 'but', 'not', 'are', 'all', 'him', 'his', 'her', 'she', 'was', 'had',
  'whom', 'these', 'those', 'over', 'such', 'than', 'neither', 'nor', 'doth', 'more',
};

bool isGoodBlank(String word) => word.length >= 4 && !stopWords.contains(word.toLowerCase());

/// Deterministic Fisher–Yates shuffle (same seed -> same order on every device).
List<T> seededShuffle<T>(List<T> items, int seed) {
  final list = List<T>.of(items);
  final rnd = Random(seed);
  for (var i = list.length - 1; i > 0; i--) {
    final j = rnd.nextInt(i + 1);
    final t = list[i];
    list[i] = list[j];
    list[j] = t;
  }
  return list;
}

/// Shuffles so the result is never already in the original order
/// (when there are at least two distinct items).
List<T> shuffleNotSorted<T>(List<T> items, Random rnd) {
  if (items.length < 2) return List.of(items);
  final list = List<T>.of(items);
  for (var attempt = 0; attempt < 20; attempt++) {
    list.shuffle(rnd);
    if (!_sameOrder(list, items)) return list;
  }
  // Fallback: rotate by one.
  return [...items.skip(1), items.first];
}

bool _sameOrder<T>(List<T> a, List<T> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Splits a verse into fragments of a few words for the Scroll Restore game.
List<String> splitIntoFragments(String text) {
  final words = text.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  final int size;
  if (words.length <= 8) {
    size = 2;
  } else if (words.length <= 24) {
    size = 3;
  } else {
    size = 4;
  }
  final fragments = <String>[];
  for (var i = 0; i < words.length; i += size) {
    fragments.add(words.sublist(i, min(i + size, words.length)).join(' '));
  }
  // Avoid a tiny trailing fragment: merge a lone last word into the previous one.
  if (fragments.length > 2 && !fragments.last.contains(' ')) {
    final last = fragments.removeLast();
    fragments[fragments.length - 1] = '${fragments.last} $last';
  }
  return fragments;
}

/// 3 stars for a perfect run, fewer as mistakes grow.
int starsForMistakes(int mistakes, {int perfect = 0, int good = 2}) {
  if (mistakes <= perfect) return 3;
  if (mistakes <= good) return 2;
  return 1;
}
