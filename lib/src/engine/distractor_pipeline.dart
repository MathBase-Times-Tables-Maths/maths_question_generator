import '../core/answer.dart';
import '../core/seeded_random.dart';
import '../utils/fraction.dart';

/// The most candidates (strategy and nearby values together) the pipeline
/// examines before giving up. Nearby values never run out for the answer
/// types in this package, so reaching it means a bug.
const int maxDistractorCandidates = 10000;

/// Chooses exactly [count] distractors for [answer] (spec §9).
///
/// [candidates] (mistake-based, best first) are tried first, then nearby
/// values drawn with [rng]. A candidate is dropped if it:
/// - has a different type from [answer];
/// - would be accepted by `answer.matches` (this covers equal values,
///   equivalent fractions and the `requireSimplest` exception);
/// - displays the same as an earlier distractor;
/// - is negative while [allowNegatives] is false;
/// - would put [answer] exactly halfway between it and an earlier
///   distractor (see [mirrorOf]), which would let a learner pick the middle
///   value without working anything out.
List<Answer> selectDistractors({
  required Answer answer,
  required Iterable<Answer> candidates,
  required int count,
  required bool allowNegatives,
  required SeededRandom rng,
}) {
  final chosen = <Answer>[];
  if (count <= 0) return chosen;
  final seen = <String>{answer.display};
  final chosenDisplays = <String>{};
  var examined = 0;

  // A sync* generator rather than followedBy: [candidates] may be a more
  // specific list (List<IntegerAnswer>), and followedBy would then reject
  // the general Answers from nearbyValues.
  Iterable<Answer> all() sync* {
    yield* candidates;
    yield* nearbyValues(answer, rng);
  }

  for (final candidate in all()) {
    if (++examined > maxDistractorCandidates) {
      throw StateError(
        'Could not find $count distractors for ${answer.display} '
        'after $maxDistractorCandidates candidates',
      );
    }
    if (candidate.runtimeType != answer.runtimeType) continue;
    if (!allowNegatives && isNegativeAnswer(candidate)) continue;
    final display = candidate.display;
    if (seen.contains(display) || answer.matches(display)) continue;
    final mirror = mirrorOf(answer, candidate);
    if (mirror != null && chosenDisplays.contains(mirror.display)) continue;
    seen.add(display);
    chosenDisplays.add(display);
    chosen.add(candidate);
    if (chosen.length == count) return chosen;
  }
  // nearbyValues is infinite, so the loop only ends by returning or throwing.
  throw StateError('unreachable');
}

/// The value on the other side of [answer] from [candidate], at the same
/// distance: for 85 and 84 it is 86. Returns `null` for answer types with no
/// natural order (quotient and remainder) or when the mirror cannot be
/// represented.
Answer? mirrorOf(Answer answer, Answer candidate) =>
    switch ((answer, candidate)) {
      (
        IntegerAnswer(:final value, :final unit),
        IntegerAnswer(value: final c)
      ) =>
        IntegerAnswer(2 * value - c, unit: unit),
      (
        DecimalAnswer(:final scaledValue, :final decimalPlaces, :final unit),
        DecimalAnswer(scaledValue: final c, decimalPlaces: final cp),
      )
          when cp == decimalPlaces =>
        DecimalAnswer(2 * scaledValue - c, decimalPlaces, unit: unit),
      (
        MoneyAnswer(:final minorUnits, :final currency),
        MoneyAnswer(minorUnits: final c, currency: final cc),
      )
          when cc == currency =>
        MoneyAnswer(2 * minorUnits - c, currency: currency),
      (DurationAnswer(:final minutes), DurationAnswer(minutes: final c))
          when 2 * minutes - c >= 0 =>
        DurationAnswer(2 * minutes - c),
      (
        ClockTimeAnswer(:final minutesSinceMidnight, :final acceptBare12Hour),
        ClockTimeAnswer(minutesSinceMidnight: final c),
      ) =>
        ClockTimeAnswer(
          ((2 * minutesSinceMidnight - c) % 1440 + 1440) % 1440,
          acceptBare12Hour: acceptBare12Hour,
        ),
      (final FractionAnswer a, final FractionAnswer c) => FractionAnswer.of(
          a.value + a.value - c.value,
          requireSimplest: a.requireSimplest,
          preferMixed: a.preferMixed,
        ),
      _ => null,
    };

/// Whether [answer] is a negative value.
bool isNegativeAnswer(Answer answer) => switch (answer) {
      IntegerAnswer(:final value) => value < 0,
      DecimalAnswer(:final scaledValue) => scaledValue < 0,
      FractionAnswer(:final numerator) => numerator < 0,
      MoneyAnswer(:final minorUnits) => minorUnits < 0,
      QuotientRemainderAnswer() ||
      DurationAnswer() ||
      ClockTimeAnswer() =>
        false,
    };

/// An endless sequence of plausible values near [answer], of the same type:
/// first a shuffled handful of typical slips (for example ±1, ±10, ±5p,
/// ±15 minutes), then steadily larger offsets.
Iterable<Answer> nearbyValues(Answer answer, SeededRandom rng) sync* {
  final (List<int> small, Answer? Function(int offset) make) = switch (answer) {
    IntegerAnswer(:final value, :final unit) => (
        const [1, 2, 3, 10],
        (int d) => IntegerAnswer(value + d, unit: unit),
      ),
    DecimalAnswer(:final scaledValue, :final decimalPlaces, :final unit) => (
        const [1, 2, 10],
        (int d) => DecimalAnswer(scaledValue + d, decimalPlaces, unit: unit),
      ),
    FractionAnswer() => (
        const [1, 2],
        (int d) => FractionAnswer.of(
              answer.value + Fraction(d, answer.value.denominator),
              requireSimplest: answer.requireSimplest,
              preferMixed: answer.preferMixed,
            ),
      ),
    QuotientRemainderAnswer(:final quotient, :final remainder) => (
        const [1, 2],
        (int d) => quotient + d < 0
            ? null
            : QuotientRemainderAnswer(quotient + d, remainder),
      ),
    MoneyAnswer(:final minorUnits, :final currency) => (
        const [1, 5, 10, 50, 100],
        (int d) => MoneyAnswer(minorUnits + d, currency: currency),
      ),
    DurationAnswer(:final minutes) => (
        const [1, 5, 10, 15, 30, 60],
        (int d) => minutes + d < 0 ? null : DurationAnswer(minutes + d),
      ),
    ClockTimeAnswer(:final minutesSinceMidnight, :final acceptBare12Hour) => (
        const [5, 10, 15, 30, 60],
        (int d) => ClockTimeAnswer(
              (minutesSinceMidnight + d) % 1440,
              acceptBare12Hour: acceptBare12Hour,
            ),
      ),
  };

  // Remainder slips come first for quotient-and-remainder answers.
  if (answer is QuotientRemainderAnswer) {
    for (final r in [answer.remainder + 1, answer.remainder - 1]) {
      if (r >= 0) yield QuotientRemainderAnswer(answer.quotient, r);
    }
  }

  final offsets = [
    for (final d in small) ...[d, -d]
  ];
  rng.shuffle(offsets);
  for (final d in offsets) {
    final candidate = make(d);
    if (candidate != null) yield candidate;
  }
  for (var k = 1;; k++) {
    if (small.contains(k)) continue;
    for (final d in [k, -k]) {
      final candidate = make(d);
      if (candidate != null) yield candidate;
    }
  }
}
