/// Deterministic, platform-independent random numbers.
///
/// Everything here uses unsigned 32-bit arithmetic only, masked after every
/// operation, so the Dart VM, dart2js (where integers are JavaScript doubles)
/// and dart2wasm all produce exactly the same numbers. See spec §7.4.
library;

const int _mask32 = 0xFFFFFFFF;

/// 2^32, the number of distinct values returned by [SeededRandom.nextUint32].
const int _two32 = 0x100000000;

/// Multiplies two unsigned 32-bit integers modulo 2^32.
///
/// A full 32×32-bit product can exceed 2^53 and lose precision on the web, so
/// the multiplication is split into 16-bit halves, like JavaScript's
/// `Math.imul`.
int _mul32(int a, int b) {
  final aLow = a & 0xFFFF;
  final aHigh = (a >> 16) & 0xFFFF;
  final bLow = b & 0xFFFF;
  final bHigh = (b >> 16) & 0xFFFF;
  final middle = (aHigh * bLow + aLow * bHigh) & 0xFFFF;
  return (aLow * bLow + (middle << 16)) & _mask32;
}

int _rotl(int x, int k) => ((x << k) | (x >> (32 - k))) & _mask32;

/// Returns the 32-bit FNV-1a hash of [input].
///
/// The hash is computed over UTF-16 code units, so it is identical on every
/// platform. For ASCII strings it equals the classic byte-wise FNV-1a hash.
int fnv1a32(String input) {
  var hash = 0x811C9DC5;
  for (var i = 0; i < input.length; i++) {
    hash = _mul32(hash ^ input.codeUnitAt(i), 0x01000193);
  }
  return hash;
}

/// Scrambles a 32-bit value so that similar inputs give unrelated outputs.
///
/// This is the MurmurHash3 `fmix32` finaliser, also used by splitmix32.
/// [x] is reduced to its low 32 bits first.
int mix32(int x) {
  var z = x & _mask32;
  z = _mul32(z ^ (z >> 16), 0x85EBCA6B);
  z = _mul32(z ^ (z >> 13), 0xC2B2AE35);
  return z ^ (z >> 16);
}

/// A seeded pseudo-random number generator that gives identical results on
/// every platform and in every version of this package.
///
/// The algorithm is xoshiro128** 1.1 (Blackman & Vigna), with its 128-bit
/// state filled from the seed by splitmix32. Changing the algorithm would
/// change every generated question, so it is part of the package's
/// determinism contract.
///
/// Use this class (never `dart:math` `Random`) in question generators:
///
/// ```dart
/// final rng = SeededRandom(42);
/// final a = rng.nextIntInRange(10, 99);
/// ```
final class SeededRandom {
  /// Creates a generator from a [seed] in the range 0 to 4294967295.
  ///
  /// Throws an [ArgumentError] for seeds outside that range: large integers
  /// behave differently on the VM and the web, so they are never wrapped
  /// silently.
  factory SeededRandom(int seed) {
    _checkSeed(seed);
    var x = seed;
    int next() {
      x = (x + 0x9E3779B9) & _mask32;
      return mix32(x);
    }

    final s0 = next();
    final s1 = next();
    final s2 = next();
    final s3 = next();
    if ((s0 | s1 | s2 | s3) == 0) {
      // Unreachable for splitmix32 output, but an all-zero state would make
      // xoshiro return zero forever, so fail loudly rather than silently.
      throw StateError('SeededRandom state is all zero for seed $seed');
    }
    return SeededRandom._(s0, s1, s2, s3);
  }

  SeededRandom._(this._s0, this._s1, this._s2, this._s3);

  /// Creates a generator whose seed is derived from a string [key].
  ///
  /// Equivalent to `SeededRandom(mix32(fnv1a32(key)))`. Used, for example, to
  /// seed each question from its identity.
  factory SeededRandom.fromKey(String key) => SeededRandom(mix32(fnv1a32(key)));

  int _s0;
  int _s1;
  int _s2;
  int _s3;

  static void _checkSeed(int seed) {
    if (seed < 0 || seed > _mask32) {
      throw ArgumentError.value(
        seed,
        'seed',
        'must be between 0 and 4294967295 (inclusive)',
      );
    }
  }

  /// Returns the next value, uniformly distributed in 0 to 4294967295.
  int nextUint32() {
    final result = _mul32(_rotl(_mul32(_s1, 5), 7), 9);
    final t = (_s1 << 9) & _mask32;
    _s2 ^= _s0;
    _s3 ^= _s1;
    _s1 ^= _s2;
    _s0 ^= _s3;
    _s2 ^= t;
    _s3 = _rotl(_s3, 11);
    return result;
  }

  /// Returns a value uniformly distributed in `0 <= value < max`.
  ///
  /// [max] must be between 1 and 4294967296. Uses rejection sampling, so every
  /// value is exactly equally likely (no modulo bias).
  int nextInt(int max) {
    if (max < 1 || max > _two32) {
      throw ArgumentError.value(max, 'max', 'must be between 1 and 2^32');
    }
    if (max == _two32) return nextUint32();
    // The largest multiple of max that fits in 2^32; values at or above it
    // are rejected so that every remainder is equally likely.
    final limit = _two32 - (_two32 % max);
    while (true) {
      final value = nextUint32();
      if (value < limit) return value % max;
    }
  }

  /// Returns a value uniformly distributed in `min <= value <= max`.
  ///
  /// The range may span at most 2^32 values.
  int nextIntInRange(int min, int max) {
    if (min > max) {
      throw ArgumentError('min ($min) must not be greater than max ($max)');
    }
    final span = max - min + 1;
    if (span > _two32) {
      throw ArgumentError('The range $min..$max spans more than 2^32 values');
    }
    return min + nextInt(span);
  }

  /// Returns `true` or `false` with equal probability.
  bool nextBool() => (nextUint32() >> 31) == 1;

  /// Returns `true` with a probability of [percent] in 100.
  ///
  /// Percentages are integers so that no floating-point value can influence
  /// the result. [percent] must be between 0 and 100.
  bool nextPercent(int percent) {
    if (percent < 0 || percent > 100) {
      throw ArgumentError.value(percent, 'percent', 'must be 0 to 100');
    }
    return nextInt(100) < percent;
  }

  /// Returns a uniformly chosen element of [items].
  ///
  /// Throws an [ArgumentError] if [items] is empty.
  T pick<T>(List<T> items) {
    if (items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'must not be empty');
    }
    return items[nextInt(items.length)];
  }

  /// Shuffles [items] in place with the Fisher–Yates algorithm.
  ///
  /// Always use this instead of `List.shuffle`, whose algorithm is not
  /// guaranteed to stay the same between SDK versions.
  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = items[i];
      items[i] = items[j];
      items[j] = tmp;
    }
  }

  /// Returns an independent generator derived from this one's current state
  /// and a [label].
  ///
  /// Forking does **not** advance this generator, so optional extras (such as
  /// distractors) can draw from their own stream without changing the main
  /// one. Different labels give unrelated streams; the same label at the same
  /// position always gives the same stream.
  SeededRandom fork(String label) {
    final state = _s0 ^ _rotl(_s1, 8) ^ _rotl(_s2, 16) ^ _rotl(_s3, 24);
    return SeededRandom(mix32(state ^ fnv1a32(label)));
  }
}
