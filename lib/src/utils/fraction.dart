import 'package:meta/meta.dart';

import 'number_utils.dart';

/// An exact rational number, always stored in simplest form.
///
/// The denominator is always positive and the sign is carried by the
/// numerator, so `Fraction(6, -8)` equals `Fraction(-3, 4)`. Arithmetic is
/// exact; there is no floating point anywhere.
///
/// Values are meant for school-sized numbers. Numerators and denominators
/// must stay below 2^53 in magnitude so that results are identical on the web.
@immutable
final class Fraction implements Comparable<Fraction> {
  /// Creates the fraction [numerator]/[denominator], simplified.
  ///
  /// Throws an [ArgumentError] if [denominator] is zero.
  factory Fraction(int numerator, int denominator) {
    if (denominator == 0) {
      throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
    }
    final divisor = gcd(numerator, denominator);
    final sign = denominator < 0 ? -1 : 1;
    return Fraction._(
      sign * numerator ~/ divisor,
      sign * denominator ~/ divisor,
    );
  }

  /// Creates the whole number [value] as a fraction (`value/1`).
  const Fraction.whole(int value)
      : numerator = value,
        denominator = 1;

  const Fraction._(this.numerator, this.denominator);

  /// Zero.
  static const Fraction zero = Fraction.whole(0);

  /// One.
  static const Fraction one = Fraction.whole(1);

  /// The numerator in simplest form; carries the sign.
  final int numerator;

  /// The denominator in simplest form; always positive.
  final int denominator;

  /// Whether this fraction is a whole number.
  bool get isWhole => denominator == 1;

  /// Whether this fraction is less than zero.
  bool get isNegative => numerator < 0;

  /// Whether the absolute value is at least 1 and not whole (for example
  /// 3/2), so it can be written as a mixed number.
  bool get isImproper => numerator.abs() > denominator && !isWhole;

  /// The whole-number part, rounded towards zero (for example 1 for 7/4 and
  /// -1 for -7/4).
  int get wholePart => numerator ~/ denominator;

  /// The fractional part left after [wholePart], with the same sign as this
  /// fraction (for example 3/4 for 7/4 and -3/4 for -7/4).
  Fraction get fractionalPart =>
      Fraction._(numerator.remainder(denominator), denominator);

  /// Adds [other] to this fraction.
  Fraction operator +(Fraction other) => Fraction(
        numerator * other.denominator + other.numerator * denominator,
        denominator * other.denominator,
      );

  /// Subtracts [other] from this fraction.
  Fraction operator -(Fraction other) => Fraction(
        numerator * other.denominator - other.numerator * denominator,
        denominator * other.denominator,
      );

  /// Multiplies this fraction by [other].
  Fraction operator *(Fraction other) => Fraction(
        numerator * other.numerator,
        denominator * other.denominator,
      );

  /// Divides this fraction by [other].
  ///
  /// Throws an [ArgumentError] if [other] is zero.
  Fraction operator /(Fraction other) {
    if (other.numerator == 0) {
      throw ArgumentError.value(other, 'other', 'cannot divide by zero');
    }
    return Fraction(
      numerator * other.denominator,
      denominator * other.numerator,
    );
  }

  /// The negation of this fraction.
  Fraction operator -() => Fraction._(-numerator, denominator);

  /// Whether this fraction is less than [other].
  bool operator <(Fraction other) => compareTo(other) < 0;

  /// Whether this fraction is less than or equal to [other].
  bool operator <=(Fraction other) => compareTo(other) <= 0;

  /// Whether this fraction is greater than [other].
  bool operator >(Fraction other) => compareTo(other) > 0;

  /// Whether this fraction is greater than or equal to [other].
  bool operator >=(Fraction other) => compareTo(other) >= 0;

  @override
  int compareTo(Fraction other) =>
      (numerator * other.denominator).compareTo(other.numerator * denominator);

  @override
  bool operator ==(Object other) =>
      other is Fraction &&
      other.numerator == numerator &&
      other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  /// Returns the fraction as `"n/d"`, or `"n"` when it is whole.
  ///
  /// Uses an ASCII hyphen-minus for negatives; display code that wants a
  /// Unicode minus formats the parts itself.
  @override
  String toString() => isWhole ? '$numerator' : '$numerator/$denominator';
}
