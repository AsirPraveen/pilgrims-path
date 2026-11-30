import 'package:material_ui/material_ui.dart';

import '../services/cloud_service.dart';
import 'theme.dart';
import 'widgets.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, required this.dateKey});

  final String dateKey;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<List<LeaderboardEntry>> _future = _load();

  Future<List<LeaderboardEntry>> _load() => CloudService.instance.topScores(widget.dateKey);

  @override
  Widget build(BuildContext context) {
    final cloud = CloudService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text("Today's Pilgrims")),
      body: SafeArea(
        child: !cloud.isAvailable
            ? const _Message(
                icon: Icons.cloud_off_rounded,
                text: 'The leaderboard needs an internet connection.\nYour progress is safe on this device.')
            : RefreshIndicator(
                onRefresh: () async {
                  setState(() => _future = _load());
                  await _future;
                },
                child: FutureBuilder<List<LeaderboardEntry>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return const _Message(
                          icon: Icons.hourglass_empty_rounded, text: 'Could not load the leaderboard.\nPull to retry.');
                    }
                    final entries = snap.data ?? const [];
                    if (entries.isEmpty) {
                      return const _Message(
                          icon: Icons.emoji_events_outlined, text: 'No scores yet today.\nBe the first pilgrim!');
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final e = entries[i];
                        final me = e.uid == cloud.uid;
                        return ScrollCard(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          color: me ? Palette.goldLight : null,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 36,
                                child: Text(i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}',
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(me ? '${e.name} (you)' : e.name,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                                    const SizedBox(height: 4),
                                    ResultTiles(emojiLine: e.emoji, size: 14),
                                  ],
                                ),
                              ),
                              Text('${e.score}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    // ListView so pull-to-refresh still works on an empty state.
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 56, color: Palette.inkSoft),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Palette.inkSoft, fontSize: 16)),
      ],
    );
  }
}
