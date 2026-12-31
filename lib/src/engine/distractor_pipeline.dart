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
///   equivalent fractions and the `requireSimplest` exception; a decimal
///   that only rounds to the answer, such as 0.45 for 0.5, is a different
///   value and is kept, D85);
/// - displays the same as an earlier distractor;
/// - is negative while [allowNegatives] is false;
/// - is zero while [allowZero] is false;
/// - would put [answer] exactly halfway between it and an earlier
///   distractor (compared by value with [valueKey] and [mirrorKey], so
///   `4/8` and `1/2` count as the same), which would let a learner pick the
///   middle value without working anything out.
///
/// For answers with an order (integers, decimals, fractions, money and
/// durations), the place of [answer] among the sorted choices is drawn
/// first, evenly from 0 to [count] wrong answers below it (D86), so the
/// order of [candidates] never gives it away. Each side then takes the
/// earliest acceptable candidates on that side and, when it has none left,
/// nearby values. If a side cannot be filled (no smaller value is allowed,
/// say), the candidates skipped for being on the full side are used, then
/// the nearby values skipped for it, nearest first, then any nearby value.
/// When [ownNearbyValues] is true, [candidates] already end with the nearby
/// values the generator wants (its choices follow rules the engine's own
/// nearby values do not, such as never ending in 0), so a side they cannot
/// fill gives up its place at once and the engine's nearby values are used
/// only if the candidates run out altogether.
///
/// When [keepFirst] is true, the first candidate is always chosen (unless a
/// rule above drops it): the answer's place is drawn only from those that
/// leave room for it.
List<Answer> selectDistractors({
  required Answer answer,
  required Iterable<Answer> candidates,
  required int count,
  required bool allowNegatives,
  bool allowZero = true,
  bool ownNearbyValues = false,
  bool keepFirst = false,
  required SeededRandom rng,
}) {
  final chosen = <Answer>[];
  if (count <= 0) return chosen;
  final seen = <String>{answer.display};
  final chosenValues = <String>{};
  var examined = 0;

  // How many more wrong answers may go below and above the answer; null
  // when the answer type has no order, or once balancing has given up.
  final ordered = compareToAnswer(answer, answer) != null;
  final firstSide = keepFirst && ordered && candidates.isNotEmpty
      ? compareToAnswer(answer, candidates.first)
      : null;
  final below = !ordered
      ? 0
      : firstSide == null
          ? rng.nextInt(count + 1)
          : rng.nextInt(count) + (firstSide < 0 ? 1 : 0);
  List<int>? left = ordered ? [below, count - below] : null;
  final skipped = <Answer>[];
  final nearbySkipped = <Answer>[];
  var nearbyExamined = 0;
  var fromCandidates = true;

  bool accept(Answer candidate) {
    if (candidate.runtimeType != answer.runtimeType) return false;
    if (!allowNegatives && isNegativeAnswer(candidate)) return false;
    if (!allowZero && isZeroAnswer(candidate)) return false;
    final display = candidate.display;
    if (seen.contains(display) || answer.matches(display)) return false;
    final mirror = mirrorKey(answer, candidate);
    if (mirror != null && chosenValues.contains(mirror)) return false;
    if (left != null) {
      final side = compareToAnswer(answer, candidate)! < 0 ? 0 : 1;
      if (left[side] == 0) {
        (fromCandidates ? skipped : nearbySkipped).add(candidate);
        return false;
      }
      left[side]--;
    }
    seen.add(display);
    if (valueKey(candidate) case final key?) chosenValues.add(key);
    chosen.add(candidate);
    return true;
  }

  // A sync* generator rather than followedBy: [candidates] may be a more
  // specific list (List<IntegerAnswer>), and followedBy would then reject
  // the general Answers from nearbyValues.
  Iterable<Answer> all() sync* {
    yield* candidates;
    fromCandidates = false;
    yield* nearbyValues(answer, rng);
  }

  for (final candidate in all()) {
    if (++examined > maxDistractorCandidates) {
      throw StateError(
        'Could not find $count distractors for ${answer.display} '
        'after $maxDistractorCandidates candidates',
      );
    }
    if (!fromCandidates && ownNearbyValues && left != null) {
      left = null;
      for (final s in skipped) {
        if (accept(s) && chosen.length == count) return chosen;
      }
    }
    if (accept(candidate) && chosen.length == count) return chosen;
    // A side that nearby values have not filled after this many tries
    // cannot be filled (for example no smaller value is allowed), so the
    // place is given up: the skipped mistakes come first, then the skipped
    // nearby values, nearest first, then any value.
    if (!fromCandidates &&
        left != null &&
        ++nearbyExamined == maxBalancedNearbyValues) {
      left = null;
      for (final s in [...skipped, ...nearbySkipped]) {
        if (accept(s) && chosen.length == count) return chosen;
      }
    }
  }
  // nearbyValues is infinite, so the loop only ends by returning or throwing.
  throw StateError('unreachable');
}

