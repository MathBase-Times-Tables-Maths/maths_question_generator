import '../utils/number_utils.dart';
import 'expression.dart';

/// Written calculation methods shared by the arithmetic generators. Each
/// writes child-friendly steps to a [StepWriter].

int _pow10(int power) {
  var v = 1;
  for (var i = 0; i < power; i++) {
    v *= 10;
  }
  return v;
}

/// The non-zero place-value parts of [n], largest first: 347 → 300, 40, 7.
List<int> placeValueParts(int n) {
  final digits = digitsOf(n);
  return [
    for (var p = digits.length - 1; p >= 0; p--)
      if (digits[p] != 0) digits[p] * _pow10(p),
  ];
}

/// A place value of [scaled] / 10^[decimalPlaces] for an [Expr]: an [int]
/// when it is whole, otherwise a [DecimalTerm] without trailing zeros.
Object placeValueTerm(int scaled, int decimalPlaces) {
  var v = scaled;
  var places = decimalPlaces;
  while (places > 0 && v % 10 == 0) {
    v ~/= 10;
    places--;
  }
  return places == 0 ? v : DecimalTerm(v, places);
}

/// Writes column addition of [a] + [b] (both non-negative), one step per
/// column, starting with the rightmost column: the ones, or with
/// [decimalPlaces] the smallest decimal place.
///
/// With [decimalPlaces], [a] and [b] are scaled by 10^[decimalPlaces] and
/// lined up on the decimal point, so the first columns are the tenths,
/// hundredths and so on.
void columnAddition(StepWriter w, int a, int b, {int decimalPlaces = 0}) {
  final dp = decimalPlaces;
  final da = digitsOf(a);
  final db = digitsOf(b);
  final columns = da.length > db.length ? da.length : db.length;
  var carry = 0;
  for (var p = 0; p < columns; p++) {
    final digits = [
      if (p < da.length) da[p],
      if (p < db.length) db[p],
    ];
    final total = digits.fold(carry, (s, d) => s + d);
    final pv = _pow10(p);
    if (digits.length == 1 && carry == 0) {
      w.add(w.strings.stepCopyColumn(p - dp, w.n(total)));
      continue;
    }
    final last = p == columns - 1;
    final carriesOut = total >= 10 && !last;
    final terms = <Object>[];
    for (final d in [...digits, if (carry > 0) carry]) {
      if (terms.isNotEmpty) terms.add(Op.plus);
      terms.add(placeValueTerm(d * pv, dp));
    }
    w.add(
      w.strings.stepAddColumn(
        p - dp,
        [for (final d in digits) w.n(d)],
        carry > 0 ? w.n(carry) : null,
        w.n(total),
        write: carriesOut ? w.n(total % 10) : null,
        carry: carriesOut ? w.n(total ~/ 10) : null,
      ),
      Expr(terms).equals(placeValueTerm(total * pv, dp)),
    );
    carry = carriesOut ? total ~/ 10 : 0;
  }
}

/// Writes column subtraction of [a] − [b] (with a ≥ b ≥ 0), exchanging where
/// needed. With a null [w], only works out the result.
///
/// Returns whether an exchange had to pass through a zero digit of [a] (for
/// example 503 − 128).
///
/// With [decimalPlaces], [a] and [b] are scaled by 10^[decimalPlaces] and
/// lined up on the decimal point, as in [columnAddition].
bool columnSubtraction(
  StepWriter? w,
  int a,
  int b, {
  int decimalPlaces = 0,
}) {
  final dp = decimalPlaces;
  if (b < 0 || a < b) {
    throw ArgumentError('columnSubtraction needs a >= b >= 0, got $a, $b');
  }
  final working = digitsOf(a).toList();
  final db = digitsOf(b);
  final columns = working.length;
  var acrossZero = false;
  for (var p = 0; p < columns; p++) {
    final bottom = p < db.length && b != 0 ? db[p] : null;
    final top = working[p];
    if (bottom != null && top < bottom) {
      var j = p + 1;
      while (working[j] == 0) {
        j++;
      }
      if (j > p + 1) acrossZero = true;
      working[j]--;
      for (var k = j - 1; k > p; k--) {
        working[k] = 9;
      }
      working[p] += 10;
      if (w != null) {
        final terms = <Object>[placeValueTerm(a, dp), Op.equals];
        for (var k = columns - 1; k >= 0; k--) {
          if (working[k] == 0) continue;
          if (terms.length > 2) terms.add(Op.plus);
          terms.add(placeValueTerm(working[k] * _pow10(k), dp));
        }
        w.add(
          w.strings.stepExchange(w.n(top), w.n(bottom), j - dp, p - dp),
          Expr(terms),
        );
      }
    }
    if (w == null) continue;
    final pv = _pow10(p);
    if (bottom == null) {
      // A leading zero left by an exchange is not written.
      if (working[p] == 0 && p == columns - 1) continue;
      w.add(w.strings.stepCopyColumn(p - dp, w.n(working[p])));
    } else {
      final result = working[p] - bottom;
      w.add(
        w.strings.stepSubtractColumn(
          p - dp,
          w.n(working[p]),
          w.n(bottom),
          w.n(result),
        ),
        Expr([
          placeValueTerm(working[p] * pv, dp),
          Op.minus,
          placeValueTerm(bottom * pv, dp),
        ]).equals(placeValueTerm(result * pv, dp)),
      );
    }
  }
  return acrossZero;
}

