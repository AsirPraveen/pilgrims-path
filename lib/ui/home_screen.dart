import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../data/content.dart';
import '../data/progress.dart';
import '../logic/daily_puzzle.dart';
import 'games/daily_verse_screen.dart';
import 'journey_screen.dart';
import 'leaderboard_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = context.read<GameContent>();
    final progress = context.watch<ProgressStore>();
    final now = DateTime.now();
    final dateKey = DailyPuzzle.dateKey(now);
    final today = progress.dailyFor(dateKey);
    final streak = progress.currentStreak(now);
    final maxStars = content.allLevels.length * 3;

    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1F3550), Color(0xFF3B5878), Palette.parchment],
            stops: [0, 0.32, 0.58],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  _Pill(icon: '🔥', text: '$streak'),
                  const SizedBox(width: 8),
                  _Pill(icon: '⭐', text: '${progress.totalStars}'),
                  const Spacer(),
                  IconButton(
                    onPressed: () => _showSettings(context),
                    icon: const Icon(Icons.settings_rounded, color: Colors.white),
                    tooltip: 'Settings',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text('🕊️', textAlign: TextAlign.center, style: TextStyle(fontSize: 52)),
              const Text(AppConfig.appName,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: verseFont, fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
              Text('Hello, ${progress.displayName}',
                  textAlign: TextAlign.center, style: const TextStyle(color: Palette.goldLight, fontSize: 15)),
              const SizedBox(height: 26),
              _BigCard(
                emoji: '📜',
                title: 'Daily Verse #${DailyPuzzle.dayNumberFor(now)}',
                subtitle: today == null
                    ? 'Restore today\'s verse and keep your streak alive'
                    : 'Done! Score ${today.score}/100 · come back tomorrow',
                cta: today == null ? 'Play today' : 'See result',
                highlight: today == null,
                onTap: () => push(const DailyVerseScreen()),
              ),
              const SizedBox(height: 14),
              _BigCard(
                emoji: '🗺️',
                title: 'The Journey',
                subtitle: 'Genesis to Revelation · ⭐ ${progress.totalStars}/$maxStars',
                cta: progress.totalStars == 0 ? 'Begin' : 'Continue',
                onTap: () => push(const JourneyScreen()),
              ),
              const SizedBox(height: 14),
              _BigCard(
                emoji: '🏆',
                title: "Today's Pilgrims",
                subtitle: 'See how others did on the daily verse',
                cta: 'Leaderboard',
                onTap: () => push(LeaderboardScreen(dateKey: dateKey)),
              ),
              const SizedBox(height: 20),
              Text('Best streak: ${progress.bestStreak} ${progress.bestStreak == 1 ? 'day' : 'days'}',
                  textAlign: TextAlign.center, style: const TextStyle(color: Palette.inkSoft)),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettings(BuildContext context) {
    final progress = context.read<ProgressStore>();
    final content = context.read<GameContent>();
    final controller = TextEditingController(text: progress.displayName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Palette.parchment,
        title: const Text('Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              maxLength: 20,
              decoration: const InputDecoration(labelText: 'Leaderboard name'),
            ),
            const SizedBox(height: 8),
            Text('Scripture: ${content.translation}.', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            const SelectableText('Privacy policy: ${AppConfig.privacyUrl}', style: TextStyle(fontSize: 13)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              progress.setDisplayName(controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(20)),
      child: Text('$icon $text', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
    this.highlight = false,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ScrollCard(
        color: highlight ? const Color(0xFFFFF4D6) : null,
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 40)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontFamily: verseFont, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: Palette.inkSoft, fontSize: 14)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: highlight ? Palette.gold : Palette.night,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(cta, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
