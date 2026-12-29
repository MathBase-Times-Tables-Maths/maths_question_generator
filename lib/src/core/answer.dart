import 'package:meta/meta.dart';

import '../l10n/maths_strings.dart';
import '../utils/fraction.dart';
import '../utils/number_utils.dart';
import 'answer_parsing.dart';

const MathsStrings _english = EnglishMathsStrings();

/// The answer to a question: the correct answer or a distractor.
///
/// The class is sealed so that apps can `switch` over every answer type
/// exhaustively. All answers are immutable and store exact whole numbers;
/// floating point is never used (spec §6.3).
@immutable
sealed class Answer {
  const Answer();

  /// Rebuilds an answer from [json] produced by [toJson].
  ///
  /// Unknown fields are ignored. Throws a [FormatException] for an unknown
  /// `type` or for missing or invalid fields.
  factory Answer.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    try {
      return switch (type) {
        IntegerAnswer.jsonType => IntegerAnswer(
            _int(json, 'value'),
            unit: _optionalString(json, 'unit'),
            variable: _optionalString(json, 'variable'),
            powerBase:
                json['powerBase'] == null ? null : _int(json, 'powerBase'),
          ),
        DecimalAnswer.jsonType => DecimalAnswer(
            _int(json, 'scaledValue'),
            _int(json, 'decimalPlaces'),
            unit: _optionalString(json, 'unit'),
          ),
        FractionAnswer.jsonType => FractionAnswer(
            _int(json, 'numerator'),
            _int(json, 'denominator'),
            requireSimplest: _optionalBool(json, 'requireSimplest') ?? false,
            preferMixed: _optionalBool(json, 'preferMixed') ?? false,
          ),
        QuotientRemainderAnswer.jsonType => QuotientRemainderAnswer(
            _int(json, 'quotient'),
            _int(json, 'remainder'),
          ),
        MoneyAnswer.jsonType => MoneyAnswer(
            _int(json, 'minorUnits'),
            currency: _optionalString(json, 'currency') ?? 'GBP',
          ),
        RatioAnswer.jsonType => RatioAnswer(_intList(json, 'parts')),
        LinearExpressionAnswer.jsonType => LinearExpressionAnswer(
            _int(json, 'coefficient'),
            _int(json, 'constant'),
            variable: _optionalString(json, 'variable') ?? 'n',
          ),
        DurationAnswer.jsonType => DurationAnswer(_int(json, 'minutes')),
        ClockTimeAnswer.jsonType => ClockTimeAnswer(
            _int(json, 'minutesSinceMidnight'),
            acceptBare12Hour: _optionalBool(json, 'acceptBare12Hour') ?? true,
          ),
        _ => throw FormatException('Unknown answer type "$type"'),
      };
    } on ArgumentError catch (e) {
      throw FormatException('Invalid "$type" answer: ${e.message}');
    }
  }

  /// The answer as UK English text, for example `£12.50`.
  String get display => displayWith(_english);

  /// The answer as text using the given [strings].
  String displayWith(MathsStrings strings);

  /// Serialises this answer. The map always starts with a `type` field.
  Map<String, dynamic> toJson();

  /// Whether [userInput] is an acceptable way of writing this answer.
  ///
  /// Matching is lenient: it ignores case and extra whitespace, accepts a
  /// Unicode minus, and accepts every equivalent form listed in spec §6.3.
  bool matches(String userInput);

  @override
  String toString() => '$runtimeType($display)';
}

final RegExp _variablePattern = RegExp(r'^[a-z]$');

