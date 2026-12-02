/// Small integer helpers shared by generators, distractors and answers.
///
/// All functions work on whole numbers only, so results are identical on every
/// platform.
library;

/// Returns the greatest common divisor of [a] and [b] (always non-negative).
///
/// `gcd(0, 0)` is 0.
int gcd(int a, int b) {
  var x = a.abs();
  var y = b.abs();
  while (y != 0) {
    final t = x % y;
    x = y;
    y = t;
  }
  return x;
}

/// Returns the least common multiple of [a] and [b] (always non-negative).
///
/// `lcm` with a zero argument is 0.
int lcm(int a, int b) {
  if (a == 0 || b == 0) return 0;
  return (a ~/ gcd(a, b) * b).abs();
}

/// Returns the decimal digits of the absolute value of [n], least significant
/// first. `digitsOf(0)` is `[0]`.
///
/// For example `digitsOf(305)` is `[5, 0, 3]` (ones, tens, hundreds).
List<int> digitsOf(int n) {
  var x = n.abs();
  if (x == 0) return const [0];
  final digits = <int>[];
  while (x > 0) {
    digits.add(x % 10);
    x ~/= 10;
  }
  return digits;
}

/// Returns how many column additions produce a carry when adding the
/// non-negative numbers [a] and [b] in columns.
///
/// For example `carryCount(47, 38)` is 1 (7 + 8 = 15 carries into the tens).
int carryCount(int a, int b) {
  _checkNonNegative(a, 'a');
  _checkNonNegative(b, 'b');
  var carries = 0;
  var carry = 0;
  var x = a;
  var y = b;
  while (x > 0 || y > 0) {
    final sum = x % 10 + y % 10 + carry;
    carry = sum >= 10 ? 1 : 0;
    carries += carry;
    x ~/= 10;
    y ~/= 10;
  }
  return carries;
}

/// Returns how many columns need to borrow when subtracting [b] from [a] in
/// columns, where `a >= b >= 0`.
///
/// For example `borrowCount(52, 38)` is 1 (2 − 8 borrows from the tens).
int borrowCount(int a, int b) {
  _checkNonNegative(b, 'b');
  if (a < b) {
    throw ArgumentError('borrowCount needs a >= b, got a = $a, b = $b');
  }
  var borrows = 0;
  var borrow = 0;
  var x = a;
  var y = b;
  while (x > 0 || y > 0) {
    final top = x % 10 - borrow;
    final bottom = y % 10;
    borrow = top < bottom ? 1 : 0;
    borrows += borrow;
    x ~/= 10;
    y ~/= 10;
  }
  return borrows;
}

/// Returns whether [n] is a prime number.
bool isPrime(int n) {
  if (n < 2) return false;
  if (n % 2 == 0) return n == 2;
  for (var d = 3; d * d <= n; d += 2) {
    if (n % d == 0) return false;
  }
  return true;
}

void _checkNonNegative(int value, String name) {
  if (value < 0) throw ArgumentError.value(value, name, 'must not be negative');
}