/// The most nearby values tried while keeping the answer's place (D86).
const int maxBalancedNearbyValues = 40;

/// Whether [candidate] is below (negative), equal to (zero) or above
/// (positive) [answer], or `null` when the type has no order the learner
/// would sort by (clock times wrap round; ratios, expressions and
/// quotients with remainders have several parts) or the types differ.
int? compareToAnswer(Answer answer, Answer candidate) =>
    switch ((answer, candidate)) {
      (IntegerAnswer(:final value), IntegerAnswer(value: final c)) =>
        c.compareTo(value),
      (
        DecimalAnswer(:final scaledValue, :final decimalPlaces),
        DecimalAnswer(scaledValue: final c, decimalPlaces: final cp),
      ) =>
        _toMillionths(c, cp)
            .compareTo(_toMillionths(scaledValue, decimalPlaces)),
      (
        MoneyAnswer(:final minorUnits, :final currency),
        MoneyAnswer(minorUnits: final c, currency: final cc),
      )
          when cc == currency =>
        c.compareTo(minorUnits),
      (DurationAnswer(:final minutes), DurationAnswer(minutes: final c)) =>
        c.compareTo(minutes),
      (final FractionAnswer a, final FractionAnswer c) =>
        c.value.compareTo(a.value),
      _ => null,
    };

/// A key for the value of [answer] that does not depend on how it is
/// displayed: `4/8` and `1/2` share a key, as do `8.5` and `8.50`. Returns
/// `null` for answer types with no natural order (quotient and remainder).
/// A ratio's key is its parts as written, so `4:6` and `2:3` differ.
String? valueKey(Answer answer) => switch (answer) {
      IntegerAnswer(:final value) => 'i$value',
      DecimalAnswer(:final scaledValue, :final decimalPlaces) =>
        'd${_toMillionths(scaledValue, decimalPlaces)}',
      MoneyAnswer(:final minorUnits, :final currency) =>
        'm$currency$minorUnits',
      DurationAnswer(:final minutes) => 't$minutes',
      ClockTimeAnswer(:final minutesSinceMidnight) => 'c$minutesSinceMidnight',
      FractionAnswer() => _fractionKey(answer.value),
      RatioAnswer(:final parts) => 'r${parts.join(':')}',
      LinearExpressionAnswer(
        :final coefficient,
        :final constant,
        :final variable,
      ) =>
        'l$variable$coefficient,$constant',
      QuadraticExpressionAnswer(
        :final a,
        :final b,
        :final c,
        :final variable,
      ) =>
        'e$variable$a,$b,$c',
      SolutionsAnswer(:final values) => 's${values.join(',')}',
      QuotientRemainderAnswer() || FactorisedAnswer() => null,
    };

