@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

import 'golden_builder.dart';

/// Compares seed 42 with test/golden/seed_42.json line by line, so a
/// failure shows exactly what changed. See golden_test.dart.
void main() {
  test('seed 42 matches test/golden/seed_42.json', () {
    final expected = File('test/golden/seed_42.json').readAsLinesSync();
    final actual = buildGoldenJson().split('\n');
    if (actual.last.isEmpty) actual.removeLast();
    for (var i = 0; i < expected.length && i < actual.length; i++) {
      expect(actual[i], expected[i],
          reason: 'first difference at line ${i + 1}');
    }
    expect(actual.length, expected.length, reason: 'number of lines');
  });
}
