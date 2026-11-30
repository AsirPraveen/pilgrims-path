import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'data/content.dart';
import 'data/progress.dart';
import 'services/cloud_service.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final content = await GameContent.load();
  final progress = await ProgressStore.load();

  runApp(PilgrimsPathApp(content: content, progress: progress));

  // Online features start in the background; the game never waits for them.
  _startCloud(progress);
}

Future<void> _startCloud(ProgressStore progress) async {
  final cloud = CloudService.instance;
  await cloud.init();
  if (!cloud.isAvailable) return;
  final remote = await cloud.fetchProgress();
  if (remote != null) progress.mergeFromCloud(remote);
  progress.onChanged = cloud.saveProgress;
  cloud.saveProgress(progress.toJson());
}

class PilgrimsPathApp extends StatelessWidget {
  const PilgrimsPathApp({super.key, required this.content, required this.progress});

  final GameContent content;
  final ProgressStore progress;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<GameContent>.value(value: content),
        ChangeNotifierProvider<ProgressStore>.value(value: progress),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
