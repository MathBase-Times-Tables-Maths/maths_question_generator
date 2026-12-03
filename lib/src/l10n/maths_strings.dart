/// All user-facing text, so that other languages can be added without
/// touching generator logic (spec §10).
///
/// To translate, extend [EnglishMathsStrings] and override what you need.
/// Members added in later versions then fall back to English instead of
/// breaking your translation.
///
/// Changing the active strings changes text only, never numbers.
abstract base class MathsStrings {
  /// Allows subclasses to be constant.
  const MathsStrings();

  /// The minus sign used in displayed numbers.
  String get minusSign;

  /// Formats a whole number, for example `1,250` or `−5`.
  String formatInteger(int value);

  /// Formats a number given as [scaledValue] / 10^[decimalPlaces] with exactly
  /// [decimalPlaces] digits after the decimal point, for example `4.50`.
  String formatDecimal(int scaledValue, int decimalPlaces);

  /// Attaches a [unit] to an already formatted [number], for example
  /// `250 g` or `15%`.
  String withUnit(String number, String unit);

  /// Formats a fraction. When [mixed] is true and the fraction is improper,
  /// it is written as a mixed number (for example `1 1/2`).
  String formatFraction(int numerator, int denominator, {bool mixed = false});

  /// Formats a quotient with a remainder, for example `7 r 2`.
  String formatQuotientRemainder(int quotient, int remainder);

  /// Formats an amount of money in minor units, for example `£12.50` or
  /// `45p`. [currency] is an ISO 4217 code such as `GBP`.
  String formatMoney(int minorUnits, String currency);

  /// Formats a length of time, for example `1 hour 20 minutes`.
  String formatDuration(int minutes);

  /// Formats a time of day, for example `3:45 pm`.
  String formatClockTime(int minutesSinceMidnight);
}

/// UK English text. This is the default everywhere.
base class EnglishMathsStrings extends MathsStrings {
  /// Creates the UK English strings.
  const EnglishMathsStrings();

  /// Currency symbols for the major and minor unit, by ISO 4217 code.
  static const Map<String, (String major, String minor)> currencySymbols = {
    'GBP': ('£', 'p'),
    'EUR': ('€', 'c'),
    'USD': (r'$', 'c'),
  };

  @override
  String get minusSign => '\u2212';

  @override
  String formatInteger(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer(value < 0 ? minusSign : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  String formatDecimal(int scaledValue, int decimalPlaces) {
    if (decimalPlaces == 0) return formatInteger(scaledValue);
    final digits = scaledValue.abs().toString().padLeft(decimalPlaces + 1, '0');
    final split = digits.length - decimalPlaces;
    final whole = formatInteger(int.parse(digits.substring(0, split)));
    final sign = scaledValue < 0 ? minusSign : '';
    return '$sign$whole.${digits.substring(split)}';
  }

  @override
  String withUnit(String number, String unit) =>
      unit == '%' ? '$number%' : '$number $unit';

  @override
  String formatFraction(int numerator, int denominator, {bool mixed = false}) {
    final sign =
        (numerator < 0) != (denominator < 0) && numerator != 0 ? minusSign : '';
    final n = numerator.abs();
    final d = denominator.abs();
    if (d == 1) return '$sign$n';
    if (mixed && n > d) {
      final whole = n ~/ d;
      final rest = n % d;
      return rest == 0 ? '$sign$whole' : '$sign$whole $rest/$d';
    }
    return '$sign$n/$d';
  }

  @override
  String formatQuotientRemainder(int quotient, int remainder) =>
      '${formatInteger(quotient)} r ${formatInteger(remainder)}';

  @override
  String formatMoney(int minorUnits, String currency) {
    final (major, minor) = currencySymbols[currency] ?? ('$currency ', '');
    final sign = minorUnits < 0 ? minusSign : '';
    final amount = minorUnits.abs();
    if (amount > 0 && amount < 100 && minor.isNotEmpty) {
      return '$sign$amount$minor';
    }
    return '$sign$major${formatDecimal(amount, 2)}';
  }

  @override
  String formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    String plural(int n, String word) => n == 1 ? '1 $word' : '$n ${word}s';
    if (hours == 0) return plural(rest, 'minute');
    if (rest == 0) return plural(hours, 'hour');
    return '${plural(hours, 'hour')} ${plural(rest, 'minute')}';
  }

  @override
  String formatClockTime(int minutesSinceMidnight) {
    final hour24 = minutesSinceMidnight ~/ 60;
    final minute = (minutesSinceMidnight % 60).toString().padLeft(2, '0');
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:$minute ${hour24 < 12 ? 'am' : 'pm'}';
  }
}
