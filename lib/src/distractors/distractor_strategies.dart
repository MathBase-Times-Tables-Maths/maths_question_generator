/// Mistake-based distractor strategies (spec §9).
///
/// Each strategy is a pure function of a question's numbers. It returns the
/// answer a learner would give after making one particular mistake, or
/// `null` (or an empty list) when that mistake does not change the answer.
/// The engine, not the strategies, removes candidates that are invalid,
/// repeated, negative when negatives are off, or accepted by the answer.
library;

import '../core/answer.dart';
import '../core/question.dart';
import '../core/seeded_random.dart';
import '../utils/number_utils.dart';

int _fromDigits(List<int> digits) {
  var v = 0;
  for (var i = digits.length - 1; i >= 0; i--) {
    v = v * 10 + digits[i];
  }
  return v;
}

// --------------------------------------------------------------------------
// Whole numbers

/// Off by one: [n] + 1 or [n] − 1, the direction chosen by [rng].
///
/// Only one direction is offered, so the correct answer is never the middle
/// of three consecutive choices.
int offByOne(int n, SeededRandom rng) => rng.nextBool() ? n + 1 : n - 1;

/// Forgot to carry: column addition of [a] + [b] that drops every carry,
/// so 47 + 38 → 75. Returns `null` when there is no carry or an operand is
/// negative.
int? forgotToCarry(int a, int b) {
  if (a < 0 || b < 0 || carryCount(a, b) == 0) return null;
  final da = digitsOf(a);
  final db = digitsOf(b);
  final columns = da.length > db.length ? da.length : db.length;
  return _fromDigits([
    for (var p = 0; p < columns; p++)
      ((p < da.length ? da[p] : 0) + (p < db.length ? db[p] : 0)) % 10,
  ]);
}

/// Forgot to exchange: column subtraction of [a] − [b] that takes the
/// smaller digit from the larger in every column, so 52 − 17 → 45. Returns
/// `null` unless a ≥ b ≥ 0 and an exchange is needed.
int? forgotToBorrow(int a, int b) {
  if (b < 0 || a < b || borrowCount(a, b) == 0) return null;
  final da = digitsOf(a);
  final db = digitsOf(b);
  return _fromDigits([
    for (var p = 0; p < da.length; p++)
      ((p < db.length ? db[p] : 0) - da[p]).abs(),
  ]);
}

/// Exchanged twice: in column subtraction of [a] − [b], a ten taken from
/// the tens column one time too many when exchanging, so 52 − 17 → 25
/// (D86). Returns `null` unless a ≥ b ≥ 0, an exchange is needed and the
/// answer is at least 10.
int? exchangedTwice(int a, int b) {
  if (b < 0 || a < b || borrowCount(a, b) == 0 || a - b < 10) return null;
  return a - b - 10;
}

/// Did not carry the remainder: short division of [dividend] by
/// [divisor] that drops the remainder at each digit instead of carrying
/// it to the next, so 96 ÷ 4 → 21 (9 ÷ 4 = 2, then 6 ÷ 4 = 1) instead of
/// 24 (D86). Returns `null` when that gives the right answer or 0, or the
/// inputs are not positive.
int? remainderNotCarried(int dividend, int divisor) {
  if (dividend <= 0 || divisor <= 1) return null;
  var wrong = 0;
  for (final d in digitsOf(dividend).reversed) {
    wrong = wrong * 10 + d ~/ divisor;
  }
  return wrong == 0 || wrong == dividend ~/ divisor ? null : wrong;
}

/// Digit swap: the digits of [n] reversed, keeping its sign, so 85 → 58.
/// Returns `null` for single digits, numbers ending in 0 and palindromes.
int? digitSwap(int n) {
  final digits = digitsOf(n);
  if (digits.length < 2 || digits.first == 0) return null;
  final swapped = _fromDigits(digits.reversed.toList());
  if (swapped == n.abs()) return null;
  return n < 0 ? -swapped : swapped;
}

/// Place-value error: a zero written into the tens, so 85 → 805 and
/// −85 → −805. Returns `null` when [n] has fewer than two digits.
int? placeValueError(int n) {
  final size = n.abs();
  if (size < 10) return null;
  final wrong = size ~/ 10 * 100 + size % 10;
  return n < 0 ? -wrong : wrong;
}

