import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/content.dart';
import '../../data/progress.dart';
import '../../logic/verse_tokens.dart';
import '../theme.dart';
import '../widgets.dart';

/// Timeline: drag events into chronological order, then check.
class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key, required this.level});

  final Level level;

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  late final List<BibleEvent> _correct;
  late List<BibleEvent> _order;
  int _attempts = 0;
  Set<int> _rightPositions = {};
  bool _solved = false;

  @override
  void initState() {
    super.initState();
    final content = context.read<GameContent>();
    _correct = widget.level.eventIds.map((id) => content.events[id]!).toList();
    _order = shuffleNotSorted(_correct, Random());
  }

  void _check() {
    final right = <int>{
      for (var i = 0; i < _order.length; i++)
        if (_order[i].id == _correct[i].id) i,
    };
    setState(() {
      _attempts++;
      _rightPositions = right;
      _solved = right.length == _order.length;
    });
    if (_solved) {
      final stars = starsForMistakes(_attempts - 1, perfect: 0, good: 2);
      context.read<ProgressStore>().recordLevel(widget.level.id, stars);
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        showLevelComplete(
          context,
          title: 'History in order!',
          stars: stars,
          message: _attempts == 1 ? 'Perfect on the first try.' : 'Solved in $_attempts tries.',
          onContinue: () => Navigator.of(context).pop(),
        );
      });
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${right.length} of ${_order.length} are in the right place')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.level.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Drag the events into the order they happened.\nEarliest at the top.',
                  textAlign: TextAlign.center, style: TextStyle(color: Palette.inkSoft.withValues(alpha: 0.9))),
              const SizedBox(height: 12),
              Expanded(
                child: ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  itemCount: _order.length,
                  onReorderItem: (from, to) {
                    if (_solved) return;
                    setState(() {
                      final item = _order.removeAt(from);
                      _order.insert(to, item);
                      _rightPositions = {};
                    });
                  },
                  itemBuilder: (context, i) {
                    final e = _order[i];
                    final right = _rightPositions.contains(i);
                    return ReorderableDelayedDragStartListener(
                      key: ValueKey(e.id),
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: right ? const Color(0xFFDDE8CC) : const Color(0xFFFBF5E6),
                          borderRadius: BorderRadius.circular(14),
                          elevation: 2,
                          child: ListTile(
                            leading: Text(e.emoji, style: const TextStyle(fontSize: 26)),
                            title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: _solved ? Text(e.ref) : null,
                            trailing: _solved
                                ? const Icon(Icons.check_circle, color: Palette.olive)
                                : ReorderableDragStartListener(
                                    index: i,
                                    child: const Icon(Icons.drag_indicator_rounded, color: Palette.inkSoft),
                                  ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _solved ? null : _check, child: const Text('Check order')),
            ],
          ),
        ),
      ),
    );
  }
}