/// A whole-number answer, optionally with a [unit] such as `g` or `%`.
final class IntegerAnswer extends Answer {
  /// Creates a whole-number answer.
  ///
  /// [unit] must not be empty when given. [variable], when given, is the
  /// single lowercase letter the answer is the value of, so the answer is
  /// shown as `x = 5` (spec D36); `x = 5` and `5` both match. [powerBase],
  /// when given, says the answer is a power of that number (at least 2), so
  /// for 7 and 2 the whole power matches too: `2^7`, `2⁷` or
  /// `2 to the power of 7` (spec D91).
  IntegerAnswer(this.value, {this.unit, this.variable, this.powerBase}) {
    _checkUnit(unit);
    if (powerBase case final b? when b < 2) {
      throw ArgumentError.value(b, 'powerBase', 'must be at least 2');
    }
    if (variable case final v? when !_variablePattern.hasMatch(v)) {
      throw ArgumentError.value(v, 'variable', 'must be one lowercase letter');
    }
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'integer';

  /// The value.
  final int value;

  /// The unit, for example `g`, `cm` or `%`; `null` for a plain number.
  final String? unit;

  /// The letter this answer is the value of, such as `x`; `null` for a
  /// plain number.
  final String? variable;

  /// The number this answer is the power of, when the question asks for a
  /// power (`2³ × 2⁴ = 2 to the power of what?`); otherwise `null`. It does
  /// not change how the answer is shown.
  final int? powerBase;

  @override
  String displayWith(MathsStrings strings) {
    final number = strings.formatInteger(value);
    final withUnit = unit == null ? number : strings.withUnit(number, unit!);
    return variable == null
        ? withUnit
        : strings.formatVariableValue(variable!, withUnit);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'value': value,
        if (unit != null) 'unit': unit,
        if (variable != null) 'variable': variable,
        if (powerBase != null) 'powerBase': powerBase,
      };

  @override
  bool matches(String userInput) {
    final typed = normaliseInput(userInput);
    if (powerBase case final base?) {
      if (parsePower(typed) case (final b, final e)?) {
        return b == base && e == value;
      }
    }
    if (unit == null) {
      if (parseOrdinal(typed) case final position?) return position == value;
    }
    final text = stripUnit(stripEquationPrefix(typed), unit);
    return text != null && parseInteger(stripZeroDecimals(text)) == value;
  }

  @override
  bool operator ==(Object other) =>
      other is IntegerAnswer &&
      other.value == value &&
      other.unit == unit &&
      other.variable == variable &&
      other.powerBase == powerBase;

  @override
  int get hashCode => Object.hash(jsonType, value, unit, variable, powerBase);
}

/// A decimal answer stored exactly as [scaledValue] / 10^[decimalPlaces].
///
/// For example 4.50 is `DecimalAnswer(450, 2)`.
final class DecimalAnswer extends Answer {
  /// Creates a decimal answer.
  ///
  /// [decimalPlaces] must be between 1 and 6.
  DecimalAnswer(this.scaledValue, this.decimalPlaces, {this.unit}) {
    if (decimalPlaces < 1 || decimalPlaces > 6) {
      throw ArgumentError.value(
        decimalPlaces,
        'decimalPlaces',
        'must be between 1 and 6 (use IntegerAnswer for whole numbers)',
      );
    }
    _checkUnit(unit);
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'decimal';

  /// The value multiplied by 10^[decimalPlaces].
  final int scaledValue;

  /// How many digits are shown after the decimal point.
  final int decimalPlaces;

  /// The unit, for example `kg` or `m`; `null` for a plain number.
  final String? unit;

  /// The value as a `double`, for convenience only (for example to draw a
  /// chart). Equality, JSON and [matches] never use it.
  double get value {
    var divisor = 1;
    for (var i = 0; i < decimalPlaces; i++) {
      divisor *= 10;
    }
    return scaledValue / divisor;
  }

  @override
  String displayWith(MathsStrings strings) {
    final number = strings.formatDecimal(scaledValue, decimalPlaces);
    return unit == null ? number : strings.withUnit(number, unit!);
  }

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'scaledValue': scaledValue,
        'decimalPlaces': decimalPlaces,
        if (unit != null) 'unit': unit,
      };

  @override
  bool matches(String userInput) {
    final text =
        stripUnit(stripEquationPrefix(normaliseInput(userInput)), unit);
    return text != null &&
        parseScaledDecimal(text, decimalPlaces) == scaledValue;
  }

  @override
  bool operator ==(Object other) =>
      other is DecimalAnswer &&
      other.scaledValue == scaledValue &&
      other.decimalPlaces == decimalPlaces &&
      other.unit == unit;

  @override
  int get hashCode => Object.hash(jsonType, scaledValue, decimalPlaces, unit);
}

final RegExp _fractionWhole = RegExp(r'^([+-]?\d+)$');
final RegExp _fractionSimple = RegExp(r'^([+-]?\d+) ?/ ?(\d+)$');
final RegExp _fractionMixed = RegExp(r'^([+-]?\d+) (\d+) ?/ ?(\d+)$');

/// A fraction answer, stored exactly as written.
///
/// Correct answers are always created in simplest form. Distractors may be
/// unsimplified (for example `6/8` when simplifying `12/16`), which is why
/// [numerator] and [denominator] are kept as given. Use [value] for the
/// simplified value.
final class FractionAnswer extends Answer {
  /// Creates a fraction answer.
  ///
  /// [denominator] must be positive; the sign goes on [numerator].
  ///
  /// When [requireSimplest] is true, [matches] accepts only the simplest form
  /// (used for "simplify" questions). When [preferMixed] is true, improper
  /// fractions are displayed as mixed numbers.
  FractionAnswer(
    this.numerator,
    this.denominator, {
    this.requireSimplest = false,
    this.preferMixed = false,
  }) {
    if (denominator <= 0) {
      throw ArgumentError.value(
        denominator,
        'denominator',
        'must be positive (put the sign on the numerator)',
      );
    }
  }

