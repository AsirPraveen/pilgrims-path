import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/content.dart';
import '../../data/progress.dart';
import '../theme.dart';
import '../widgets.dart';

/// Who Am I?: clues are revealed one by one; guess with as few as possible.
class WhoAmIScreen extends StatefulWidget {
  const WhoAmIScreen({super.key, required this.level});

  final Level level;

  @override
  State<WhoAmIScreen> createState() => _WhoAmIScreenState();
}

class _WhoAmIScreenState extends State<WhoAmIScreen> {
  final _rnd = Random();
  late final List<Character> _people;
  late final List<Character> _everyone;

  int _index = 0;
  int _cluesShown = 1;
  int _points = 0;
  bool _answered = false;
  final Set<String> _wrong = {};
  late List<Character> _options;

  @override
  void initState() {
    super.initState();
    final content = context.read<GameContent>();
    _people = widget.level.characterIds.map((id) => content.characters[id]!).toList();
    _everyone = content.characters.values.toList();
    _setup();
  }

  Character get _current => _people[_index];
  int get _maxPoints => _people.length * 4;

  void _setup() {
    _cluesShown = 1;
    _answered = false;
    _wrong.clear();
    final others = _everyone.where((c) => c.id != _current.id).toList()..shuffle(_rnd);
    _options = [_current, ...others.take(3)]..shuffle(_rnd);
  }

  void _revealClue() {
    if (_cluesShown < _current.clues.length) setState(() => _cluesShown++);
  }

  void _guess(Character c) {
    if (_answered || _wrong.contains(c.id)) return;
    setState(() {
      if (c.id == _current.id) {
        _answered = true;
        // 4 points with one clue, down to 1 point with all four.
        _points += max(1, 5 - _cluesShown);
      } else {
        _wrong.add(c.id);
        if (_cluesShown < _current.clues.length) _cluesShown++;
      }
    });
  }

  void _next() {
    if (_index + 1 < _people.length) {
      setState(() {
        _index++;
        _setup();
      });
      return;
    }
    final ratio = _points / _maxPoints;
    final stars = ratio >= 0.85 ? 3 : (ratio >= 0.5 ? 2 : 1);
    context.read<ProgressStore>().recordLevel(widget.level.id, stars);
    showLevelComplete(
      context,
      title: 'Well discerned!',
      stars: stars,
      message: 'You scored $_points of $_maxPoints points.',
      onContinue: () => Navigator.of(context).pop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _current;
    return Scaffold(
      appBar: AppBar(title: Text(widget.level.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GameProgressBar(current: _index + (_answered ? 1 : 0), total: _people.length),
              const SizedBox(height: 16),
              const Text('Who am I?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: verseFont, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Expanded(
                child: ScrollCard(
                  child: ListView(
                    children: [
                      for (var i = 0; i < _cluesShown; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor: Palette.gold,
                                child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 13)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text('"${c.clues[i]}"',
                                    style: const TextStyle(fontFamily: verseFont, fontSize: 18, height: 1.35)),
                              ),
                            ],
                          ),
                        ),
                      if (_answered)
                        Text('✓ ${c.name} — ${c.ref}',
                            style: const TextStyle(color: Palette.olive, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (!_answered && _cluesShown < c.clues.length)
                TextButton.icon(
                  onPressed: _revealClue,
                  icon: const Icon(Icons.lightbulb_outline_rounded),
                  label: const Text('Show another clue (fewer points)'),
                ),
              const SizedBox(height: 4),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.8,
                children: [for (final o in _options) _option(o)],
              ),
              if (_answered) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _next,
                  child: Text(_index + 1 < _people.length ? 'Next' : 'Finish'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(Character o) {
    final isWrong = _wrong.contains(o.id);
    final isRight = _answered && o.id == _current.id;
    final bg = isRight
        ? Palette.olive
        : isWrong
            ? const Color(0xFFE7C9C2)
            : const Color(0xFFFBF5E6);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      elevation: isWrong ? 0 : 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _guess(o),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              o.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isRight ? Colors.white : (isWrong ? Palette.inkSoft : Palette.ink),
                decoration: isWrong ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