/// The [valueKey] of the value on the other side of [answer] from
/// [candidate], at the same distance: for 85 and 84 it is the key of 86.
/// Returns `null` when the types differ, the type has no order, or the
/// mirror value cannot exist (a negative duration, another currency).
String? mirrorKey(Answer answer, Answer candidate) =>
    switch ((answer, candidate)) {
      (IntegerAnswer(:final value), IntegerAnswer(value: final c)) =>
        'i${2 * value - c}',
      (
        DecimalAnswer(:final scaledValue, :final decimalPlaces),
        DecimalAnswer(scaledValue: final c, decimalPlaces: final cp),
      ) =>
        'd${2 * _toMillionths(scaledValue, decimalPlaces) - _toMillionths(c, cp)}',
      (
        MoneyAnswer(:final minorUnits, :final currency),
        MoneyAnswer(minorUnits: final c, currency: final cc),
      )
          when cc == currency =>
        'm$currency${2 * minorUnits - c}',
      (DurationAnswer(:final minutes), DurationAnswer(minutes: final c))
          when 2 * minutes - c >= 0 =>
        't${2 * minutes - c}',
      (
        ClockTimeAnswer(:final minutesSinceMidnight),
        ClockTimeAnswer(minutesSinceMidnight: final c),
      ) =>
        'c${((2 * minutesSinceMidnight - c) % 1440 + 1440) % 1440}',
      (final FractionAnswer a, final FractionAnswer c) =>
        _fractionKey(a.value + a.value - c.value),
      (RatioAnswer(:final parts), RatioAnswer(parts: final c)) =>
        _ratioMirror(parts, c),
      (
        LinearExpressionAnswer(
          :final coefficient,
          :final constant,
          :final variable,
        ),
        LinearExpressionAnswer(
          coefficient: final c,
          constant: final k,
          variable: final v,
        ),
      )
          when v == variable =>
        'l$variable${2 * coefficient - c},${2 * constant - k}',
      (
        QuadraticExpressionAnswer(
          :final a,
          :final b,
          :final c,
          :final variable
        ),
        QuadraticExpressionAnswer(
          a: final a2,
          b: final b2,
          c: final c2,
          variable: final v,
        ),
      )
          when v == variable =>
        'e$variable${2 * a - a2},${2 * b - b2},${2 * c - c2}',
      _ => null,
    };

/// For ratios that differ in exactly one part, the ratio with that part
/// mirrored: for 2:3 and 2:4 it is 2:2 (D80). Otherwise `null`.
String? _ratioMirror(List<int> answer, List<int> candidate) {
  if (answer.length != candidate.length) return null;
  final differing = [
    for (var i = 0; i < answer.length; i++)
      if (answer[i] != candidate[i]) i,
  ];
  if (differing.length != 1) return null;
  final mirrored = [...answer];
  final i = differing.single;
  mirrored[i] = 2 * answer[i] - candidate[i];
  return 'r${mirrored.join(':')}';
}

int _toMillionths(int scaledValue, int decimalPlaces) {
  var v = scaledValue;
  for (var i = decimalPlaces; i < 6; i++) {
    v *= 10;
  }
  return v;
}

String _fractionKey(Fraction f) => 'f${f.numerator}/${f.denominator}';

/// Whether [answer] is zero. A duration is zero at 0 minutes and a
/// quotient and remainder at 0 r 0; a clock time is never zero (midnight is
/// a time of day).
bool isZeroAnswer(Answer answer) => switch (answer) {
      IntegerAnswer(:final value) => value == 0,
      DecimalAnswer(:final scaledValue) => scaledValue == 0,
      FractionAnswer(:final numerator) => numerator == 0,
      MoneyAnswer(:final minorUnits) => minorUnits == 0,
      QuotientRemainderAnswer(:final quotient, :final remainder) =>
        quotient == 0 && remainder == 0,
      DurationAnswer(:final minutes) => minutes == 0,
      SolutionsAnswer(:final values) =>
        values.length == 1 && values.single == Fraction.zero,
      ClockTimeAnswer() ||
      RatioAnswer() ||
      LinearExpressionAnswer() ||
      QuadraticExpressionAnswer() ||
      FactorisedAnswer() =>
        false,
    };