  /// Creates a fraction answer from [fraction], which is always simplified.
  factory FractionAnswer.of(
    Fraction fraction, {
    bool requireSimplest = false,
    bool preferMixed = false,
  }) =>
      FractionAnswer(
        fraction.numerator,
        fraction.denominator,
        requireSimplest: requireSimplest,
        preferMixed: preferMixed,
      );

  /// The JSON `type` of this answer.
  static const String jsonType = 'fraction';

  /// The numerator as stored; carries the sign.
  final int numerator;

  /// The denominator as stored; always positive.
  final int denominator;

  /// Whether only the simplest form counts as correct.
  final bool requireSimplest;

  /// Whether improper fractions are displayed as mixed numbers.
  final bool preferMixed;

  /// The simplified value.
  Fraction get value => Fraction(numerator, denominator);

  @override
  String displayWith(MathsStrings strings) =>
      strings.formatFraction(numerator, denominator, mixed: preferMixed);

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'numerator': numerator,
        'denominator': denominator,
        if (requireSimplest) 'requireSimplest': true,
        if (preferMixed) 'preferMixed': true,
      };

  @override
  bool matches(String userInput) {
    final text = normaliseInput(userInput);
    final (Fraction, bool)? parsed = _parse(text);
    if (parsed == null) return false;
    final (input, isSimplest) = parsed;
    if (input != value) return false;
    return !requireSimplest || isSimplest;
  }

