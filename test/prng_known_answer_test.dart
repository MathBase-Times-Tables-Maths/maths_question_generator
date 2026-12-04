@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/src/core/seeded_random.dart';
import 'package:test/test.dart';

/// First 20 outputs of xoshiro128** 1.1 seeded by splitmix32, produced by an
/// independent C implementation (reference algorithm by Blackman & Vigna).
/// If any of these change, every generated question changes: that is a
/// breaking change (spec §7.3).
const _reference = <int, List<int>>{
  0: [
    3809008728, 1133695204, 53579671, 2891528803, 139681546, 2203266335, //
    104831812, 1587294886, 2629861951, 58120585, 4102032208, 181034053,
    1844616607, 157872427, 3090281447, 3255003311, 1874033228, 2253272953,
    2750776137, 879057133
  ],
  1: [
    2442144158,
    3238099751,
    3819917871,
    2104621829,
    2021136066,
    4223536128,
    1515984730,
    2298887649,
    1445082595,
    3688943618,
    2160875214,
    3324748392,
    2623305997,
    1948320246,
    1148926009,
    3148779566,
    2872583135,
    2572790369,
    3354354593,
    229342951
  ],
  42: [
    2837322924,
    544945897,
    479756282,
    3500138142,
    339756180,
    113173290,
    65323186,
    1112262688,
    3782522214,
    1395801302,
    787581093,
    2038421698,
    4161304501,
    4042942491,
    3318109410,
    3426010765,
    2132581468,
    3088945547,
    2296110748,
    445720661
  ],
  4294967295: [
    835879718,
    1921286648,
    2356205009,
    1885780724,
    980451116,
    1053911718,
    3677392737,
    2464361898,
    3647778719,
    3325325020,
    1458598692,
    2710702030,
    3413766302,
    3309820495,
    2109000894,
    1423471616,
    1623445983,
    3499678028,
    2172575410,
    1479785183
  ],
};

void main() {
  group('reference vectors (C implementation)', () {
    for (final MapEntry(key: seed, value: expected) in _reference.entries) {
      test('seed $seed', () {
        final rng = SeededRandom(seed);
        expect([for (var i = 0; i < 20; i++) rng.nextUint32()], expected);
      });
    }

    test('fnv1a32', () {
      expect(fnv1a32(''), 2166136261);
      expect(fnv1a32('a'), 3826002220); // 0xe40c292c, published test vector
      expect(fnv1a32('foobar'), 3214735720); // 0xbf9cf968, published vector
      expect(fnv1a32('v1|42|addition|easy|0'), 2659352812);
    });

    test('mix32', () {
      expect(mix32(0), 0);
      expect(mix32(1), 1364076727);
      expect(mix32(42), 142593372);
      expect(mix32(0xDEADBEEF), 233162409);
      expect(mix32(0xFFFFFFFF), 2180083513);
    });
  });

  // Values below were produced by this implementation on the VM. Running the
  // same test in Chrome proves the VM and the web agree.
  group('cross-platform regression', () {
    test('nextInt', () {
      final rng = SeededRandom(42);
      expect(
        [for (var i = 0; i < 12; i++) rng.nextInt(10)],
        [4, 7, 2, 2, 0, 0, 6, 8, 4, 2, 3, 8],
      );
    });

    test('nextIntInRange', () {
      final rng = SeededRandom(7);
      expect(
        [for (var i = 0; i < 12; i++) rng.nextIntInRange(-5, 5)],
        [-5, -1, 0, 4, 1, -1, -4, 1, -5, -1, 2, -2],
      );
    });

    test('nextBool', () {
      final rng = SeededRandom(7);
      expect(
        [for (var i = 0; i < 12; i++) rng.nextBool()],
        [
          false, true, false, false, true, false, true, false, true, false, //
          true, false
        ],
      );
    });

    test('nextPercent', () {
      expect(
        [for (var i = 0; i < 12; i++) SeededRandom(5 + i).nextPercent(30)],
        [
          false, false, true, false, false, false, false, false, true, false, //
          true, true
        ],
      );
    });

    test('shuffle', () {
      final list = List.generate(10, (i) => i);
      SeededRandom(99).shuffle(list);
      expect(list, [1, 9, 7, 6, 2, 0, 5, 8, 3, 4]);
    });

    test('fork gives independent streams and does not advance the parent', () {
      final parent = SeededRandom(42);
      final a = parent.fork('distractors');
      final b = parent.fork('choices');
      expect([for (var i = 0; i < 3; i++) a.nextUint32()],
          [3724826700, 1732781285, 2527670442]);
      expect([for (var i = 0; i < 3; i++) b.nextUint32()],
          [2839022158, 658761503, 1635445346]);
      expect(parent.nextUint32(), _reference[42]!.first);
    });

    test('fromKey', () {
      expect(
        SeededRandom.fromKey('v1|42|addition|easy|0').nextUint32(),
        1147191548,
      );
    });
  });
}
