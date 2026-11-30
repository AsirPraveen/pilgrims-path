import 'dart:convert';
import 'dart:io';

import 'package:pilgrims_path/data/content.dart';

/// Loads the real content JSON from disk for tests.
GameContent loadTestContent() {
  Map<String, dynamic> read(String n) =>
      jsonDecode(File('assets/content/$n.json').readAsStringSync()) as Map<String, dynamic>;
  return GameContent.fromJson(
    verses: read('verses'),
    events: read('events'),
    characters: read('characters'),
    journey: read('journey'),
  );
}
