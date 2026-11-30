import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilgrims_path/data/progress.dart';
import 'package:pilgrims_path/logic/verse_tokens.dart';
import 'package:pilgrims_path/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_content.dart';

void main() {
  testWidgets('home shows the daily verse and journey, journey opens', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final progress = await ProgressStore.load();
    await tester.pumpWidget(PilgrimsPathApp(content: loadTestContent(), progress: progress));

    expect(find.text("Pilgrim's Path"), findsOneWidget);
    expect(find.textContaining('Daily Verse #'), findsOneWidget);

    await tester.tap(find.text('The Journey'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chapter 1'), findsOneWidget);
    expect(find.text('Words of Creation'), findsOneWidget);
  });

  testWidgets('a scroll restore level can be completed', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final content = loadTestContent();
    final progress = await ProgressStore.load();
    await tester.pumpWidget(PilgrimsPathApp(content: content, progress: progress));

    await tester.tap(find.text('The Journey'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Words of Creation'));
    await tester.pumpAndSettle();

    // Tap every fragment in the correct order for each verse.
    final level = content.allLevels.first;
    for (final id in level.verseIds) {
      for (final f in splitIntoFragments(content.verses[id]!.text)) {
        await tester.tap(find.text(f).last);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
    }
    expect(find.text('Scroll restored!'), findsOneWidget);
    expect(progress.starsFor(level.id), 3);
  });
}
