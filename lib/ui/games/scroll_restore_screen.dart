import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/content.dart';
import '../../data/progress.dart';
import '../../logic/verse_tokens.dart';
import '../theme.dart';
import '../widgets.dart';

/// Scroll Restore: a verse is torn into fragments; tap them back in order.
class ScrollRestoreScreen extends StatefulWidget {
  const ScrollRestoreScreen({super.key, required this.level});

  final Level level;

  @override
  State<ScrollRestoreScreen> createState() => _ScrollRestoreScreenState();
}

class _Piece {
  _Piece(this.id, this.text);
  final int id;
  final String text;
}

class _ScrollRestoreScreenState extends State<ScrollRestoreScreen> {
  final _rnd = Random();
  late final List<Verse> _verses;
  int _index = 0;
  int _mistakes = 0;
  int _shake = 0;
  int? _wrongPieceId;

  late List<String> _correct;
  late List<_Piece> _pool;
  final List<String> _placed = [];

  @override
  void initState() {
    super.initState();
    final content = context.read<GameContent>();
    _verses = widget.level.verseIds.map((id) => content.verses[id]!).toList();
    _setupVerse();
  }

  void _setupVerse() {
    _correct = splitIntoFragments(_verses[_index].text);
    final pieces = [for (var i = 0; i < _correct.length; i++) _Piece(i, _correct[i])];
    _pool = shuffleNotSorted(pieces, _rnd);
    _placed.clear();
  }

  bool get _verseDone => _placed.length == _correct.length;

  void _tap(_Piece p) {
    if (_verseDone) return;
    final expected = _correct[_placed.length];
    setState(() {
      // Compare text, not identity: duplicate fragments are interchangeable.
      if (p.text == expected) {
        _placed.add(p.text);
        _pool.remove(p);
        _wrongPieceId = null;
      } else {
        _mistakes++;
        _shake++;
        _wrongPieceId = p.id;
      }
    });
  }

  void _next() {
    if (_index + 1 < _verses.length) {
      setState(() {
        _index++;
        _setupVerse();
      });
      return;
    }
    final stars = starsForMistakes(_mistakes, perfect: 0, good: 3);
    context.read<ProgressStore>().recordLevel(widget.level.id, stars);
    showLevelComplete(
      context,
      title: 'Scroll restored!',
      stars: stars,
      message: _mistakes == 0 ? 'Flawless — not a single misplaced word.' : '$_mistakes misplaced fragment(s).',
      onContinue: () => Navigator.of(context).pop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final verse = _verses[_index];
    return Scaffold(
      appBar: AppBar(title: Text(widget.level.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GameProgressBar(current: _index + (_verseDone ? 1 : 0), total: _verses.length),
              const SizedBox(height: 12),
              Text('Tap the torn pieces in the right order',
                  textAlign: TextAlign.center, style: TextStyle(color: Palette.inkSoft.withValues(alpha: 0.9))),
              const SizedBox(height: 12),
              Expanded(
                flex: 5,
                child: ScrollCard(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _placed.isEmpty ? '…' : _placed.join(' '),
                          style: const TextStyle(fontFamily: verseFont, fontSize: 22, height: 1.5),
                        ),
                        const SizedBox(height: 12),
                        AnimatedOpacity(
                          opacity: _verseDone ? 1 : 0,
                          duration: const Duration(milliseconds: 400),
                          child: Text('— ${verse.ref}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                  fontFamily: verseFont, fontStyle: FontStyle.italic, color: Palette.inkSoft)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                flex: 4,
                child: _verseDone
                    ? Center(
                        child: FilledButton.icon(
                          onPressed: _next,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(_index + 1 < _verses.length ? 'Next verse' : 'Finish'),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Shake(
                          trigger: _shake,
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 10,
                            children: [for (final p in _pool) _fragmentChip(p)],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fragmentChip(_Piece p) {
    final wrong = p.id == _wrongPieceId;
    return Material(
      color: wrong ? const Color(0xFFF3D3CC) : Palette.goldLight,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _tap(p),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(p.text, style: const TextStyle(fontFamily: verseFont, fontSize: 17)),
        ),
      ),
    );
  }
}
