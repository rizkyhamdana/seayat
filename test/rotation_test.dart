import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sela/domain/models/feed.dart';
import 'package:sela/data/repositories/verse_repository.dart';

import 'widget_test.dart' show Memory;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Dart and Swift rotation fixture parity', () async {
    final r = await LocalVerses.load(Memory());
    final actual = <String>[];
    for (var i = 1; i <= 31; i++) {
      for (final m in [0, 1, 2, 4, 8, 16, 32, 64, 128, 255]) {
        actual.add(
          Feed(
            sources: i,
            moods: m,
          ).arrange([...r.verses, ...r.extras]).map((v) => v.id).join(','),
        );
      }
    }
    final fixture = Platform.environment['SELA_SWIFT_ROTATIONS'];
    if (fixture != null) {
      expect(actual, File(fixture).readAsLinesSync());
    }
    expect(actual.length, 310);
    expect(actual.toSet().length, 279);
  });
}
