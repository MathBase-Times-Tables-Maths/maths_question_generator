import 'package:maths_question_generator/maths_question_generator.dart';

/// Wraps every piece of text from [EnglishMathsStrings] in ⟦…⟧ (spec §10),
/// so a test can find text that a generator wrote without going through
/// [MathsStrings].
///
/// Override every member here. A member added to [MathsStrings] later and
/// not wrapped falls back to unwrapped English, so the localisation guard
/// fails until it is added.
final class PseudoMathsStrings extends EnglishMathsStrings {
  /// Creates the pseudo strings.
  const PseudoMathsStrings();

  static String _w(String text) => '\u27e6$text\u27e7';

  @override
  String get minusSign => _w(super.minusSign);

  @override
  String formatInteger(int value) => _w(super.formatInteger(value));

  @override
  String formatDecimal(int scaledValue, int decimalPlaces) =>
      _w(super.formatDecimal(scaledValue, decimalPlaces));

  @override
  String withUnit(String number, String unit) =>
      _w(super.withUnit(number, unit));

  @override
  String formatFraction(int numerator, int denominator, {bool mixed = false}) =>
      _w(super.formatFraction(numerator, denominator, mixed: mixed));

  @override
  String formatQuotientRemainder(int quotient, int remainder) =>
      _w(super.formatQuotientRemainder(quotient, remainder));

  @override
  String formatMoney(int minorUnits, String currency) =>
      _w(super.formatMoney(minorUnits, currency));

  @override
  String formatDuration(int minutes) => _w(super.formatDuration(minutes));

  @override
  String formatClockTime(int minutesSinceMidnight) =>
      _w(super.formatClockTime(minutesSinceMidnight));

  @override
  String placeName(int power, {bool plural = true}) =>
      _w(super.placeName(power, plural: plural));

  @override
  String promptCalculate(String expression) =>
      _w(super.promptCalculate(expression));

  @override
  String promptMissingNumber(String equation) =>
      _w(super.promptMissingNumber(equation));

  @override
  String promptDivideWithRemainder(String expression) =>
      _w(super.promptDivideWithRemainder(expression));

  @override
  String stepSo(String equation) => _w(super.stepSo(equation));

  @override
  String stepMissingNumberIs(String number) =>
      _w(super.stepMissingNumberIs(number));

  @override
  String stepCountOn(String start, String count) =>
      _w(super.stepCountOn(start, count));

  @override
  String stepCountBack(String start, String count) =>
      _w(super.stepCountBack(start, count));

  @override
  String stepAddColumn(
          int power, List<String> digits, String? carriedIn, String total,
          {String? write, String? carry}) =>
      _w(super.stepAddColumn(power, digits, carriedIn, total,
          write: write, carry: carry));

  @override
  String stepSubtractColumn(
          int power, String top, String bottom, String result) =>
      _w(super.stepSubtractColumn(power, top, bottom, result));

  @override
  String stepCopyColumn(int power, String digit) =>
      _w(super.stepCopyColumn(power, digit));

  @override
  String stepExchange(String top, String bottom, int fromPower, int toPower) =>
      _w(super.stepExchange(top, bottom, fromPower, toPower));

  @override
  String stepSwapForNegative(String smaller, String larger) =>
      _w(super.stepSwapForNegative(smaller, larger));

  @override
  String stepDifferentSigns(String larger, String smaller) =>
      _w(super.stepDifferentSigns(larger, smaller));

  @override
  String stepTakeSign(String number, {required bool negative}) =>
      _w(super.stepTakeSign(number, negative: negative));

  @override
  String stepTimesTableFact(String table) =>
      _w(super.stepTimesTableFact(table));

  @override
  String stepCountUpTo(String table, String product) =>
      _w(super.stepCountUpTo(table, product));

  @override
  String stepPartition(String number, List<String> parts) =>
      _w(super.stepPartition(number, parts));

  @override
  String stepMultiplyPart(String part, String by) =>
      _w(super.stepMultiplyPart(part, by));

  @override
  String stepAddParts() => _w(super.stepAddParts());

  @override
  String stepMultiplyByPlace(String number, String value, int power) =>
      _w(super.stepMultiplyByPlace(number, value, power));

  @override
  String stepIgnoreSign() => _w(super.stepIgnoreSign());

  @override
  String stepNegativeProduct() => _w(super.stepNegativeProduct());

  @override
  String stepDivisionFact(String divisor) =>
      _w(super.stepDivisionFact(divisor));

  @override
  String stepDivisionStart(String divisor, String digit, String combined) =>
      _w(super.stepDivisionStart(divisor, digit, combined));

  @override
  String stepShortDivision(
          String working, String divisor, String quotient, String remainder,
          {required bool carry}) =>
      _w(super.stepShortDivision(working, divisor, quotient, remainder,
          carry: carry));

  @override
  String stepLongDivision(String working, String divisor, String quotient,
          String product, String remainder, {String? next}) =>
      _w(super.stepLongDivision(working, divisor, quotient, product, remainder,
          next: next));

  @override
  String formatRange(int min, int max) => _w(super.formatRange(min, max));

  @override
  String formatList(List<String> items) => _w(super.formatList(items));

  @override
  String describeAddition(Difficulty difficulty) =>
      _w(super.describeAddition(difficulty));

  @override
  String describeAdditionRanges(String first, String second) =>
      _w(super.describeAdditionRanges(first, second));

  @override
  String describeSubtraction(Difficulty difficulty) =>
      _w(super.describeSubtraction(difficulty));

  @override
  String describeSubtractionRanges(String first, String second) =>
      _w(super.describeSubtractionRanges(first, second));

  @override
  String describeMultiplication(Difficulty difficulty) =>
      _w(super.describeMultiplication(difficulty));

  @override
  String describeMultiplicationRanges(String first, String second) =>
      _w(super.describeMultiplicationRanges(first, second));

  @override
  String describeDivision(Difficulty difficulty) =>
      _w(super.describeDivision(difficulty));

  @override
  String describeDivisionRanges(String divisors, String quotients,
          {required bool remainder}) =>
      _w(super
          .describeDivisionRanges(divisors, quotients, remainder: remainder));

  @override
  String describeTimesTables(
    List<String> tables,
    String minFactor,
    String maxFactor, {
    String? missingPercent,
    String? missingExample,
  }) =>
      _w(
        super.describeTimesTables(
          tables,
          minFactor,
          maxFactor,
          missingPercent: missingPercent,
          missingExample: missingExample,
        ),
      );

  @override
  String get remainderWord => _w(super.remainderWord);
}

/// [text] with every ⟦…⟧ section, including nested ones, removed.
String withoutWrapped(String text) {
  final buffer = StringBuffer();
  var depth = 0;
  for (final rune in text.runes) {
    if (rune == 0x27e6) {
      depth++;
    } else if (rune == 0x27e7) {
      if (depth == 0) throw FormatException('Unbalanced \u27e7 in: $text');
      depth--;
    } else if (depth == 0) {
      buffer.writeCharCode(rune);
    }
  }
  if (depth != 0) throw FormatException('Unbalanced \u27e6 in: $text');
  return buffer.toString();
}
