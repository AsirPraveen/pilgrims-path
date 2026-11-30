import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../data/progress.dart';
import 'games/scroll_restore_screen.dart';
import 'games/timeline_screen.dart';
import 'games/who_am_i_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// The pilgrimage map: Genesis to Revelation, one winding path of levels.
class JourneyScreen extends StatelessWidget {
  const JourneyScreen({super.key});

  static const _xPattern = [-0.55, 0.15, 0.6, -0.1];

  @override
  Widget build(BuildContext context) {
    final content = context.read<GameContent>();
    final progress = context.watch<ProgressStore>();
    final maxStars = content.allLevels.length * 3;

    return Scaffold(
      appBar: AppBar(
        title: const Text('The Journey'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('⭐ ${progress.totalStars}/$maxStars', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          for (final chapter in content.chapters) ...[
            _ChapterHeader(chapter: chapter, unlocked: progress.isUnlocked(content, chapter.levels.first)),
            const SizedBox(height: 8),
            for (var i = 0; i < chapter.levels.length; i++)
              Align(
                alignment: Alignment(_xPattern[i % _xPattern.length], 0),
                child: _LevelNode(
                  level: chapter.levels[i],
                  unlocked: progress.isUnlocked(content, chapter.levels[i]),
                  stars: progress.starsFor(chapter.levels[i].id),
                ),
              ),
            const SizedBox(height: 24),
          ],
          const Center(
            child: Text('More chapters coming soon',
                style: TextStyle(color: Palette.inkSoft, fontStyle: FontStyle.italic)),
          ),
        ],
      ),
    );
  }
}

class _ChapterHeader extends StatelessWidget {
  const _ChapterHeader({required this.chapter, required this.unlocked});

  final Chapter chapter;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return ScrollCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: unlocked ? Palette.night : const Color(0xFFD9CDB3),
      child: Row(
        children: [
          Text(chapter.emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Chapter ${chapter.id} · ${chapter.title}',
                    style: TextStyle(
                        fontFamily: verseFont,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: unlocked ? Colors.white : Palette.inkSoft)),
                Text(chapter.books,
                    style: TextStyle(color: unlocked ? Palette.goldLight : Palette.inkSoft, fontSize: 13)),
              ],
            ),
          ),
          if (!unlocked) const Icon(Icons.lock_rounded, color: Palette.inkSoft),
        ],
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({required this.level, required this.unlocked, required this.stars});

  final Level level;
  final bool unlocked;
  final int stars;

  IconData get _icon => switch (level.type) {
        LevelType.restore => Icons.auto_stories_rounded,
        LevelType.whoami => Icons.person_search_rounded,
        LevelType.timeline => Icons.timeline_rounded,
      };

  String get _typeLabel => switch (level.type) {
        LevelType.restore => 'Scroll Restore',
        LevelType.whoami => 'Who Am I?',
        LevelType.timeline => 'Timeline',
      };

  void _open(BuildContext context) {
    final screen = switch (level.type) {
      LevelType.restore => ScrollRestoreScreen(level: level),
      LevelType.whoami => WhoAmIScreen(level: level),
      LevelType.timeline => TimelineScreen(level: level),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final done = stars > 0;
    final color = !unlocked ? Palette.locked : (done ? Palette.gold : Palette.night);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GestureDetector(
        onTap: unlocked
            ? () => _open(context)
            : () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(const SnackBar(content: Text('Finish the previous step to unlock this one'))),
        child: SizedBox(
          width: 130,
          child: Column(
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
                ),
                child: Icon(unlocked ? _icon : Icons.lock_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 4),
              StarRow(stars: stars, size: 16),
              Text(level.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13, color: unlocked ? Palette.ink : Palette.inkSoft)),
              Text(_typeLabel, style: const TextStyle(fontSize: 11, color: Palette.inkSoft)),
            ],
          ),
        ),
      ),
    );
  }
}