/// Writes a multiplication of [a] × [b] (both positive), choosing the
/// method: a times-table fact, partitioning, or long multiplication.
void writtenMultiplication(StepWriter w, int a, int b) {
  final product = a * b;
  if (a < 10 && b < 10) {
    w.add(
      w.strings.stepTimesTableFact(w.n(b)),
      Expr([a, Op.times, b]).equals(product),
    );
    return;
  }
  if (a < 10 || b < 10) {
    final (big, small) = a >= b ? (a, b) : (b, a);
    final parts = placeValueParts(big);
    if (parts.length > 1) {
      w.add(
        w.strings.stepPartition(w.n(big), [for (final x in parts) w.n(x)]),
        Expr([big, Op.equals, ..._joined(parts, Op.plus)]),
      );
    }
    for (final part in parts) {
      w.add(
        w.strings.stepMultiplyPart(w.n(part), w.n(small)),
        Expr([part, Op.times, small]).equals(part * small),
      );
    }
    if (parts.length > 1) {
      w.add(
        w.strings.stepAddParts(),
        Expr(_joined([for (final x in parts) x * small], Op.plus))
            .equals(product),
      );
    }
    return;
  }
  // Long multiplication: a × each place value of b, ones first.
  final rows = placeValueParts(b).reversed.toList();
  for (final value in rows) {
    w.add(
      w.strings.stepMultiplyByPlace(w.n(a), w.n(value), _powerOf(value)),
      Expr([a, Op.times, value]).equals(a * value),
    );
  }
  if (rows.length > 1) {
    w.add(
      w.strings.stepAddParts(),
      Expr(_joined([for (final v in rows) a * v], Op.plus)).equals(product),
    );
  }
}

/// Writes short division (divisor up to 9) or long division (divisor 10 or
/// more) of [dividend] by [divisor].
void writtenDivision(StepWriter w, int dividend, int divisor) {
  final digits = digitsOf(dividend).reversed.toList();
  var i = 0;
  var working = digits[0];
  while (working < divisor && i < digits.length - 1) {
    i++;
    working = working * 10 + digits[i];
  }
  if (i > 0) {
    w.add(
      w.strings.stepDivisionStart(w.n(divisor), w.n(digits[0]), w.n(working)),
    );
  }
  final long = divisor >= 10;
  for (; i < digits.length; i++) {
    final q = working ~/ divisor;
    final r = working % divisor;
    final last = i == digits.length - 1;
    final next = last ? null : r * 10 + digits[i + 1];
    if (long) {
      w.add(
        w.strings.stepLongDivision(
          w.n(working),
          w.n(divisor),
          w.n(q),
          w.n(q * divisor),
          w.n(r),
          next: next == null ? null : w.n(next),
        ),
        Expr([working, Op.minus, q * divisor]).equals(r),
      );
    } else {
      w.add(
        w.strings.stepShortDivision(
          w.n(working),
          w.n(divisor),
          w.n(q),
          w.n(r),
          carry: !last,
        ),
        Expr([working, Op.divide, divisor]).equals(r == 0 ? q : (q, r)),
      );
    }
    if (next != null) working = next;
  }
}

int _powerOf(int placeValue) {
  var p = 0;
  var v = placeValue;
  while (v >= 10 && v % 10 == 0) {
    v ~/= 10;
    p++;
  }
  return p;
}

List<Object> _joined(List<int> values, Op op) => [
      for (final (i, v) in values.indexed) ...[if (i > 0) op, v],
    ];