/// Sign error: the right size with the wrong sign, so −9 → 9. Returns
/// `null` for 0.
int? signError(int n) => n == 0 ? null : -n;

/// Times-table neighbours: the facts next to [x] × [y] in the tables, so
/// 7 × 8 → 48 (6 × 8), 56 + 8 = 64 (8 × 8), 49 (7 × 7) and 63 (7 × 9).
/// Facts with a factor below 1 are skipped.
List<int> timesTableNeighbours(int x, int y) {
  final sx = x.abs();
  final sy = y.abs();
  final sign = (x < 0) != (y < 0) ? -1 : 1;
  return [
    if (sx > 1) (sx - 1) * sy * sign,
    (sx + 1) * sy * sign,
    if (sy > 1) sx * (sy - 1) * sign,
    sx * (sy + 1) * sign,
  ];
}

// --------------------------------------------------------------------------
// Division with a remainder

/// Remainder errors for [quotient] r [remainder] when dividing by
/// [divisor]: remainder one too big (only if still below the divisor),
/// quotient one too big, quotient and remainder swapped, remainder
/// forgotten; then quotient and remainder slips in both directions.
List<QuotientRemainderAnswer> remainderErrors(
  int quotient,
  int remainder,
  int divisor,
) =>
    [
      if (remainder + 1 < divisor)
        QuotientRemainderAnswer(quotient, remainder + 1),
      QuotientRemainderAnswer(quotient + 1, remainder),
      if (remainder != quotient) QuotientRemainderAnswer(remainder, quotient),
      QuotientRemainderAnswer(quotient, 0),
      if (quotient > 0) QuotientRemainderAnswer(quotient - 1, remainder),
      if (remainder > 1) QuotientRemainderAnswer(quotient, remainder - 1),
      QuotientRemainderAnswer(quotient + 2, remainder),
      if (quotient > 1) QuotientRemainderAnswer(quotient - 2, remainder),
      QuotientRemainderAnswer(quotient + 10, remainder),
      QuotientRemainderAnswer(quotient + 5, remainder),
    ];

// --------------------------------------------------------------------------
// Decimals

/// Place-value errors for a decimal: ten times too big and ten times too
/// small, so 8.5 → 85.0 and 0.85. The second is left out when the answer
/// already has [maxDecimalPlaces] places.
List<DecimalAnswer> decimalPlaceValueErrors(DecimalAnswer answer) => [
      DecimalAnswer(
        answer.scaledValue * 10,
        answer.decimalPlaces,
        unit: answer.unit,
      ),
      if (answer.decimalPlaces < maxDecimalPlaces)
        DecimalAnswer(
          answer.scaledValue,
          answer.decimalPlaces + 1,
          unit: answer.unit,
        ),
    ];

/// The most decimal places a [DecimalAnswer] may have.
const int maxDecimalPlaces = 6;

// --------------------------------------------------------------------------
// Money

/// Pounds and pence confused: the pence read as pounds (£12.50 → £1,250),
/// and, for whole pounds, the pounds read as pence (£12 → 12p).
///
/// The spec's "12.5p" has no exact representation in minor units, so it is
/// only produced for whole amounts.
List<MoneyAnswer> poundsPenceConfusion(MoneyAnswer answer) => [
      MoneyAnswer(answer.minorUnits * 100, currency: answer.currency),
      if (answer.minorUnits % 100 == 0 && answer.minorUnits != 0)
        MoneyAnswer(answer.minorUnits ~/ 100, currency: answer.currency),
    ];

/// Forgot to carry pence: adding [a] and [b] (in minor units) without
/// carrying 100p into the pounds, so £3.75 + £1.50 → £4.25. Returns `null`
/// when the pence do not reach 100.
MoneyAnswer? forgotToCarryPence(int a, int b, {String currency = 'GBP'}) {
  if (a < 0 || b < 0 || a % 100 + b % 100 < 100) return null;
  return MoneyAnswer(
    (a ~/ 100 + b ~/ 100) * 100 + (a % 100 + b % 100) % 100,
    currency: currency,
  );
}

// --------------------------------------------------------------------------
// Time

