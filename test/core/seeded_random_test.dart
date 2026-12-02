import 'package:maths_question_generator/src/core/seeded_random.dart';
import 'package:test/test.dart';

void main() {
  group('SeededRandom constructor', () {
    test('accepts the full 32-bit range', () {
      expect(() => SeededRandom(0), returnsNormally);
      expect(() => SeededRandom(0xFFFFFFFF), returnsNormally);
    });

    test('rejects seeds outside 0..2^32-1', () {
      expect(() => SeededRandom(-1), throwsArgumentError);
      expect(() => SeededRandom(0x100000000), throwsArgumentError);
    });

    test('same seed gives the same sequence', () {
      final a = SeededRandom(123);
      final b = SeededRandom(123);
      for (var i = 0; i < 1000; i++) {
        expect(a.nextUint32(), b.nextUint32());
      }
    });
  });

  group('nextInt', () {
    test('stays in range and hits every value', () {
      final rng = SeededRandom(1);
      final seen = <int>{};
      for (var i = 0; i < 2000; i++) {
        final v = rng.nextInt(7);
        expect(v, inInclusiveRange(0, 6));
        seen.add(v);
      }
      expect(seen, hasLength(7));
    });

    test('max of 1 always gives 0', () {
      final rng = SeededRandom(1);
      for (var i = 0; i < 10; i++) {
        expect(rng.nextInt(1), 0);
      }
    });

    test('max of 2^32 returns raw values', () {
      expect(SeededRandom(42).nextInt(0x100000000), 2837322924);
    });

    test('handles a max where rejection sampling is needed', () {
      // 3 * 2^30 leaves a quarter of the 32-bit range to reject.
      final rng = SeededRandom(9);
      for (var i = 0; i < 1000; i++) {
        expect(rng.nextInt(3 * (1 << 30)), lessThan(3 * (1 << 30)));
      }
    });

    test('is roughly uniform', () {
      final rng = SeededRandom(2024);
      final counts = List.filled(10, 0);
      for (var i = 0; i < 100000; i++) {
        counts[rng.nextInt(10)]++;
      }
      for (final c in counts) {
        expect(c, inInclusiveRange(9500, 10500));
      }
    });

    test('rejects invalid max', () {
      final rng = SeededRandom(1);
      expect(() => rng.nextInt(0), throwsArgumentError);
      expect(() => rng.nextInt(-3), throwsArgumentError);
      expect(() => rng.nextInt(0x100000001), throwsArgumentError);
    });
  });

  group('nextIntInRange', () {
    test('is inclusive at both ends', () {
      final rng = SeededRandom(5);
      final seen = <int>{};
      for (var i = 0; i < 500; i++) {
        seen.add(rng.nextIntInRange(-2, 2));
      }
      expect(seen, {-2, -1, 0, 1, 2});
    });

    test('allows a single-value range', () {
      expect(SeededRandom(5).nextIntInRange(7, 7), 7);
    });

    test('rejects min > max and spans over 2^32', () {
      final rng = SeededRandom(5);
      expect(() => rng.nextIntInRange(3, 2), throwsArgumentError);
      expect(
        () => rng.nextIntInRange(0, 0x100000000),
        throwsArgumentError,
      );
    });
  });

  group('nextBool and nextPercent', () {
    test('nextBool gives both values', () {
      final rng = SeededRandom(3);
      final values = {for (var i = 0; i < 50; i++) rng.nextBool()};
      expect(values, {true, false});
    });

    test('nextPercent edges and validation', () {
      final rng = SeededRandom(3);
      for (var i = 0; i < 100; i++) {
        expect(rng.nextPercent(0), isFalse);
        expect(rng.nextPercent(100), isTrue);
      }
      expect(() => rng.nextPercent(-1), throwsArgumentError);
      expect(() => rng.nextPercent(101), throwsArgumentError);
    });

    test('nextPercent is roughly proportional', () {
      final rng = SeededRandom(8);
      var hits = 0;
      for (var i = 0; i < 10000; i++) {
        if (rng.nextPercent(30)) hits++;
      }
      expect(hits, inInclusiveRange(2800, 3200));
    });
  });

  group('pick and shuffle', () {
    test('pick returns an element and rejects empty lists', () {
      final rng = SeededRandom(4);
      expect(['a', 'b', 'c'], contains(rng.pick(['a', 'b', 'c'])));
      expect(() => rng.pick(<int>[]), throwsArgumentError);
    });

    test('shuffle keeps every element', () {
      final list = List.generate(50, (i) => i);
      SeededRandom(4).shuffle(list);
      expect(list.toSet(), Set.of(List.generate(50, (i) => i)));
      expect(list, isNot(List.generate(50, (i) => i)));
    });

    test('shuffle handles empty and single-element lists', () {
      final empty = <int>[];
      final one = [1];
      SeededRandom(4).shuffle(empty);
      SeededRandom(4).shuffle(one);
      expect(empty, isEmpty);
      expect(one, [1]);
    });
  });

  group('fork', () {
    test('same label at the same position gives the same stream', () {
      final a = SeededRandom(10).fork('x');
      final b = SeededRandom(10).fork('x');
      expect(a.nextUint32(), b.nextUint32());
    });

    test('fork depends on the parent position', () {
      final parent = SeededRandom(10);
      final before = parent.fork('x').nextUint32();
      parent.nextUint32();
      expect(parent.fork('x').nextUint32(), isNot(before));
    });
  });

  group('hashing', () {
    test('fnv1a32 handles non-ASCII code units deterministically', () {
      expect(fnv1a32('£'), fnv1a32('£'));
      expect(fnv1a32('£'), isNot(fnv1a32('#')));
      expect(fnv1a32('⟦x⟧'), inInclusiveRange(0, 0xFFFFFFFF));
    });

    test('mix32 reduces input to 32 bits first', () {
      expect(mix32(0x100000001), mix32(1));
    });
  });
}
