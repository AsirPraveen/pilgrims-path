import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../config.dart';
import '../../data/content.dart';
import '../../data/progress.dart';
import '../../logic/daily_puzzle.dart';
import '../../services/cloud_service.dart';
import '../leaderboard_screen.dart';
import '../theme.dart';
import '../widgets.dart';

/// Daily Verse: one puzzle per day, the same for everyone. Fill the missing
/// words from the word bank; three wrong picks and the scroll is sealed.
class DailyVerseScreen extends StatefulWidget {
  const DailyVerseScreen({super.key});

  @override
  State<DailyVerseScreen> createState() => _DailyVerseScreenState();
}

class _DailyVerseScreenState extends State<DailyVerseScreen> {
  late final DateTime _now = DateTime.now();
  late final DailyPuzzle _puzzle;
  late final String _dateKey = DailyPuzzle.dateKey(_now);

  int _blank = 0; // which blank we are filling
  int _lives = DailyPuzzle.lives;
  bool _mistakeOnCurrent = false;
  int _shake = 0;
  final List<BlankResult> _results = [];
  final Set<int> _usedChips = {};
  final Set<int> _wrongChips = {};
  DailyOutcome? _outcome;

  @override
  void initState() {
    super.initState();
    final content = context.read<GameContent>();
    _puzzle = DailyPuzzle.forDay(content, DailyPuzzle.dayNumberFor(_now));
    _outcome = context.read<ProgressStore>().dailyFor(_dateKey);
  }

  bool get _done => _outcome != null;

  void _pick(int chip) {
    if (_done || _usedChips.contains(chip) || _wrongChips.contains(chip)) return;
    final word = _puzzle.bank[chip];
    final target = _puzzle.tokens[_puzzle.blankIndexes[_blank]].word;
    setState(() {
      if (DailyPuzzle.matches(word, target)) {
        _usedChips.add(chip);
        _results.add(_mistakeOnCurrent ? BlankResult.afterMistake : BlankResult.firstTry);
        _mistakeOnCurrent = false;
        _wrongChips.clear();
        _blank++;
        if (_blank == _puzzle.blankIndexes.length) _finish();
      } else {
        _lives--;
        _shake++;
        _mistakeOnCurrent = true;
        _wrongChips.add(chip);
        if (_lives == 0) {
          while (_results.length < _puzzle.blankIndexes.length) {
            _results.add(BlankResult.failed);
          }
          _finish();
        }
      }
    });
  }

  void _finish() {
    final outcome = DailyOutcome(dayNumber: _puzzle.dayNumber, results: List.of(_results), verseRef: _puzzle.verse.ref);
    _outcome = outcome;
    final progress = context.read<ProgressStore>();
    progress.recordDaily(_now, outcome);
    CloudService.instance.submitDaily(_dateKey, progress.displayName, outcome);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Daily Verse #${_puzzle.dayNumber}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: _done ? _resultView() : _gameView(),
        ),
      ),
    );
  }

  Widget _gameView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Word ${_blank + 1} of ${_puzzle.blankIndexes.length}',
                style: const TextStyle(color: Palette.inkSoft, fontWeight: FontWeight.w600)),
            Hearts(left: _lives, total: DailyPuzzle.lives),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(flex: 5, child: ScrollCard(child: SingleChildScrollView(child: _verseText(reveal: false)))),
        const SizedBox(height: 16),
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            child: Shake(
              trigger: _shake,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < _puzzle.bank.length; i++)
                    if (!_usedChips.contains(i)) _chip(i),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(int i) {
    final wrong = _wrongChips.contains(i);
    return Material(
      color: wrong ? const Color(0xFFE7C9C2) : Palette.goldLight,
      borderRadius: BorderRadius.circular(12),
      elevation: wrong ? 0 : 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _pick(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(_puzzle.bank[i],
              style: TextStyle(
                fontFamily: verseFont,
                fontSize: 18,
                decoration: wrong ? TextDecoration.lineThrough : null,
                color: wrong ? Palette.inkSoft : Palette.ink,
              )),
        ),
      ),
    );
  }

  /// The verse with blanks. Filled blanks are gold; the active blank glows.
  Widget _verseText({required bool reveal}) {
    final spans = <InlineSpan>[];
    final blankPos = {for (var b = 0; b < _puzzle.blankIndexes.length; b++) _puzzle.blankIndexes[b]: b};
    for (var i = 0; i < _puzzle.tokens.length; i++) {
      final t = _puzzle.tokens[i];
      final b = blankPos[i];
      if (b == null) {
        spans.add(TextSpan(text: '${t.display} '));
        continue;
      }
      final filled = reveal || b < _blank;
      final active = !reveal && b == _blank;
      final failed = reveal && b < _results.length && _results[b] == BlankResult.failed;
      spans.add(TextSpan(text: t.prefix));
      spans.add(TextSpan(
        text: filled ? t.word : '_' * t.word.length.clamp(4, 9),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: failed ? Palette.crimson : (filled ? const Color(0xFF9A6F14) : Palette.inkSoft),
          backgroundColor: active ? Palette.goldLight : null,
        ),
      ));
      spans.add(TextSpan(text: '${t.suffix} '));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(TextSpan(children: spans),
            style: const TextStyle(fontFamily: verseFont, fontSize: 22, height: 1.6, color: Palette.ink)),
        const SizedBox(height: 10),
        Text('— ${_puzzle.verse.ref}',
            textAlign: TextAlign.right,
            style: const TextStyle(fontFamily: verseFont, fontStyle: FontStyle.italic, color: Palette.inkSoft)),
      ],
    );
  }

  Widget _resultView() {
    final o = _outcome!;
    final streak = context.watch<ProgressStore>().currentStreak(_now);
    return ListView(
      children: [
        const SizedBox(height: 8),
        Text(o.solved ? 'Scroll restored!' : 'The scroll is sealed',
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: verseFont, fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Center(child: ResultTiles(emojiLine: o.emojiLine, size: 34)),
        const SizedBox(height: 4),
        Text('${o.score}/100  ·  🔥 $streak day streak',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Palette.inkSoft)),
        const SizedBox(height: 16),
        ScrollCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_puzzle.verse.text, style: const TextStyle(fontFamily: verseFont, fontSize: 20, height: 1.5)),
              const SizedBox(height: 10),
              Text('— ${_puzzle.verse.ref}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontFamily: verseFont, fontStyle: FontStyle.italic, color: Palette.inkSoft)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => SharePlus.instance.share(ShareParams(text: o.shareText(AppConfig.appUrl))),
          icon: const Icon(Icons.share_rounded),
          label: const Text('Share result'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => LeaderboardScreen(dateKey: _dateKey))),
          icon: const Icon(Icons.emoji_events_outlined),
          label: const Text("Today's leaderboard"),
        ),
        const SizedBox(height: 16),
        const Text('A new verse appears at midnight.',
            textAlign: TextAlign.center, style: TextStyle(color: Palette.inkSoft)),
      ],
    );
  }
}