  /// Parses [text] into its value and whether it was written in simplest
  /// form. Returns `null` if it is not a fraction, whole or mixed number.
  static (Fraction, bool)? _parse(String text) {
    var match = _fractionWhole.firstMatch(text);
    if (match != null) {
      final whole = parseInteger(match.group(1)!);
      return whole == null ? null : (Fraction.whole(whole), true);
    }

    match = _fractionSimple.firstMatch(text);
    if (match != null) {
      final n = parseInteger(match.group(1)!);
      final d = parseInteger(match.group(2)!);
      if (n == null || d == null || d == 0) return null;
      return (Fraction(n, d), d > 1 && gcd(n, d) == 1);
    }

    match = _fractionMixed.firstMatch(text);
    if (match != null) {
      final whole = parseInteger(match.group(1)!);
      final n = parseInteger(match.group(2)!);
      final d = parseInteger(match.group(3)!);
      // The fractional part of a mixed number must be a proper fraction.
      if (whole == null || n == null || d == null) return null;
      if (d == 0 || n == 0 || n >= d) return null;
      final magnitude = Fraction(whole.abs() * d + n, d);
      final negative = match.group(1)!.startsWith('-');
      return (negative ? -magnitude : magnitude, gcd(n, d) == 1);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is FractionAnswer &&
      other.numerator == numerator &&
      other.denominator == denominator &&
      other.requireSimplest == requireSimplest &&
      other.preferMixed == preferMixed;

  @override
  int get hashCode => Object.hash(
        jsonType,
        numerator,
        denominator,
        requireSimplest,
        preferMixed,
      );
}

// `:`, the ratio sign `∶` (U+2236), a full-width colon `：` (U+FF1A) or
// `to`.
final RegExp _ratioSeparator = RegExp(' ?(?:[:\u2236\uff1a]|to) ?');

/// A ratio such as `2:3` or `2:3:4`, in the order the question names the
/// parts (spec D80).
///
/// [matches] accepts exactly these parts in this order, written with `:`
/// (or the ratio sign `∶`, or a full-width colon) or `to` and any spacing
/// (`2:3`, `2 : 3`, `2 to 3`). An equivalent ratio
/// such as `4:6` does not match, because ratio questions ask for the
/// simplest form.
final class RatioAnswer extends Answer {
  /// Creates a ratio answer from two or three positive whole-number
  /// [parts].
  RatioAnswer(List<int> parts) : parts = List.unmodifiable(parts) {
    if (parts.length < 2 || parts.length > 3) {
      throw ArgumentError.value(parts, 'parts', 'must have 2 or 3 parts');
    }
    for (final p in parts) {
      if (p <= 0) {
        throw ArgumentError.value(parts, 'parts', 'must all be positive');
      }
    }
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'ratio';

  /// The parts, in order.
  final List<int> parts;

  @override
  String displayWith(MathsStrings strings) => strings.formatRatio(parts);

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'parts': [...parts]
      };

  @override
  bool matches(String userInput) {
    final pieces = normaliseInput(userInput).split(_ratioSeparator);
    if (pieces.length != parts.length) return false;
    for (var i = 0; i < parts.length; i++) {
      if (parseInteger(pieces[i]) != parts[i]) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is RatioAnswer && _sameList(other.parts, parts);

  @override
  int get hashCode => Object.hash(jsonType, Object.hashAll(parts));
}

bool _sameList(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// An expression such as `3n + 2`: a number times a letter, plus or minus
/// another number (spec D95). It is the answer to `What is the nth term of
/// this sequence? 5, 8, 11, 14, …`.
final class LinearExpressionAnswer extends Answer {
  /// Creates the answer [coefficient] × [variable] + [constant].
  ///
  /// The [coefficient] must not be 0, and [variable] must be one lowercase
  /// letter.
  LinearExpressionAnswer(
    this.coefficient,
    this.constant, {
    this.variable = 'n',
  }) {
    if (coefficient == 0) {
      throw ArgumentError.value(coefficient, 'coefficient', 'must not be 0');
    }
    if (!_variablePattern.hasMatch(variable)) {
      throw ArgumentError.value(
        variable,
        'variable',
        'must be one lowercase letter',
      );
    }
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'linear_expression';

  /// The number in front of the [variable].
  final int coefficient;

  /// The number added; negative when it is subtracted, 0 when there is none.
  final int constant;

  /// The letter, such as `n`.
  final String variable;

  @override
  String displayWith(MathsStrings strings) =>
      strings.formatLinearExpression(coefficient, constant, variable);

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'coefficient': coefficient,
        'constant': constant,
        if (variable != 'n') 'variable': variable,
      };

  @override
  bool matches(String userInput) =>
      parseLinearExpression(normaliseInput(userInput), variable) ==
      (coefficient, constant);

  @override
  bool operator ==(Object other) =>
      other is LinearExpressionAnswer &&
      other.coefficient == coefficient &&
      other.constant == constant &&
      other.variable == variable;

  @override
  int get hashCode => Object.hash(jsonType, coefficient, constant, variable);
}

final RegExp _quotientRemainder =
    RegExp(r'^(\d[\d,]*) ?(?:r|rem|remainder) ?(\d[\d,]*)$');

/// A division answer with a remainder, for example `7 r 2`.
final class QuotientRemainderAnswer extends Answer {
  /// Creates a quotient-and-remainder answer. Both parts must be
  /// non-negative.
  QuotientRemainderAnswer(this.quotient, this.remainder) {
    if (quotient < 0) {
      throw ArgumentError.value(quotient, 'quotient', 'must not be negative');
    }
    if (remainder < 0) {
      throw ArgumentError.value(remainder, 'remainder', 'must not be negative');
    }
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'quotient_remainder';

  /// The whole-number result of the division.
  final int quotient;

  /// What is left over.
  final int remainder;

  @override
  String displayWith(MathsStrings strings) =>
      strings.formatQuotientRemainder(quotient, remainder);

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'quotient': quotient,
        'remainder': remainder,
      };

  @override
  bool matches(String userInput) {
    final text = normaliseInput(userInput);
    final match = _quotientRemainder.firstMatch(text);
    if (match == null) {
      // With no remainder, the plain quotient is also acceptable.
      return remainder == 0 && parseInteger(text) == quotient;
    }
    return parseInteger(match.group(1)!) == quotient &&
        parseInteger(match.group(2)!) == remainder;
  }

  @override
  bool operator ==(Object other) =>
      other is QuotientRemainderAnswer &&
      other.quotient == quotient &&
      other.remainder == remainder;

  @override
  int get hashCode => Object.hash(jsonType, quotient, remainder);
}

/// An amount of money, stored in minor units (pence for GBP).
///
/// Supported currencies are listed in
/// [EnglishMathsStrings.currencySymbols]: `GBP` (default), `EUR` and `USD`.
final class MoneyAnswer extends Answer {
  /// Creates a money answer of [minorUnits] (for example 1250 for £12.50).
  MoneyAnswer(this.minorUnits, {this.currency = 'GBP'}) {
    if (!EnglishMathsStrings.currencySymbols.containsKey(currency)) {
      throw ArgumentError.value(
        currency,
        'currency',
        'must be one of ${EnglishMathsStrings.currencySymbols.keys.join(', ')}',
      );
    }
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'money';

  /// The amount in minor units: pence for GBP, cents for EUR and USD.
  final int minorUnits;

  /// The ISO 4217 currency code, for example `GBP`.
  final String currency;

  @override
  String displayWith(MathsStrings strings) =>
      strings.formatMoney(minorUnits, currency);

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'minorUnits': minorUnits,
        if (currency != 'GBP') 'currency': currency,
      };

  @override
  bool matches(String userInput) {
    final (major, minor) = EnglishMathsStrings.currencySymbols[currency]!;
    var text = normaliseInput(userInput);
    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1).trimLeft();
    }
    int signed(int v) => negative ? -v : v;

    // Minor units, for example "45p" or "45 c".
    if (text.endsWith(minor)) {
      final amount = parseInteger(
        text.substring(0, text.length - minor.length).trimRight(),
      );
      return amount != null && amount >= 0 && signed(amount) == minorUnits;
    }

    final hadSymbol = text.startsWith(major);
    if (hadSymbol) text = text.substring(major.length).trimLeft();
    if (text.startsWith('-') || text.startsWith('+')) return false;

    // A bare whole number such as "45" means pounds, but is also accepted as
    // pence when the answer is under one pound and no symbol was typed.
    final whole = parseInteger(text);
    if (whole != null) {
      return signed(whole * 100) == minorUnits ||
          (!hadSymbol && minorUnits.abs() < 100 && signed(whole) == minorUnits);
    }

    // Pounds with at most two decimal places, for example "12.5" or ".45".
    if (!RegExp(r'^[\d,]*\.\d{1,2}$').hasMatch(text)) return false;
    final amount = parseScaledDecimal(text, 2);
    return amount != null && signed(amount) == minorUnits;
  }

  @override
  bool operator ==(Object other) =>
      other is MoneyAnswer &&
      other.minorUnits == minorUnits &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(jsonType, minorUnits, currency);
}

const String _hourWords = '(?:h|hr|hrs|hour|hours)';
const String _minuteWords = '(?:m|min|mins|minute|minutes)';
final RegExp _hoursAndMinutes = RegExp(
  '^(\\d+) ?$_hourWords(?: ?and)? ?(\\d+) ?$_minuteWords?\$',
);
final RegExp _hoursOnly = RegExp('^(\\d+) ?$_hourWords\$');
final RegExp _minutesOnly = RegExp('^(\\d+) ?$_minuteWords\$');

/// A length of time in whole minutes, for example 1 hour 20 minutes.
final class DurationAnswer extends Answer {
  /// Creates a duration of [minutes], which must not be negative.
  DurationAnswer(this.minutes) {
    if (minutes < 0) {
      throw ArgumentError.value(minutes, 'minutes', 'must not be negative');
    }
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'duration';

  /// The total length in minutes.
  final int minutes;

  @override
  String displayWith(MathsStrings strings) => strings.formatDuration(minutes);

  @override
  Map<String, dynamic> toJson() => {'type': jsonType, 'minutes': minutes};

  @override
  bool matches(String userInput) {
    final text = normaliseInput(userInput);
    var match = _hoursAndMinutes.firstMatch(text);
    if (match != null) {
      final h = parseInteger(match.group(1)!)!;
      final m = parseInteger(match.group(2)!)!;
      return m < 60 && h * 60 + m == minutes;
    }
    match = _hoursOnly.firstMatch(text);
    if (match != null) return parseInteger(match.group(1)!)! * 60 == minutes;
    match = _minutesOnly.firstMatch(text);
    if (match != null) return parseInteger(match.group(1)!) == minutes;
    // A bare number is read as minutes; "1.20" and "1:20" are ambiguous and
    // therefore rejected.
    return RegExp(r'^\d+$').hasMatch(text) && parseInteger(text) == minutes;
  }

  @override
  bool operator ==(Object other) =>
      other is DurationAnswer && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(jsonType, minutes);
}

final RegExp _clock12 =
    RegExp(r'^(\d{1,2})(?:[:.](\d{2}))? ?(am|pm|a\.m\.|p\.m\.)$');
final RegExp _clock24 = RegExp(r'^(\d{1,2})[:.](\d{2})$');

/// A time of day, stored as minutes since midnight (0 to 1439).
final class ClockTimeAnswer extends Answer {
  /// Creates a time of day.
  ///
  /// When [acceptBare12Hour] is true (the default), a time typed without
  /// am/pm, such as `3:45`, matches both 3:45 am and 3:45 pm. Generators set
  /// it to false when the question makes am or pm essential.
  ClockTimeAnswer(this.minutesSinceMidnight, {this.acceptBare12Hour = true}) {
    if (minutesSinceMidnight < 0 || minutesSinceMidnight > 1439) {
      throw ArgumentError.value(
        minutesSinceMidnight,
        'minutesSinceMidnight',
        'must be between 0 and 1439',
      );
    }
  }

  /// Creates a time of day from a 24-hour [hour] and a [minute].
  factory ClockTimeAnswer.hm(
    int hour,
    int minute, {
    bool acceptBare12Hour = true,
  }) {
    if (hour < 0 || hour > 23) {
      throw ArgumentError.value(hour, 'hour', 'must be between 0 and 23');
    }
    if (minute < 0 || minute > 59) {
      throw ArgumentError.value(minute, 'minute', 'must be between 0 and 59');
    }
    return ClockTimeAnswer(
      hour * 60 + minute,
      acceptBare12Hour: acceptBare12Hour,
    );
  }

  /// The JSON `type` of this answer.
  static const String jsonType = 'clock_time';

  /// Minutes since midnight, from 0 (12:00 am) to 1439 (11:59 pm).
  final int minutesSinceMidnight;

  /// Whether a time typed without am/pm may match either half of the day.
  final bool acceptBare12Hour;

  @override
  String displayWith(MathsStrings strings) =>
      strings.formatClockTime(minutesSinceMidnight);

  @override
  Map<String, dynamic> toJson() => {
        'type': jsonType,
        'minutesSinceMidnight': minutesSinceMidnight,
        if (!acceptBare12Hour) 'acceptBare12Hour': false,
      };

  @override
  bool matches(String userInput) {
    final text = normaliseInput(userInput);

    final twelve = _clock12.firstMatch(text);
    if (twelve != null) {
      final hour = int.parse(twelve.group(1)!);
      final minute = int.parse(twelve.group(2) ?? '0');
      if (hour < 1 || hour > 12 || minute > 59) return false;
      final pm = twelve.group(3)!.startsWith('p');
      return (hour % 12 + (pm ? 12 : 0)) * 60 + minute == minutesSinceMidnight;
    }

    final twentyFour = _clock24.firstMatch(text);
    if (twentyFour == null) return false;
    final hourText = twentyFour.group(1)!;
    final hour = int.parse(hourText);
    final minute = int.parse(twentyFour.group(2)!);
    if (hour > 23 || minute > 59) return false;
    final total = hour * 60 + minute;
    if (total == minutesSinceMidnight) return true;
    // "3:45" (no leading zero, no am/pm) may mean either 3:45 am or pm.
    final bare12 = !hourText.startsWith('0') && hour >= 1 && hour <= 12;
    return acceptBare12Hour &&
        bare12 &&
        (hour % 12) * 60 + minute == minutesSinceMidnight % 720;
  }

  @override
  bool operator ==(Object other) =>
      other is ClockTimeAnswer &&
      other.minutesSinceMidnight == minutesSinceMidnight &&
      other.acceptBare12Hour == acceptBare12Hour;

  @override
  int get hashCode =>
      Object.hash(jsonType, minutesSinceMidnight, acceptBare12Hour);
}

void _checkUnit(String? unit) {
  if (unit != null && unit.trim().isEmpty) {
    throw ArgumentError.value(unit, 'unit', 'must not be empty');
  }
}

int _int(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  // JSON decoders on the web may produce whole doubles such as 12.0.
  if (value is double && value == value.roundToDouble()) return value.toInt();
  throw FormatException('Field "$key" must be an integer, got $value');
}

List<int> _intList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is List && value.every((v) => v is int)) return value.cast<int>();
  throw FormatException('Field "$key" must be a list of integers, got $value');
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Field "$key" must be a string, got $value');
}

bool? _optionalBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is bool) return value as bool?;
  throw FormatException('Field "$key" must be a boolean, got $value');
}