/// Whether [answer] is a negative value, has only negative solutions, or is an
/// expression that starts with a minus sign, such as `−3n − 2`.
bool isNegativeAnswer(Answer answer) => switch (answer) {
      IntegerAnswer(:final value) => value < 0,
      DecimalAnswer(:final scaledValue) => scaledValue < 0,
      FractionAnswer(:final numerator) => numerator < 0,
      MoneyAnswer(:final minorUnits) => minorUnits < 0,
      LinearExpressionAnswer(:final coefficient, :final constant) =>
        coefficient < 0 && constant <= 0,
      QuadraticExpressionAnswer(:final a) => a < 0,
      FactorisedAnswer(:final factor) => factor < 0,
      SolutionsAnswer(:final values) => values.every((v) => v.isNegative),
      QuotientRemainderAnswer() ||
      DurationAnswer() ||
      ClockTimeAnswer() ||
      RatioAnswer() =>
        false,
    };

/// An endless sequence of plausible values near [answer], of the same type:
/// first a shuffled handful of typical slips (for example ±1, ±10, ±5p,
/// ±15 minutes), then steadily larger offsets.
Iterable<Answer> nearbyValues(Answer answer, SeededRandom rng) sync* {
  final (List<int> small, Answer? Function(int offset) make) = switch (answer) {
    IntegerAnswer(
      :final value,
      :final unit,
      :final variable,
      :final powerBase,
    ) =>
      (
        const [1, 2, 3, 10],
        (int d) => IntegerAnswer(value + d,
            unit: unit, variable: variable, powerBase: powerBase),
      ),
    DecimalAnswer(:final scaledValue, :final decimalPlaces, :final unit) => (
        const [1, 2, 10],
        (int d) => DecimalAnswer(scaledValue + d, decimalPlaces, unit: unit),
      ),
    FractionAnswer() => (
        const [1, 2],
        (int d) {
          // Zero is never a plausible nearby fraction, whichever generator
          // asks (zeroAnswersPossible covers the strategies' candidates).
          final value = answer.value + Fraction(d, answer.value.denominator);
          return value == Fraction.zero
              ? null
              : FractionAnswer.of(
                  value,
                  requireSimplest: answer.requireSimplest,
                  preferMixed: answer.preferMixed,
                );
        },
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
    // A ratio's last part is moved; its parts stay positive.
    RatioAnswer(:final parts) => (
        const [1, 2],
        (int d) => parts.last + d <= 0
            ? null
            : RatioAnswer([...parts.take(parts.length - 1), parts.last + d]),
      ),
    LinearExpressionAnswer(
      :final coefficient,
      :final constant,
      :final variable,
    ) =>
      (
        const [1, 2, 3],
        (int d) => LinearExpressionAnswer(
              coefficient,
              constant + d,
              variable: variable,
            ),
      ),
    QuadraticExpressionAnswer(
      :final a,
      :final b,
      :final c,
      :final variable,
    ) =>
      (
        const [1, 2, 3],
        (int d) => QuadraticExpressionAnswer(a, b + d, c, variable: variable),
      ),
    // The number in the last bracket is moved.
    FactorisedAnswer(
      :final brackets,
      :final factor,
      :final timesVariable,
      :final variable,
    ) =>
      (
        const [1, 2, 3],
        (int d) => brackets.last.$2 + d == 0
            ? null
            : FactorisedAnswer(
                [
                  ...brackets.take(brackets.length - 1),
                  (brackets.last.$1, brackets.last.$2 + d),
                ],
                factor: factor,
                timesVariable: timesVariable,
                variable: variable,
              ),
      ),
    // The largest solution is moved.
    SolutionsAnswer(:final values, :final decimalPlaces, :final variable) => (
        const [1, 2, 3],
        (int d) {
          final moved = values.last + Fraction.whole(d);
          return values.contains(moved)
              ? null
              : SolutionsAnswer(
                  [...values.take(values.length - 1), moved],
                  decimalPlaces: decimalPlaces,
                  variable: variable,
                );
        },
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
