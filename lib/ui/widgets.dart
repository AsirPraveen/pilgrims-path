import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// A parchment "scroll" card with a soft edge and shadow.
class ScrollCard extends StatelessWidget {
  const ScrollCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.color});

  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? const Color(0xFFFBF5E6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Palette.parchmentDark, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: child,
    );
  }
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 18, this.max = 3});

  final int stars;
  final int max;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++)
          Icon(i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size, color: i < stars ? Palette.gold : Palette.locked),
      ],
    );
  }
}

class Hearts extends StatelessWidget {
  const Hearts({super.key, required this.left, required this.total});

  final int left;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(i < left ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: Palette.crimson, size: 22),
          ),
      ],
    );
  }
}

/// Header line shown above each mini-game: progress through the level.
class GameProgressBar extends StatelessWidget {
  const GameProgressBar({super.key, required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: total == 0 ? 0 : current / total,
        minHeight: 8,
        backgroundColor: Palette.parchmentDark,
        color: Palette.gold,
      ),
    );
  }
}

/// Shake animation used for wrong answers.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});

  /// Change this value to replay the shake.
  final int trigger;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        final dx = math.sin(t * math.pi * 6) * 8 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// Bottom sheet shown when a journey level is complete.
Future<void> showLevelComplete(
  BuildContext context, {
  required String title,
  required int stars,
  required String message,
  required VoidCallback onContinue,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Palette.parchment,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: verseFont, fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            StarRow(stars: stars, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Palette.inkSoft, fontSize: 15)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onContinue();
                },
                child: const Text('Continue the journey'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Coloured result tiles for a daily emoji line (🟩🟨🟥). Drawn as widgets
/// because emoji squares render inconsistently across platforms/fonts.
class ResultTiles extends StatelessWidget {
  const ResultTiles({super.key, required this.emojiLine, this.size = 28});

  final String emojiLine;
  final double size;

  static const _colors = {
    '🟩': Palette.olive,
    '🟨': Palette.gold,
    '🟥': Palette.crimson,
  };

  @override
  Widget build(BuildContext context) {
    final tiles = emojiLine.characters.where(_colors.containsKey).toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final t in tiles)
          Container(
            width: size,
            height: size,
            margin: EdgeInsets.symmetric(horizontal: size * 0.1),
            decoration: BoxDecoration(color: _colors[t], borderRadius: BorderRadius.circular(size * 0.2)),
          ),
      ],
    );
  }
}