/// The 100-minute hour: the time from [start] to [end] (minutes since
/// midnight) worked out by subtracting the times as if they were decimals,
/// exchanging 1 hour for 100 minutes instead of 60. So 1:45 to 2:10 →
/// 2.10 − 1.45 = 0.65 → 65 minutes (correct: 25), and 1:45 to 3:10 →
/// 1.65 → 1 hour 65 minutes = 125 minutes (correct: 85).
///
/// Returns `null` when no exchange is needed (the decimal method then gives
/// the right answer) or [end] is not after [start].
DurationAnswer? hundredMinuteHour(int start, int end) {
  if (end <= start || end % 60 >= start % 60) return null;
  final wrong = (end ~/ 60 * 100 + end % 60) - (start ~/ 60 * 100 + start % 60);
  return DurationAnswer(wrong ~/ 100 * 60 + wrong % 100);
}

/// Forgot to change the hour: adding [minutes] to [start] (minutes since
/// midnight) without carrying the extra hour when the minutes pass 60. Whole
/// hours in [minutes] are still added. So 10:50 am + 30 minutes → 10:20 am
/// (correct: 11:20 am), and 10:50 am + 90 minutes → 11:20 am (correct:
/// 12:20 pm).
///
/// Returns `null` when the minutes do not pass 60.
ClockTimeAnswer? forgotToChangeHour(
  int start,
  int minutes, {
  bool acceptBare12Hour = true,
}) {
  if (minutes < 0 || start % 60 + minutes % 60 < 60) return null;
  final hour = start ~/ 60 + minutes ~/ 60;
  final minute = (start % 60 + minutes % 60) % 60;
  return ClockTimeAnswer(
    (hour * 60 + minute) % 1440,
    acceptBare12Hour: acceptBare12Hour,
  );
}

/// A clock slip (D56): [answer] [minutes] later or earlier, the direction
/// chosen by [rng], so 3:45 pm → 4:45 pm or 2:45 pm for an hour out, and
/// 3:40 pm or 3:50 pm for 5 minutes out. Wraps round midnight.
ClockTimeAnswer clockSlip(
  ClockTimeAnswer answer,
  int minutes,
  SeededRandom rng,
) =>
    ClockTimeAnswer(
      (answer.minutesSinceMidnight + (rng.nextBool() ? minutes : -minutes)) %
          1440,
      acceptBare12Hour: answer.acceptBare12Hour,
    );

/// A duration slip (D56): [answer] [minutes] longer or shorter, the
/// direction chosen by [rng]. Returns `null` when the shorter length would
/// not be positive.
DurationAnswer? durationSlip(
  DurationAnswer answer,
  int minutes,
  SeededRandom rng,
) {
  final slipped = answer.minutes + (rng.nextBool() ? minutes : -minutes);
  return slipped > 0 ? DurationAnswer(slipped) : null;
}

/// am/pm error: the same clock time twelve hours away, so 3:45 pm →
/// 3:45 am.
ClockTimeAnswer amPmError(ClockTimeAnswer answer) => ClockTimeAnswer(
      (answer.minutesSinceMidnight + 720) % 1440,
      acceptBare12Hour: answer.acceptBare12Hour,
    );

/// Dropped zero: a zero inside a quotient left out in short division, so
/// 816 ÷ 8 = 102 → 12 and 1,020 → 120. Only zeros between non-zero digits
/// are dropped; trailing zeros are kept. Returns `null` when [n] has no
/// such zero (for example 1,200).
int? droppedZero(int n) {
  final digits = digitsOf(n);
  var low = 0;
  while (low < digits.length && digits[low] == 0) {
    low++;
  }
  final kept = [
    for (final (i, d) in digits.indexed)
      if (d != 0 || i < low) d,
  ];
  if (kept.length == digits.length) return null;
  final v = _fromDigits(kept);
  return n < 0 ? -v : v;
}

/// Whether [question] involves a negative number: a negative answer, or a
/// negative whole number in its `operands` metadata. Used by the
/// arithmetic generators for `negativeAnswersPossible` (D33).
bool involvesNegative(Question question) {
  final answer = question.answer;
  if (answer is IntegerAnswer && answer.value < 0) return true;
  final operands = question.metadata['operands'];
  return operands is List && operands.any((o) => o is int && o < 0);
}

/// Wraps whole-number candidates as [IntegerAnswer]s with [unit] and
/// [variable], skipping `null`s.
List<Answer> integerCandidates(
  Iterable<int?> values, {
  String? unit,
  String? variable,
}) =>
    [
      for (final v in values)
        if (v != null) IntegerAnswer(v, unit: unit, variable: variable),
    ];
