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
  String stepIgnoreSigns() => _w(super.stepIgnoreSigns());

  @override
  String stepLineUpPoints() => _w(super.stepLineUpPoints());

  @override
  String stepPadWithZeros(String number, String padded, int places) =>
      _w(super.stepPadWithZeros(number, padded, places));

  @override
  String stepMoveDigits(String power, int places, {required bool multiply}) =>
      _w(super.stepMoveDigits(power, places, multiply: multiply));

  @override
  String stepIgnorePoints(String calculation) =>
      _w(super.stepIgnorePoints(calculation));

  @override
  String stepCountDecimalPlaces(int places, String result) =>
      _w(super.stepCountDecimalPlaces(places, result));

  @override
  String stepDivisionPoint(String dividend, String result) =>
      _w(super.stepDivisionPoint(dividend, result));

  @override
  String promptTemperatureChange(
    String start,
    String change, {
    required bool rise,
  }) =>
      _w(super.promptTemperatureChange(start, change, rise: rise));

  @override
  String stepCountAlong(
    String start,
    String count,
    List<String> stops, {
    required bool up,
  }) =>
      _w(super.stepCountAlong(start, count, stops, up: up));

  @override
  String stepAddingNegative(String negative, String size) =>
      _w(super.stepAddingNegative(negative, size));

  @override
  String stepSubtractingNegative(String negative, String size) =>
      _w(super.stepSubtractingNegative(negative, size));

  @override
  String stepSignRule(String result, {required bool sameSigns}) =>
      _w(super.stepSignRule(result, sameSigns: sameSigns));

  @override
  String stepTemperatureIs(String temperature) =>
      _w(super.stepTemperatureIs(temperature));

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
  @override
  String promptSimplifyFraction(String fraction) =>
      _w(super.promptSimplifyFraction(fraction));

  @override
  String promptIdentifyFraction(int story, int part, int whole) =>
      _w(super.promptIdentifyFraction(story, part, whole));

  @override
  String stepPartOfWhole(String part, String whole, String fraction) =>
      _w(super.stepPartOfWhole(part, whole, fraction));

  @override
  String stepHighestCommonFactor(String a, String b, String hcf) =>
      _w(super.stepHighestCommonFactor(a, b, hcf));

  @override
  String stepDivideByHcf(String hcf) => _w(super.stepDivideByHcf(hcf));

  @override
  String stepSameDenominator({required bool add}) =>
      _w(super.stepSameDenominator(add: add));

  @override
  String stepCommonDenominator(String a, String b, String lcd) =>
      _w(super.stepCommonDenominator(a, b, lcd));

  @override
  String stepEquivalentFraction(
    String fraction,
    String denominator,
    String factor,
  ) =>
      _w(super.stepEquivalentFraction(fraction, denominator, factor));

  @override
  String stepMultiplyFractions() => _w(super.stepMultiplyFractions());

  @override
  String stepDivideByFraction(String divisor, String reciprocal) =>
      _w(super.stepDivideByFraction(divisor, reciprocal));

  @override
  String stepMixedToImproper(String mixed) =>
      _w(super.stepMixedToImproper(mixed));

  @override
  String stepImproperToMixed(String fraction) =>
      _w(super.stepImproperToMixed(fraction));

  @override
  String describeFractions(Difficulty difficulty) =>
      _w(super.describeFractions(difficulty));

  @override
  String promptPercentOf(String percent, String amount) =>
      _w(super.promptPercentOf(percent, amount));

  @override
  String promptPercentageChange(
    String from,
    String to, {
    required bool increase,
  }) =>
      _w(super.promptPercentageChange(from, to, increase: increase));

  @override
  String promptReversePercentage(
    String percent,
    String after, {
    required bool increase,
  }) =>
      _w(super.promptReversePercentage(percent, after, increase: increase));

  @override
  String promptReversePrice(
    String percent,
    String after, {
    required bool increase,
  }) =>
      _w(super.promptReversePrice(percent, after, increase: increase));

  @override
  String stepPercentIsFraction(
    String percent,
    String fraction,
    String divisor,
  ) =>
      _w(super.stepPercentIsFraction(percent, fraction, divisor));

  @override
  String stepFindOnePercent() => _w(super.stepFindOnePercent());

  @override
  String stepScaleOnePercent(String count, String percent) =>
      _w(super.stepScaleOnePercent(count, percent));

  @override
  String stepMultiplyThenDivideBy100(String count) =>
      _w(super.stepMultiplyThenDivideBy100(count));

  @override
  String stepPercentOfIs(String percent, String amount, String result) =>
      _w(super.stepPercentOfIs(percent, amount, result));

  @override
  String stepFindChange() => _w(super.stepFindChange());

  @override
  String stepChangeOverOriginal() => _w(super.stepChangeOverOriginal());

  @override
  String stepPercentageChangeIs(String percent, {required bool increase}) =>
      _w(super.stepPercentageChangeIs(percent, increase: increase));

  @override
  String stepAmountIsPercentOfOriginal(String amount, String percent) =>
      _w(super.stepAmountIsPercentOfOriginal(amount, percent));

  @override
  String stepDivideThenMultiplyBy100(String divisor) =>
      _w(super.stepDivideThenMultiplyBy100(divisor));

  @override
  String stepOriginalWas(String amount) => _w(super.stepOriginalWas(amount));

  @override
  String describePercentages(Difficulty difficulty) =>
      _w(super.describePercentages(difficulty));
  @override
  String formatVariableValue(String variable, String value) =>
      _w(super.formatVariableValue(variable, value));

  @override
  String formatTerm(int coefficient, String variable) =>
      _w(super.formatTerm(coefficient, variable));

  @override
  String formatPower(String base, int exponent) =>
      _w(super.formatPower(base, exponent));

  @override
  String promptSolve(String equation) => _w(super.promptSolve(equation));

  @override
  String stepInsideBrackets(String calculation) =>
      _w(super.stepInsideBrackets(calculation));

  @override
  String stepPower(String calculation) => _w(super.stepPower(calculation));

  @override
  String stepMultiplyOrDivide(String calculation) =>
      _w(super.stepMultiplyOrDivide(calculation));

  @override
  String stepAddOrSubtract(String calculation) =>
      _w(super.stepAddOrSubtract(calculation));

  @override
  String stepAddToBothSides(String amount) =>
      _w(super.stepAddToBothSides(amount));

  @override
  String stepSubtractFromBothSides(String amount) =>
      _w(super.stepSubtractFromBothSides(amount));

  @override
  String stepDivideBothSides(String divisor) =>
      _w(super.stepDivideBothSides(divisor));

  @override
  String stepCheck(String solution, String calculation) =>
      _w(super.stepCheck(solution, calculation));

  @override
  String describeOrderOfOperations(Difficulty difficulty) =>
      _w(super.describeOrderOfOperations(difficulty));

  @override
  String describeLinearEquations(Difficulty difficulty) =>
      _w(super.describeLinearEquations(difficulty));

  @override
  String describeDecimals(Difficulty difficulty) =>
      _w(super.describeDecimals(difficulty));

  @override
  String describeNegativeNumbers(Difficulty difficulty) =>
      _w(super.describeNegativeNumbers(difficulty));

  @override
  String formatRatio(List<int> parts) => _w(super.formatRatio(parts));

  @override
  String promptSimplifyRatio(String ratio) =>
      _w(super.promptSimplifyRatio(ratio));

  @override
  String promptForEvery(
    int story,
    String first,
    String second,
    String known, {
    required bool knowFirst,
  }) =>
      _w(super
          .promptForEvery(story, first, second, known, knowFirst: knowFirst));

  @override
  String promptShareTotal(
    List<String> names,
    String ratio,
    String total,
    String asked,
  ) =>
      _w(super.promptShareTotal(names, ratio, total, asked));

  @override
  String promptShareFromPart(
    List<String> names,
    String ratio,
    String knownName,
    String known,
    String? asked,
  ) =>
      _w(super.promptShareFromPart(names, ratio, knownName, known, asked));

  @override
  String promptShareDifference(
    List<String> names,
    String ratio,
    String more,
    String less,
    String difference,
    String asked,
  ) =>
      _w(super
          .promptShareDifference(names, ratio, more, less, difference, asked));

  @override
  String promptRatioToFraction(int story, String ratio,
          {required bool first}) =>
      _w(super.promptRatioToFraction(story, ratio, first: first));

  @override
  String stepDivideRatioByHcf(String hcf) =>
      _w(super.stepDivideRatioByHcf(hcf));

  @override
  String stepScaleFactor() => _w(super.stepScaleFactor());

  @override
  String stepScaleOtherPart() => _w(super.stepScaleOtherPart());

  @override
  String stepThereAre(int story, String count, {required bool first}) =>
      _w(super.stepThereAre(story, count, first: first));

  @override
  String stepAddRatioParts() => _w(super.stepAddRatioParts());

  @override
  String stepOnePart() => _w(super.stepOnePart());

  @override
  String stepOnePartFrom(String name, int parts, String amount) =>
      _w(super.stepOnePartFrom(name, parts, amount));

  @override
  String stepDifferenceInParts(String more, String less) =>
      _w(super.stepDifferenceInParts(more, less));

  @override
  String stepOnePartFromDifference(int parts, String amount) =>
      _w(super.stepOnePartFromDifference(parts, amount));

  @override
  String stepPartsOf(String name, int parts) =>
      _w(super.stepPartsOf(name, parts));

  @override
  String stepTotalParts() => _w(super.stepTotalParts());

  @override
  String stepGets(String name, String amount) =>
      _w(super.stepGets(name, amount));

  @override
  String stepSharedAltogether(String amount) =>
      _w(super.stepSharedAltogether(amount));

  @override
  String stepRatioFraction(
    int story,
    String part,
    String total,
    String fraction, {
    required bool first,
  }) =>
      _w(super.stepRatioFraction(story, part, total, fraction, first: first));

  @override
  String describeRatio(Difficulty difficulty) =>
      _w(super.describeRatio(difficulty));

  @override
  String promptRectangle(String length, String? width, {required bool area}) =>
      _w(super.promptRectangle(length, width, area: area));

  @override
  String promptMissingSide(String given, String width,
          {required bool fromArea}) =>
      _w(super.promptMissingSide(given, width, fromArea: fromArea));

  @override
  String promptTriangleArea(String base, String height) =>
      _w(super.promptTriangleArea(base, height));

  @override
  String promptLShape(
    String length,
    String width,
    String cutLength,
    String cutWidth, {
    required bool area,
  }) =>
      _w(super.promptLShape(length, width, cutLength, cutWidth, area: area));

  @override
  String promptParallelogramArea(String base, String slant, String height) =>
      _w(super.promptParallelogramArea(base, slant, height));

  @override
  String promptTrapeziumArea(String a, String b, String height) =>
      _w(super.promptTrapeziumArea(a, b, height));

  @override
  String stepRectangleArea() => _w(super.stepRectangleArea());

  @override
  String stepSquareArea() => _w(super.stepSquareArea());

  @override
  String stepAddFourSides() => _w(super.stepAddFourSides());

  @override
  String stepLengthFromArea() => _w(super.stepLengthFromArea());

  @override
  String stepHalfPerimeter() => _w(super.stepHalfPerimeter());

  @override
  String stepTakeAwayWidth() => _w(super.stepTakeAwayWidth());

  @override
  String stepBaseTimesHeight() => _w(super.stepBaseTimesHeight());

  @override
  String stepHalveTriangle() => _w(super.stepHalveTriangle());

  @override
  String stepWholeRectangle() => _w(super.stepWholeRectangle());

  @override
  String stepCutOutArea() => _w(super.stepCutOutArea());

  @override
  String stepTakeAwayCutOut() => _w(super.stepTakeAwayCutOut());

  @override
  String stepLShapePerimeter() => _w(super.stepLShapePerimeter());

  @override
  String stepParallelogramArea() => _w(super.stepParallelogramArea());

  @override
  String stepAddParallelSides() => _w(super.stepAddParallelSides());

  @override
  String stepTimesHeight() => _w(super.stepTimesHeight());

  @override
  String stepHalve() => _w(super.stepHalve());

  @override
  String stepAreaIs(String value) => _w(super.stepAreaIs(value));

  @override
  String stepPerimeterIs(String value) => _w(super.stepPerimeterIs(value));

  @override
  String stepLengthIs(String value) => _w(super.stepLengthIs(value));

  @override
  String describeAreaAndPerimeter(Difficulty difficulty) =>
      _w(super.describeAreaAndPerimeter(difficulty));

  @override
  String promptRadiusOrDiameter(String given, {required bool givenRadius}) =>
      _w(super.promptRadiusOrDiameter(given, givenRadius: givenRadius));

  @override
  String promptCircumference(String given, {required bool givenRadius}) =>
      _w(super.promptCircumference(given, givenRadius: givenRadius));

  @override
  String promptCircleArea(String given, {required bool givenRadius}) =>
      _w(super.promptCircleArea(given, givenRadius: givenRadius));

  @override
  String promptFromCircumference(String circumference,
          {required bool askRadius}) =>
      _w(super.promptFromCircumference(circumference, askRadius: askRadius));

  @override
  String promptSemicircle(String diameter, {required bool area}) =>
      _w(super.promptSemicircle(diameter, area: area));

  @override
  String unroundedValue(String digits) => _w(super.unroundedValue(digits));

  @override
  String stepDiameterFromRadius() => _w(super.stepDiameterFromRadius());

  @override
  String stepRadiusFromDiameter() => _w(super.stepRadiusFromDiameter());

  @override
  String stepCircumferenceFormula() => _w(super.stepCircumferenceFormula());

  @override
  String stepCircleAreaFormula() => _w(super.stepCircleAreaFormula());

  @override
  String stepSquareRadius() => _w(super.stepSquareRadius());

  @override
  String stepTimesPi() => _w(super.stepTimesPi());

  @override
  String stepDiameterFromCircumference() =>
      _w(super.stepDiameterFromCircumference());

  @override
  String stepSemicircleHalf() => _w(super.stepSemicircleHalf());

  @override
  String stepCurvedEdge() => _w(super.stepCurvedEdge());

  @override
  String stepAddStraightEdge() => _w(super.stepAddStraightEdge());

  @override
  String stepRoundToOneDecimalPlace() => _w(super.stepRoundToOneDecimalPlace());

  @override
  String stepCircumferenceIs(String value) =>
      _w(super.stepCircumferenceIs(value));

  @override
  String stepDiameterIs(String value) => _w(super.stepDiameterIs(value));

  @override
  String stepRadiusIs(String value) => _w(super.stepRadiusIs(value));

  @override
  String describeCircles(Difficulty difficulty) =>
      _w(super.describeCircles(difficulty));

  @override
  String promptAverage(String kind, List<String> numbers) =>
      _w(super.promptAverage(kind, numbers));

  @override
  String promptMissingFromMean(int count, String mean, List<String> known) =>
      _w(super.promptMissingFromMean(count, mean, known));

  @override
  String promptNewMean(int count, String mean, String added) =>
      _w(super.promptNewMean(count, mean, added));

  @override
  String promptFrequencyMean(List<(int pupils, int score)> results) =>
      _w(super.promptFrequencyMean(results));

  @override
  String stepModeMeaning() => _w(super.stepModeMeaning());

  @override
  String stepAppears(String number, int times) =>
      _w(super.stepAppears(number, times));

  @override
  String stepRangeMeaning() => _w(super.stepRangeMeaning());

  @override
  String stepPutInOrder(List<String> numbers) =>
      _w(super.stepPutInOrder(numbers));

  @override
  String stepMiddleNumber(String number) => _w(super.stepMiddleNumber(number));

  @override
  String stepTwoMiddleNumbers(String a, String b) =>
      _w(super.stepTwoMiddleNumbers(a, b));

  @override
  String stepAddTheNumbers() => _w(super.stepAddTheNumbers());

  @override
  String stepDivideByHowMany(int count) => _w(super.stepDivideByHowMany(count));

  @override
  String stepAverageIs(String kind, String value) =>
      _w(super.stepAverageIs(kind, value));

  @override
  String stepTotalFromMean(int count) => _w(super.stepTotalFromMean(count));

  @override
  String stepAddKnownNumbers() => _w(super.stepAddKnownNumbers());

  @override
  String stepAddNewNumber() => _w(super.stepAddNewNumber());

  @override
  String stepDivideByNewCount(int count) =>
      _w(super.stepDivideByNewCount(count));

  @override
  String stepNewMeanIs(String value) => _w(super.stepNewMeanIs(value));

  @override
  String stepMultiplyScores() => _w(super.stepMultiplyScores());

  @override
  String stepAddPupils() => _w(super.stepAddPupils());

  @override
  String stepDivideByPupils() => _w(super.stepDivideByPupils());

  @override
  String stepMeanScoreIs(String value) => _w(super.stepMeanScoreIs(value));

  @override
  String describeStatistics(Difficulty difficulty) =>
      _w(super.describeStatistics(difficulty));

  @override
  String promptIndexLaw(String expression, String base) =>
      _w(super.promptIndexLaw(expression, base));

  @override
  String promptMissingPower(String base, String number) =>
      _w(super.promptMissingPower(base, number));

  @override
  String stepPowerMeans(String base, int exponent) =>
      _w(super.stepPowerMeans(base, exponent));

  @override
  String stepPowerDown(String base) => _w(super.stepPowerDown(base));

  @override
  String stepPowerDownAgain(String base) => _w(super.stepPowerDownAgain(base));

  @override
  String stepIndexLawReason(String law, String base, int first, int second) =>
      _w(super.stepIndexLawReason(law, base, first, second));

  @override
  String stepPowerOfZero() => _w(super.stepPowerOfZero());

  @override
  String stepPowerOfOne() => _w(super.stepPowerOfOne());

  @override
  String stepRootMeans(String number, int degree) =>
      _w(super.stepRootMeans(number, degree));

  @override
  String stepPowersAndRootsFirst() => _w(super.stepPowersAndRootsFirst());

  @override
  String stepThenMultiply() => _w(super.stepThenMultiply());

  @override
  String stepIndexLaw(String law) => _w(super.stepIndexLaw(law));

  @override
  String stepMultiplyUntil(String base, String number) =>
      _w(super.stepMultiplyUntil(base, number));

  @override
  String stepPowerIs(String power) => _w(super.stepPowerIs(power));

  @override
  String promptHighestCommonFactor(List<String> numbers) =>
      _w(super.promptHighestCommonFactor(numbers));

  @override
  String promptLowestCommonMultiple(List<String> numbers) =>
      _w(super.promptLowestCommonMultiple(numbers));

  @override
  String promptNextPrime(String number) => _w(super.promptNextPrime(number));

  @override
  String promptFactorCount(String number) =>
      _w(super.promptFactorCount(number));

  @override
  String promptPrimeFactorsHcf(String a, String b) =>
      _w(super.promptPrimeFactorsHcf(a, b));

  @override
  String promptPrimeFactorsLcm(String a, String b) =>
      _w(super.promptPrimeFactorsLcm(a, b));

  @override
  String promptMissingFactorPower(String number, String known, String base) =>
      _w(super.promptMissingFactorPower(number, known, base));

  @override
  String promptFactorStory(String story, String a, String b) =>
      _w(super.promptFactorStory(story, a, b));

  @override
  String stepFactorStory(String story, String a, String b) =>
      _w(super.stepFactorStory(story, a, b));

  @override
  String stepFactorStoryAnswer(String story, String answer) =>
      _w(super.stepFactorStoryAnswer(story, answer));

  @override
  String stepFactorsOf(String number, List<String> factors) =>
      _w(super.stepFactorsOf(number, factors));

  @override
  String stepCommonFactors(List<String> factors) =>
      _w(super.stepCommonFactors(factors));

  @override
  String stepHcfIs(String hcf) => _w(super.stepHcfIs(hcf));

  @override
  String stepMultiplesOf(String number, List<String> multiples) =>
      _w(super.stepMultiplesOf(number, multiples));

  @override
  String stepFirstCommonMultiple(String multiple, List<String> numbers) =>
      _w(super.stepFirstCommonMultiple(multiple, numbers));

  @override
  String stepLcmIs(String lcm) => _w(super.stepLcmIs(lcm));

  @override
  String stepNotPrime(String number, String factor) =>
      _w(super.stepNotPrime(number, factor));

  @override
  String stepIsPrime(String number) => _w(super.stepIsPrime(number));

  @override
  String stepFactorPairs(String number, List<String> pairs) =>
      _w(super.stepFactorPairs(number, pairs));

  @override
  String stepSquareFactorOnce(String root) =>
      _w(super.stepSquareFactorOnce(root));

  @override
  String stepFactorCount(String number, String count) =>
      _w(super.stepFactorCount(number, count));

  @override
  String stepLowerPowers() => _w(super.stepLowerPowers());

  @override
  String stepHigherPowers() => _w(super.stepHigherPowers());

  @override
  String stepDivideByKnownFactor(String number, String known) =>
      _w(super.stepDivideByKnownFactor(number, known));

  @override
  String describeFactorsAndPrimes(Difficulty difficulty) =>
      _w(super.describeFactorsAndPrimes(difficulty));

  @override
  String formatLinearExpression(
          int coefficient, int constant, String variable) =>
      _w(super.formatLinearExpression(coefficient, constant, variable));

  @override
  String formatOrdinal(int number) => _w(super.formatOrdinal(number));

  @override
  String promptNextTerm(List<String> terms) => _w(super.promptNextTerm(terms));

  @override
  String promptMissingTerm(List<String> terms) =>
      _w(super.promptMissingTerm(terms));

  @override
  String promptTermFromRule(String rule, String position) =>
      _w(super.promptTermFromRule(rule, position));

  @override
  String promptNthTerm(List<String> terms) => _w(super.promptNthTerm(terms));

  @override
  String promptTermAt(List<String> terms, String position) =>
      _w(super.promptTermAt(terms, position));

  @override
  String promptWhichTerm(String rule, String term) =>
      _w(super.promptWhichTerm(rule, term));

  @override
  String stepSequenceChange(String change, String amount) =>
      _w(super.stepSequenceChange(change, amount));

  @override
  String stepNextTerm(String change, String number, String amount) =>
      _w(super.stepNextTerm(change, number, amount));

  @override
  String stepTermIs(String term) => _w(super.stepTermIs(term));

  @override
  String stepReplaceN(String position) => _w(super.stepReplaceN(position));

  @override
  String stepMultiplyBeforeAdding() => _w(super.stepMultiplyBeforeAdding());

  @override
  String stepTermAtIs(String position, String term) =>
      _w(super.stepTermAtIs(position, term));

  @override
  String stepRuleStart(String change, String term) =>
      _w(super.stepRuleStart(change, term));

  @override
  String stepRuleBeforeFirst(String first, String amount) =>
      _w(super.stepRuleBeforeFirst(first, amount));

  @override
  String stepRuleConstant(String term, String value, String first) =>
      _w(super.stepRuleConstant(term, value, first));

  @override
  String stepNthTermIs(String rule) => _w(super.stepNthTermIs(rule));

  @override
  String stepRepeatStep(
          String change, String amount, String times, String position) =>
      _w(super.stepRepeatStep(change, amount, times, position));

  @override
  String stepFromFirstTerm(String change, String amount, String first) =>
      _w(super.stepFromFirstTerm(change, amount, first));

  @override
  String stepRuleEqualsTerm(String term) => _w(super.stepRuleEqualsTerm(term));

  @override
  String stepWhichTermIs(String term, String position) =>
      _w(super.stepWhichTermIs(term, position));

  @override
  String describeSequences(Difficulty difficulty) =>
      _w(super.describeSequences(difficulty));

  @override
  String formatQuadraticExpression(int a, int b, int c, String variable) =>
      _w(super.formatQuadraticExpression(a, b, c, variable));

  @override
  String formatProduct(List<(int coefficient, int constant)> brackets,
          {int factor = 1,
          bool timesVariable = false,
          String variable = 'x',
          bool writtenOut = false}) =>
      _w(super.formatProduct(brackets,
          factor: factor,
          timesVariable: timesVariable,
          variable: variable,
          writtenOut: writtenOut));

  @override
  String formatSolutions(List<String> solutions) =>
      _w(super.formatSolutions(solutions));

  @override
  String promptExpand(String expression, {required bool simplify}) =>
      _w(super.promptExpand(expression, simplify: simplify));

  @override
  String promptFactorise(String expression, {required bool fully}) =>
      _w(super.promptFactorise(expression, fully: fully));

  @override
  String promptSolveRounded(String equation, int decimalPlaces) =>
      _w(super.promptSolveRounded(equation, decimalPlaces));

  @override
  String stepMultiplyBracket(String outside) =>
      _w(super.stepMultiplyBracket(outside));

  @override
  String stepExpandBracket(String position, String outside) =>
      _w(super.stepExpandBracket(position, outside));

  @override
  String stepSquareBracket() => _w(super.stepSquareBracket());

  @override
  String stepMultiplyParts(String parts) => _w(super.stepMultiplyParts(parts));

  @override
  String stepCollectTerms(String variable) =>
      _w(super.stepCollectTerms(variable));

  @override
  String stepCollectNumbers() => _w(super.stepCollectNumbers());

  @override
  String stepExpressionIs(String expression) =>
      _w(super.stepExpressionIs(expression));

  @override
  String stepCommonNumber(String factor, String a, String b) =>
      _w(super.stepCommonNumber(factor, a, b));

  @override
  String stepCommonVariable(String variable) =>
      _w(super.stepCommonVariable(variable));

  @override
  String stepDivideParts(String outside) => _w(super.stepDivideParts(outside));

  @override
  String stepFindTwoNumbers(String product, String sum) =>
      _w(super.stepFindTwoNumbers(product, sum));

  @override
  String stepTwoNumbersAre(String first, String second) =>
      _w(super.stepTwoNumbersAre(first, second));

  @override
  String stepSameNumberTwice(String number) =>
      _w(super.stepSameNumberTwice(number));

  @override
  String stepDifferenceOfSquares(String first, String second) =>
      _w(super.stepDifferenceOfSquares(first, second));

  @override
  String stepPlusAndMinus() => _w(super.stepPlusAndMinus());

  @override
  String stepMultiplyEnds() => _w(super.stepMultiplyEnds());

  @override
  String stepSplitMiddle(String middle) => _w(super.stepSplitMiddle(middle));

  @override
  String stepFactorisePairs() => _w(super.stepFactorisePairs());

  @override
  String stepWriteBrackets(String brackets) =>
      _w(super.stepWriteBrackets(brackets));

  @override
  String stepSquareRootBothSides() => _w(super.stepSquareRootBothSides());

  @override
  String stepProductIsZero() => _w(super.stepProductIsZero());

  @override
  String stepPartIsZero(String equation, String solution) =>
      _w(super.stepPartIsZero(equation, solution));

  @override
  String stepMakeOneSideZero() => _w(super.stepMakeOneSideZero());

  @override
  String stepQuadraticFormula(String a, String b, String c) =>
      _w(super.stepQuadraticFormula(a, b, c));

  @override
  String stepDiscriminant() => _w(super.stepDiscriminant());

  @override
  String stepFormulaRoot(String sign) => _w(super.stepFormulaRoot(sign));

  @override
  String stepSolutionsAre(String solutions, {bool rounded = false}) =>
      _w(super.stepSolutionsAre(solutions, rounded: rounded));

  @override
  String stepMultiplySecondPart() => _w(super.stepMultiplySecondPart());

  @override
  String stepDivideSecondPart() => _w(super.stepDivideSecondPart());

  @override
  String stepVariableIsZero(String variable, String solution) =>
      _w(super.stepVariableIsZero(variable, solution));

  @override
  String describeExpandingBrackets(Difficulty difficulty) =>
      _w(super.describeExpandingBrackets(difficulty));

  @override
  String describeFactorising(Difficulty difficulty) =>
      _w(super.describeFactorising(difficulty));

  @override
  String describeQuadraticEquations(Difficulty difficulty) =>
      _w(super.describeQuadraticEquations(difficulty));

  @override
  String describePowersAndRoots(Difficulty difficulty) =>
      _w(super.describePowersAndRoots(difficulty));

  @override
  String regularPolygon(int sides) => _w(super.regularPolygon(sides));

  @override
  String polygon(int sides) => _w(super.polygon(sides));

  @override
  String promptMissingAngle(String place, List<String> known) =>
      _w(super.promptMissingAngle(place, known));

  @override
  String promptTriangleThirdAngle(String a, String b) =>
      _w(super.promptTriangleThirdAngle(a, b));

  @override
  String promptQuadrilateralFourthAngle(List<String> known) =>
      _w(super.promptQuadrilateralFourthAngle(known));

  @override
  String promptIsoscelesAngle(String angle, {required bool apex}) =>
      _w(super.promptIsoscelesAngle(angle, apex: apex));

  @override
  String promptCrossingLines(String angle, {required bool opposite}) =>
      _w(super.promptCrossingLines(angle, opposite: opposite));

  @override
  String promptParallelLines(String angle, String relation) =>
      _w(super.promptParallelLines(angle, relation));

  @override
  String promptPolygonAngle(String polygon, {required bool exterior}) =>
      _w(super.promptPolygonAngle(polygon, exterior: exterior));

  @override
  String promptPolygonAngleSum(String polygon) =>
      _w(super.promptPolygonAngleSum(polygon));

  @override
  String stepAngleFact(String place, String total) =>
      _w(super.stepAngleFact(place, total));

  @override
  String stepAddKnownAngles() => _w(super.stepAddKnownAngles());

  @override
  String stepTakeFromTotal(String total) => _w(super.stepTakeFromTotal(total));

  @override
  String stepIsoscelesEqualAngles() => _w(super.stepIsoscelesEqualAngles());

  @override
  String stepShareBetweenTwo() => _w(super.stepShareBetweenTwo());

  @override
  String stepTwoEqualAngles() => _w(super.stepTwoEqualAngles());

  @override
  String stepVerticallyOpposite() => _w(super.stepVerticallyOpposite());

  @override
  String stepParallelRule(String relation) =>
      _w(super.stepParallelRule(relation));

  @override
  String stepExteriorAnglesSum() => _w(super.stepExteriorAnglesSum());

  @override
  String stepInteriorFromExterior() => _w(super.stepInteriorFromExterior());

  @override
  String stepPolygonTriangles(int sides, int triangles) =>
      _w(super.stepPolygonTriangles(sides, triangles));

  @override
  String stepAngleIs(String value) => _w(super.stepAngleIs(value));

  @override
  String stepEachAngleIs(String value) => _w(super.stepEachAngleIs(value));

  @override
  String stepAnglesAddUpTo(String value) => _w(super.stepAnglesAddUpTo(value));

  @override
  String describeAngles(Difficulty difficulty) =>
      _w(super.describeAngles(difficulty));

  @override
  ItemNoun itemNoun(String key) {
    final noun = super.itemNoun(key);
    return ItemNoun(_w(noun.singular), _w(noun.plural));
  }

  @override
  String countOf(int count, ItemNoun noun) => _w(super.countOf(count, noun));

  @override
  String formatNote(int majorUnits, String currency) =>
      _w(super.formatNote(majorUnits, currency));

  @override
  String stepMultiply(String calculation) =>
      _w(super.stepMultiply(calculation));

  @override
  String promptGetsMore(
          String name, int a, ItemNoun item, String giver, int b) =>
      _w(super.promptGetsMore(name, a, item, giver, b));

  @override
  String promptGivesAway(
          String name, int a, ItemNoun item, String receiver, int b) =>
      _w(super.promptGivesAway(name, a, item, receiver, b));

  @override
  String promptAltogether(
          String name, int a, ItemNoun item, String other, int b) =>
      _w(super.promptAltogether(name, a, item, other, b));

  @override
  String promptHowManyMore(
          String name, int a, ItemNoun item, String other, int b) =>
      _w(super.promptHowManyMore(name, a, item, other, b));

  @override
  String promptPacksGiveAway(String name, int packs, int each, ItemNoun item,
          int given, String receiver) =>
      _w(super.promptPacksGiveAway(name, packs, each, item, given, receiver));

  @override
  String promptShareThenGiveAway(
          String name, int total, ItemNoun item, int people, int used) =>
      _w(super.promptShareThenGiveAway(name, total, item, people, used));

  @override
  String promptMoreThenGiveAway(String name, int a, ItemNoun item, String giver,
          int b, int c, String receiver) =>
      _w(super.promptMoreThenGiveAway(name, a, item, giver, b, c, receiver));

  @override
  String promptRowsAndLeftOver(
          String name, int rows, int each, ItemNoun item, int extra) =>
      _w(super.promptRowsAndLeftOver(name, rows, each, item, extra));

  @override
  String promptChange(
          String name, int count, ItemNoun item, String price, String note) =>
      _w(super.promptChange(name, count, item, price, note));

  @override
  String promptTwoItems(String name, int count1, ItemNoun item1, String price1,
          int count2, ItemNoun item2, String price2) =>
      _w(super
          .promptTwoItems(name, count1, item1, price1, count2, item2, price2));

  @override
  String promptEndTime(int event, String start, String length) =>
      _w(super.promptEndTime(event, start, length));

  @override
  String promptTimeBetween(
          String name, int journey, String start, String end) =>
      _w(super.promptTimeBetween(name, journey, start, end));

  @override
  String promptTotalTime(String name, int activity1, String length1,
          int activity2, String length2) =>
      _w(super.promptTotalTime(name, activity1, length1, activity2, length2));

  @override
  String promptMeasureLeft(
          int quantity, String name, String whole, int count, String each) =>
      _w(super.promptMeasureLeft(quantity, name, whole, count, each));

  @override
  String promptMeasureTotal(
          int quantity, String name, String whole, int count, String each) =>
      _w(super.promptMeasureTotal(quantity, name, whole, count, each));

  @override
  String stepAddOn(String calculation) => _w(super.stepAddOn(calculation));

  @override
  String stepTakeAway(String calculation) =>
      _w(super.stepTakeAway(calculation));

  @override
  String stepFindDifference(String calculation) =>
      _w(super.stepFindDifference(calculation));

  @override
  String stepMultiplyGroups(String calculation) =>
      _w(super.stepMultiplyGroups(calculation));

  @override
  String stepShareEqually(String calculation) =>
      _w(super.stepShareEqually(calculation));

  @override
  String stepFindCost(ItemNoun item, String calculation) =>
      _w(super.stepFindCost(item, calculation));

  @override
  String stepAddCosts(String calculation) =>
      _w(super.stepAddCosts(calculation));

  @override
  String stepTakeFromNote(String note, String calculation) =>
      _w(super.stepTakeFromNote(note, calculation));

  @override
  String stepAddTime(String amount, String time) =>
      _w(super.stepAddTime(amount, time));

  @override
  String stepTimeSpan(String from, String to, String length) =>
      _w(super.stepTimeSpan(from, to, length));

  @override
  String stepAddTimes(String calculation) =>
      _w(super.stepAddTimes(calculation));

  @override
  String stepConvert(int quantity, String from, String to) =>
      _w(super.stepConvert(quantity, from, to));

  @override
  String conclusionHas(String name, int answer, ItemNoun item) =>
      _w(super.conclusionHas(name, answer, item));

  @override
  String conclusionAltogether(int answer, ItemNoun item) =>
      _w(super.conclusionAltogether(answer, item));

  @override
  String conclusionMore(String name, int answer, ItemNoun item, String other) =>
      _w(super.conclusionMore(name, answer, item, other));

  @override
  String conclusionEach(int answer, ItemNoun item) =>
      _w(super.conclusionEach(answer, item));

  @override
  String conclusionChange(String name, String amount) =>
      _w(super.conclusionChange(name, amount));

  @override
  String conclusionSpend(String name, String amount) =>
      _w(super.conclusionSpend(name, amount));

  @override
  String conclusionEndTime(int event, String time) =>
      _w(super.conclusionEndTime(event, time));

  @override
  String conclusionTimeBetween(int journey, String length) =>
      _w(super.conclusionTimeBetween(journey, length));

  @override
  String conclusionTotalTime(String name, String length) =>
      _w(super.conclusionTotalTime(name, length));

  @override
  String conclusionMeasureLeft(int quantity, String amount) =>
      _w(super.conclusionMeasureLeft(quantity, amount));

  @override
  String conclusionMeasureTotal(int quantity, String amount) =>
      _w(super.conclusionMeasureTotal(quantity, amount));

  @override
  String describeWordProblems(
    Difficulty difficulty, {
    bool money = true,
    bool time = true,
    bool measures = true,
  }) =>
      _w(super.describeWordProblems(
        difficulty,
        money: money,
        time: time,
        measures: measures,
      ));

  @override
  String topicName(String topicId) => _w(super.topicName(topicId));

  @override
  String difficultyName(Difficulty difficulty) =>
      _w(super.difficultyName(difficulty));

  @override
  String worksheetTitle(List<String> topics, String difficulty) =>
      _w(super.worksheetTitle(topics, difficulty));

  @override
  String get answerKeyHeading => _w(super.answerKeyHeading);

  @override
  String get worksheetNameLabel => _w(super.worksheetNameLabel);

  @override
  String get worksheetDateLabel => _w(super.worksheetDateLabel);

  @override
  String answerLine(String answer) => _w(super.answerLine(answer));

  @override
  String choiceLabel(int index) => _w(super.choiceLabel(index));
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
