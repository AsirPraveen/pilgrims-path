// PLACEHOLDER — replaced when you run `flutterfire configure`.
//
// Until then the app runs fully offline: CloudService catches this error and
// simply disables the leaderboard and cloud backup.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase is not configured yet. Run `flutterfire configure`.');
}
