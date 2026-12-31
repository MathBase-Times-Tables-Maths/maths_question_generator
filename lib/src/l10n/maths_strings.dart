import '../core/answer_parsing.dart';
import '../core/difficulty.dart';

/// All user-facing text, so that other languages can be added without
/// touching generator logic (spec §10).
///
/// To translate, extend [EnglishMathsStrings] and override what you need.
/// Members added in later versions then fall back to English instead of
/// breaking your translation. This class is `sealed`, so translations
/// cannot extend it directly and miss those defaults (spec D15).
///
/// Changing the active strings changes text only, never numbers.
sealed class MathsStrings {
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

  /// Formats a ratio from its [parts], for example `2:3` or `2:3:4`.
  String formatRatio(List<int> parts);

  /// The word or symbol between a quotient and its remainder, such as `r`.
  String get remainderWord;

  /// Formats an amount of money in minor units, for example `£12.50` or
  /// `45p`. [currency] is an ISO 4217 code such as `GBP`.
  String formatMoney(int minorUnits, String currency);

  /// Formats a length of time, for example `1 hour 20 minutes`.
  String formatDuration(int minutes);

  /// Formats a time of day, for example `3:45 pm`.
  String formatClockTime(int minutesSinceMidnight);

  // ---------------------------------------------------------------------
  // Prompts and worked steps. Numbers and expressions arrive already
  // formatted; these members only supply the words around them.

  /// The name of a place-value column: 0 is the ones, 1 the tens and so on;
  /// −1 is the tenths, −2 the hundredths and so on. [plural] gives "tens"
  /// rather than "ten".
  String placeName(int power, {bool plural = true});

  /// Asks for the value of [expression], for example `What is 47 + 38?`.
  String promptCalculate(String expression);

  /// Asks for the missing number in [equation], for example
  /// `What is the missing number? 7 × ? = 56`.
  String promptMissingNumber(String equation);

  /// Asks for the value of a division [expression] as a quotient and
  /// remainder.
  String promptDivideWithRemainder(String expression);

  /// The closing step that states the result, for example
  /// `So 47 + 38 = 85.`
  String stepSo(String equation);

  /// The closing step of a missing-number question.
  String stepMissingNumberIs(String number);

  /// Adding small numbers by counting on from [start].
  String stepCountOn(String start, String count);

  /// Subtracting small numbers by counting back from [start].
  String stepCountBack(String start, String count);

  /// One column of column addition. [digits] are the digits in the column
  /// and [carriedIn] the digit carried from the column before, if any. When
  /// [carry] is given, [write] is written in this column and [carry] is
  /// carried to the next.
  String stepAddColumn(
    int power,
    List<String> digits,
    String? carriedIn,
    String total, {
    String? write,
    String? carry,
  });

  /// One column of column subtraction.
  String stepSubtractColumn(
    int power,
    String top,
    String bottom,
    String result,
  );

  /// A column of a written calculation that holds only [digit], which is
  /// written in the answer.
  String stepCopyColumn(int power, String digit);

  /// Exchanging before a column subtraction: [top] is smaller than
  /// [bottom], so one unit is exchanged from column [fromPower] down to
  /// column [toPower], through any empty (zero) columns between them.
  String stepExchange(String top, String bottom, int fromPower, int toPower);

  /// Starts a decimal column calculation: line up the decimal points.
  String stepLineUpPoints();

  /// Writes [number] as [padded], with zeros added so it has [places]
  /// decimal places like the other number.
  String stepPadWithZeros(String number, String padded, int places);

  /// Multiplying ([multiply] true) or dividing by [power] (10, 100 or
  /// 1,000, already formatted) moves every digit [places] places left or
  /// right.
  String stepMoveDigits(String power, int places, {required bool multiply});

  /// Works out [calculation] (already formatted) with the decimal points
  /// left out.
  String stepIgnorePoints(String calculation);

  /// The numbers being multiplied have [places] decimal places altogether,
  /// so the answer, [result], has [places] decimal places too.
  String stepCountDecimalPlaces(int places, String result);

  /// Puts the decimal point of the quotient [result] in line with the point
  /// in the [dividend].
  String stepDivisionPoint(String dividend, String result);

  /// Asks for a temperature after a change: it starts at [start] and rises
  /// ([rise] true) or falls by [change]. Both are already formatted with
  /// their unit, such as `3°C`.
  String promptTemperatureChange(
    String start,
    String change, {
    required bool rise,
  });

  /// Counting along a number line from [start], on ([up] true) or back, by
  /// [count], passing [stops]: `Start at −3 and count on 5: −2, −1, 0, 1, 2.`
  String stepCountAlong(
    String start,
    String count,
    List<String> stops, {
    required bool up,
  });

  /// Adding the negative number [negative] is the same as subtracting its
  /// size [size].
  String stepAddingNegative(String negative, String size);

  /// Subtracting the negative number [negative] is the same as adding its
  /// size [size].
  String stepSubtractingNegative(String negative, String size);

  /// Multiplying or dividing: the signs are the same ([sameSigns] true), so
  /// the answer, [result], is positive, or different, so it is negative.
  String stepSignRule(String result, {required bool sameSigns});

  /// The final temperature, already formatted with its unit.
  String stepTemperatureIs(String temperature);

  /// Explains that [smaller] − [larger] is negative, so the calculation is
  /// done the other way round and the sign changed.
  String stepSwapForNegative(String smaller, String larger);

  /// Adding numbers with different signs: subtract the sizes.
  String stepDifferentSigns(String larger, String smaller);

  /// The result takes the sign of the number further from zero.
  String stepTakeSign(String number, {required bool negative});

  /// Recalling a times-table fact from the [table] times table.
  String stepTimesTableFact(String table);

  /// Finding a missing factor by counting up in [table]s to [product].
  String stepCountUpTo(String table, String product);

  /// Splitting [number] into place-value [parts].
  String stepPartition(String number, List<String> parts);

  /// Multiplying one part of a partitioned number.
  String stepMultiplyPart(String part, String by);

  /// Adding the partial results together.
  String stepAddParts();

  /// Long multiplication: multiplying [number] by the [power] digit of the
  /// other factor, worth [value].
  String stepMultiplyByPlace(String number, String value, int power);

  /// Working with the sizes of the numbers, ignoring a minus sign.
  String stepIgnoreSign();

  /// Starts a multiplication or division of two negative numbers by working
  /// without both minus signs.
  String stepIgnoreSigns();

  /// One factor is negative, so the product is negative.
  String stepNegativeProduct();

  /// Recalling a division fact from the [divisor] times table.
  String stepDivisionFact(String divisor);

  /// Short division: [divisor] does not go into the first [digit], so the
  /// division starts with [combined].
  String stepDivisionStart(String divisor, String digit, String combined);

  /// Short division of [working] by [divisor], giving [quotient] with
  /// [remainder] left over, which is carried when [carry] is true.
  String stepShortDivision(
    String working,
    String divisor,
    String quotient,
    String remainder, {
    required bool carry,
  });

  /// Long division of [working] by [divisor]: [quotient] lots make
  /// [product], leaving [remainder]. When [next] is given, the next digit is
  /// brought down to make it.
  String stepLongDivision(
    String working,
    String divisor,
    String quotient,
    String product,
    String remainder, {
    String? next,
  });

  /// Formats an inclusive range of whole numbers, for example `10 to 20`.
  String formatRange(int min, int max);

  /// Joins [items] into a list, for example `1, 2, 5 and 10`.
  String formatList(List<String> items);

  /// Describes default addition questions at [difficulty].
  String describeAddition(Difficulty difficulty);

  /// Describes addition with custom ranges ([first] and [second] are
  /// formatted ranges).
  String describeAdditionRanges(String first, String second);

  /// Describes default subtraction questions at [difficulty].
  String describeSubtraction(Difficulty difficulty);

  /// Describes subtraction with custom ranges for the first number and the
  /// number taken away.
  String describeSubtractionRanges(String first, String second);

  /// Describes default multiplication questions at [difficulty].
  String describeMultiplication(Difficulty difficulty);

  /// Describes multiplication with custom ranges.
  String describeMultiplicationRanges(String first, String second);

  /// Describes default division questions at [difficulty].
  String describeDivision(Difficulty difficulty);

  /// Describes division with custom [divisors] and [quotients] ranges, with
  /// a remainder when [remainder] is true.
  String describeDivisionRanges(
    String divisors,
    String quotients, {
    required bool remainder,
  });

  /// Describes times-tables questions: the [tables] (formatted numbers)
  /// times [minFactor] to [maxFactor]. When some questions have a missing
  /// factor, [missingPercent] is their formatted percentage and
  /// [missingExample] an example equation such as `7 × ? = 56`.
  String describeTimesTables(
    List<String> tables,
    String minFactor,
    String maxFactor, {
    String? missingPercent,
    String? missingExample,
  });

  // ---------------------------------------------------------------------
  // Fractions

  /// Asks for [fraction] in its simplest form.
  String promptSimplifyFraction(String fraction);

  /// A counting story for "what fraction?" questions: [part] of [whole]
  /// things have some property. [story] is 0 to 4 and picks the things and
  /// the property (in English: red sweets, blue counters, green marbles,
  /// yellow flowers, white cars).
  String promptIdentifyFraction(int story, int part, int whole);

  /// [part] out of [whole] is the [fraction] `part/whole`.
  String stepPartOfWhole(String part, String whole, String fraction);

  /// The highest common factor of [a] and [b] is [hcf].
  String stepHighestCommonFactor(String a, String b, String hcf);

  /// Divide the numerator and the denominator by [hcf].
  String stepDivideByHcf(String hcf);

  /// The denominators are the same, so add (or, when [add] is false,
  /// subtract) the numerators.
  String stepSameDenominator({required bool add});

  /// The lowest common denominator of [a] and [b] is [lcd].
  String stepCommonDenominator(String a, String b, String lcd);

  /// Write [fraction] with the [denominator] by multiplying its numerator
  /// and denominator by [factor].
  String stepEquivalentFraction(
    String fraction,
    String denominator,
    String factor,
  );

  /// Multiply the numerators together and the denominators together.
  String stepMultiplyFractions();

  /// Dividing by [divisor] is the same as multiplying by its [reciprocal].
  String stepDivideByFraction(String divisor, String reciprocal);

  /// Write the mixed number [mixed] as an improper fraction.
  String stepMixedToImproper(String mixed);

  /// Write the improper fraction [fraction] as a mixed number.
  String stepImproperToMixed(String fraction);

  /// Describes default fractions questions at [difficulty].
  String describeFractions(Difficulty difficulty);

  // ---------------------------------------------------------------------
  // Percentages

  /// Asks for [percent] of [amount], for example `What is 25% of 80?`.
  String promptPercentOf(String percent, String amount);

  /// Asks for the percentage increase (or decrease) from [from] to [to].
  String promptPercentageChange(
    String from,
    String to, {
    required bool increase,
  });

  /// After a [percent] increase (or decrease) a number is [after]; asks
  /// for the number before the change.
  String promptReversePercentage(
    String percent,
    String after, {
    required bool increase,
  });

  /// After a [percent] increase (or, in a sale, a decrease) a price is
  /// [after]; asks for the price before the change.
  String promptReversePrice(
    String percent,
    String after, {
    required bool increase,
  });

  /// [percent] is the [fraction] `1/divisor`, so divide by [divisor].
  String stepPercentIsFraction(
    String percent,
    String fraction,
    String divisor,
  );

  /// Find 1% by dividing by 100.
  String stepFindOnePercent();

  /// Multiply 1% by [count] to find [percent].
  String stepScaleOnePercent(String count, String percent);

  /// Multiply by [count], then divide by 100.
  String stepMultiplyThenDivideBy100(String count);

  /// The closing step of a "percentage of" question: [percent] of [amount]
  /// is [result].
  String stepPercentOfIs(String percent, String amount, String result);

  /// Work out the change.
  String stepFindChange();

  /// Divide the change by the original amount, then multiply by 100.
  String stepChangeOverOriginal();

  /// The closing step of a percentage-change question.
  String stepPercentageChangeIs(String percent, {required bool increase});

  /// [amount] is [percent] of the original amount.
  String stepAmountIsPercentOfOriginal(String amount, String percent);

  /// Divide by [divisor], then multiply by 100.
  String stepDivideThenMultiplyBy100(String divisor);

  /// The closing step of a reverse-percentage question.
  String stepOriginalWas(String amount);

  /// Describes default percentages questions at [difficulty].
  String describePercentages(Difficulty difficulty);

  // ---------------------------------------------------------------------
  // Order of operations and linear equations

  /// Shows that [variable] has the already formatted [value], for example
  /// `x = 5` (spec D36).
  String formatVariableValue(String variable, String value);

  /// A term such as `3x`, `x` or `−x`: [coefficient] times [variable].
  String formatTerm(int coefficient, String variable);

  /// The already formatted [base] to the power [exponent], for example
  /// `3²`.
  String formatPower(String base, int exponent);

  /// Asks to solve [equation], for example `Solve 3x + 5 = 20.`
  String promptSolve(String equation);

  /// Working out [calculation] inside brackets first.
  String stepInsideBrackets(String calculation);

  /// Working out the power [calculation].
  String stepPower(String calculation);

  /// Multiplying or dividing ([calculation]) before adding and subtracting.
  String stepMultiplyOrDivide(String calculation);

  /// Adding or subtracting ([calculation]) from left to right.
  String stepAddOrSubtract(String calculation);

  /// Adding [amount] (a number or a term such as `2x`) to both sides.
  String stepAddToBothSides(String amount);

  /// Subtracting [amount] (a number or a term such as `2x`) from both
  /// sides.
  String stepSubtractFromBothSides(String amount);

  /// Dividing both sides by [divisor].
  String stepDivideBothSides(String divisor);

  /// The closing check of an equation (spec D37): with [solution] (such as
  /// `x = 5`), [calculation] (such as `3 × 5 + 5 = 20`) holds.
  String stepCheck(String solution, String calculation);

  /// Describes default order-of-operations questions at [difficulty].
  String describeOrderOfOperations(Difficulty difficulty);

  /// Describes default linear-equation questions at [difficulty].
  String describeLinearEquations(Difficulty difficulty);

  /// Describes default decimals questions at [difficulty].
  String describeDecimals(Difficulty difficulty);

  /// Describes default negative-numbers questions at [difficulty].
  String describeNegativeNumbers(Difficulty difficulty);

  /// Asks for [ratio] in its simplest form.
  String promptSimplifyRatio(String ratio);

  /// A "for every" story (D79): there are [first] of the first things for
  /// every [second] of the second things, and [known] of one of them; asks
  /// how many there are of the other. [knowFirst] says which is known.
  /// [story] is 0 to 4 and picks the things (in English: red and blue
  /// counters, boys and girls, apples and pears, cars and vans, adults and
  /// children).
  String promptForEvery(
    int story,
    String first,
    String second,
    String known, {
    required bool knowFirst,
  });

  /// [names] (two or three) share [total] in the ratio [ratio]; asks how
  /// much [asked] gets.
  String promptShareTotal(
    List<String> names,
    String ratio,
    String total,
    String asked,
  );

  /// [names] share some money in the ratio [ratio] and [knownName] gets
  /// [known]; asks how much [asked] gets, or the total shared when [asked]
  /// is `null`.
  String promptShareFromPart(
    List<String> names,
    String ratio,
    String knownName,
    String known,
    String? asked,
  );

  /// Two [names] share some money in the ratio [ratio] and [more] gets
  /// [difference] more than [less]; asks how much [asked] gets.
  String promptShareDifference(
    List<String> names,
    String ratio,
    String more,
    String less,
    String difference,
    String asked,
  );

  /// The ratio of the first things to the second things of [story] (as in
  /// [promptForEvery]) is [ratio]; asks what fraction are the first things,
  /// or the second things when [first] is false.
  String promptRatioToFraction(int story, String ratio, {required bool first});

  /// Divide both parts of the ratio by [hcf].
  String stepDivideRatioByHcf(String hcf);

  /// Divide to find the scale factor between the known number and its part.
  String stepScaleFactor();

  /// Multiply the other part of the ratio by the scale factor.
  String stepScaleOtherPart();

  /// The closing step of a "for every" story: there are [count] of the
  /// first things of [story], or the second things when [first] is false.
  String stepThereAre(int story, String count, {required bool first});

  /// Add the parts of the ratio to find the total number of parts.
  String stepAddRatioParts();

  /// Divide the amount by the number of parts to find one part.
  String stepOnePart();

  /// [name]'s [parts] parts are worth [amount], so divide to find one part.
  String stepOnePartFrom(String name, int parts, String amount);

  /// Find how many parts more [more] gets than [less].
  String stepDifferenceInParts(String more, String less);

  /// The difference of [parts] parts is worth [amount], so divide to find
  /// one part.
  String stepOnePartFromDifference(int parts, String amount);

  /// [name] gets [parts] parts: multiply one part by [parts].
  String stepPartsOf(String name, int parts);

  /// Multiply one part by the total number of parts.
  String stepTotalParts();

  /// The closing step: [name] gets [amount].
  String stepGets(String name, String amount);

  /// The closing step: they share [amount] altogether.
  String stepSharedAltogether(String amount);

  /// The things of [story] (first or second) are [part] of the [total]
  /// parts, so the fraction is [fraction].
  String stepRatioFraction(
    int story,
    String part,
    String total,
    String fraction, {
    required bool first,
  });

  /// Describes the ratio questions at [difficulty].
  String describeRatio(Difficulty difficulty);

  /// Asks for the area (or, when [area] is false, the perimeter) of a
  /// rectangle [length] long and [width] wide, or of a square with sides
  /// of [length] when [width] is `null`. Lengths arrive with their unit.
  String promptRectangle(String length, String? width, {required bool area});

  /// A rectangle has an area (or, when [fromArea] is false, a perimeter)
  /// of [given] and is [width] wide; asks how long it is.
  String promptMissingSide(String given, String width,
      {required bool fromArea});

  /// Asks for the area of a triangle with this [base] and perpendicular
  /// [height].
  String promptTriangleArea(String base, String height);

  /// A rectangle [length] by [width] has a corner cut out, [cutLength]
  /// along its length and [cutWidth] along its width; asks for the area
  /// (or, when [area] is false, the perimeter) of the shape that is left.
  String promptLShape(
    String length,
    String width,
    String cutLength,
    String cutWidth, {
    required bool area,
  });

  /// Asks for the area of a parallelogram with this [base], [slant] side
  /// and perpendicular [height].
  String promptParallelogramArea(String base, String slant, String height);

  /// Asks for the area of a trapezium with parallel sides [a] and [b] and
  /// perpendicular [height].
  String promptTrapeziumArea(String a, String b, String height);

  /// The area of a rectangle is its length × its width.
  String stepRectangleArea();

  /// The area of a square is its side × itself.
  String stepSquareArea();

  /// The perimeter is the total of all four sides.
  String stepAddFourSides();

  /// The length is the area ÷ the width.
  String stepLengthFromArea();

  /// Half the perimeter is one length and one width.
  String stepHalfPerimeter();

  /// Take away the width to find the length.
  String stepTakeAwayWidth();

  /// Multiply the base by the perpendicular height.
  String stepBaseTimesHeight();

  /// A triangle is half of a rectangle with the same base and height, so
  /// halve it.
  String stepHalveTriangle();

  /// The area of the whole rectangle, before the corner is cut out.
  String stepWholeRectangle();

  /// The area of the rectangle cut out.
  String stepCutOutArea();

  /// Take the cut-out away from the whole rectangle.
  String stepTakeAwayCutOut();

  /// Cutting out a corner moves two sides inwards without changing their
  /// total, so the perimeter is the whole rectangle's.
  String stepLShapePerimeter();

  /// The area of a parallelogram is base × perpendicular height, not the
  /// slanted side.
  String stepParallelogramArea();

  /// Add the parallel sides.
  String stepAddParallelSides();

  /// Multiply by the perpendicular height.
  String stepTimesHeight();

  /// Halve the result.
  String stepHalve();

  /// The closing step: the area is [value].
  String stepAreaIs(String value);

  /// The closing step: the perimeter is [value].
  String stepPerimeterIs(String value);

  /// The closing step: the rectangle is [value] long.
  String stepLengthIs(String value);

  /// Describes the area and perimeter questions at [difficulty].
  String describeAreaAndPerimeter(Difficulty difficulty);

  /// Asks for the diameter of a circle with a radius of [given] or, when
  /// [givenRadius] is false, the radius of one with a diameter of [given].
  String promptRadiusOrDiameter(String given, {required bool givenRadius});

  /// Asks for the circumference, to 1 decimal place, of a circle with a
  /// radius (or, when [givenRadius] is false, a diameter) of [given].
  String promptCircumference(String given, {required bool givenRadius});

  /// Asks for the area, to 1 decimal place, of a circle with a radius (or,
  /// when [givenRadius] is false, a diameter) of [given].
  String promptCircleArea(String given, {required bool givenRadius});

  /// Asks for the diameter (or, when [askRadius] is true, the radius), to 1
  /// decimal place, of a circle with this [circumference].
  String promptFromCircumference(String circumference,
      {required bool askRadius});

  /// Asks for the area (or, when [area] is false, the perimeter), to 1
  /// decimal place, of a semicircle with this [diameter].
  String promptSemicircle(String diameter, {required bool area});

  /// A value that goes on after [digits], for example "31.415…".
  String unroundedValue(String digits);

  /// The diameter is twice the radius.
  String stepDiameterFromRadius();

  /// The radius is half the diameter.
  String stepRadiusFromDiameter();

  /// The circumference is π × the diameter.
  String stepCircumferenceFormula();

  /// The area of a circle is π × the radius².
  String stepCircleAreaFormula();

  /// Square the radius.
  String stepSquareRadius();

  /// Multiply by π, giving its value (3.14159…) so a learner who forgot it
  /// sees it.
  String stepTimesPi();

  /// The circumference is π × the diameter, so the diameter is the
  /// circumference ÷ π, giving π's value as [stepTimesPi] does.
  String stepDiameterFromCircumference();

  /// A semicircle is half a circle, so halve the circle's area.
  String stepSemicircleHalf();

  /// The curved edge of a semicircle is half the circumference: π × the
  /// diameter ÷ 2, giving π's value as [stepTimesPi] does.
  String stepCurvedEdge();

  /// Add the straight edge, which is the diameter.
  String stepAddStraightEdge();

  /// Round to 1 decimal place.
  String stepRoundToOneDecimalPlace();

  /// The closing step: the circumference is [value].
  String stepCircumferenceIs(String value);

  /// The closing step: the diameter is [value].
  String stepDiameterIs(String value);

  /// The closing step: the radius is [value].
  String stepRadiusIs(String value);

  /// Describes the circle questions at [difficulty].
  String describeCircles(Difficulty difficulty);

  /// Asks for the [kind] of [numbers]: `mean`, `median`, `mode` or `range`.
  String promptAverage(String kind, List<String> numbers);

  /// Asks for the last of [count] numbers with this [mean], given the others,
  /// [known].
  String promptMissingFromMean(int count, String mean, List<String> known);

  /// Asks for the new mean when [added] joins a list of [count] numbers with
  /// this [mean].
  String promptNewMean(int count, String mean, String added);

  /// Asks for the mean score in a quiz, given how many pupils got each score.
  String promptFrequencyMean(List<(int pupils, int score)> results);

  /// The mode is the number that appears most often.
  String stepModeMeaning();

  /// [number] appears [times] times (2 or more), more than any other.
  String stepAppears(String number, int times);

  /// The range is the largest number take away the smallest.
  String stepRangeMeaning();

  /// Put the numbers in order; [numbers] are already sorted.
  String stepPutInOrder(List<String> numbers);

  /// The median is the middle [number].
  String stepMiddleNumber(String number);

  /// There are two middle numbers, [a] and [b]: find halfway between them.
  String stepTwoMiddleNumbers(String a, String b);

  /// Add the numbers.
  String stepAddTheNumbers();

  /// Divide the total by how many numbers there are, [count].
  String stepDivideByHowMany(int count);

  /// The closing step: the [kind] (as in [promptAverage]) is [value].
  String stepAverageIs(String kind, String value);

  /// The total of [count] numbers is their mean × [count].
  String stepTotalFromMean(int count);

  /// Add the numbers you know.
  String stepAddKnownNumbers();

  /// Add the new number to the total.
  String stepAddNewNumber();

  /// There are now [count] numbers, so divide the new total by [count].
  String stepDivideByNewCount(int count);

  /// The closing step: the new mean is [value].
  String stepNewMeanIs(String value);

  /// Multiply each score by how many pupils got it, then add.
  String stepMultiplyScores();

  /// Add to find how many pupils there are.
  String stepAddPupils();

  /// Divide the total score by the number of pupils.
  String stepDivideByPupils();

  /// The closing step: the mean score is [value].
  String stepMeanScoreIs(String value);

  /// Describes the statistics questions at [difficulty].
  String describeStatistics(Difficulty difficulty);

  /// The square root ([degree] 2) or cube root (3) of an already formatted
  /// [number], for example `√81` or `∛64`.
  String formatRoot(String number, int degree);

  /// Asks which power of [base] the [expression], such as `2³ × 2⁴`, equals.
  String promptIndexLaw(String expression, String base);

  /// Asks for the power of [base] that gives [number].
  String promptMissingPower(String base, String number);

  /// The [exponent] says how many of the [base] to multiply together.
  String stepPowerMeans(String base, int exponent);

  /// When the power goes down by 1, the value is divided by [base].
  String stepPowerDown(String base);

  /// Dividing by [base] once more, to get to the power 0.
  String stepPowerDownAgain(String base);

  /// Why an index [law] works (`multiply`, `divide` or `power`), counting
  /// how many of the [base] are multiplied: [first] to begin with, and
  /// [second] more, cancelled, or lots of them.
  String stepIndexLawReason(String law, String base, int first, int second);

  /// Any number except 0 to the power 0 is 1.
  String stepPowerOfZero();

  /// Any number to the power 1 is itself.
  String stepPowerOfOne();

  /// What the square root ([degree] 2) or cube root (3) of [number] means.
  String stepRootMeans(String number, int degree);

  /// Work out the powers and roots first.
  String stepPowersAndRootsFirst();

  /// Then multiply, before adding or subtracting.
  String stepThenMultiply();

  /// The rule for a [law]: `multiply` (add the powers), `divide` (subtract
  /// them) or `power` (a power of a power: multiply them).
  String stepIndexLaw(String law);

  /// Multiply by [base] until reaching [number], counting how many are used.
  String stepMultiplyUntil(String base, String number);

  /// The closing step: the missing [power].
  String stepPowerIs(String power);

  /// Asks for the highest common factor of the [numbers].
  String promptHighestCommonFactor(List<String> numbers);

  /// Asks for the lowest common multiple of the [numbers].
  String promptLowestCommonMultiple(List<String> numbers);

  /// Asks for the smallest prime number greater than [number].
  String promptNextPrime(String number);

  /// Asks how many factors [number] has.
  String promptFactorCount(String number);

  /// Asks for the highest common factor of two numbers written as prime
  /// factors, [a] and [b], such as `2³ × 3`.
  String promptPrimeFactorsHcf(String a, String b);

  /// Asks for the lowest common multiple of two numbers written as prime
  /// factors, [a] and [b].
  String promptPrimeFactorsLcm(String a, String b);

  /// Asks which power of [base], multiplied by the [known] factor (such as
  /// `3²`), gives [number].
  String promptMissingFactorPower(String number, String known, String base);

  /// A [story] with the numbers [a] and [b]: `buses` and `lights` need the
  /// lowest common multiple, `bags` and `ribbons` the highest common factor.
  String promptFactorStory(String story, String a, String b);

  /// Why a [story] of [promptFactorStory] needs the lowest common multiple or
  /// the highest common factor of [a] and [b].
  String stepFactorStory(String story, String a, String b);

  /// The closing step of a [story] of [promptFactorStory]: its [answer], with
  /// its unit.
  String stepFactorStoryAnswer(String story, String answer);

  /// Lists the [factors] of [number].
  String stepFactorsOf(String number, List<String> factors);

  /// Lists the common [factors].
  String stepCommonFactors(List<String> factors);

  /// The closing step: the highest common factor is [hcf].
  String stepHcfIs(String hcf);

  /// Counts up in [number]s: the [multiples] up to the answer.
  String stepMultiplesOf(String number, List<String> multiples);

  /// [multiple] is the first of those that is also a multiple of all the
  /// other [numbers].
  String stepFirstCommonMultiple(String multiple, List<String> numbers);

  /// The closing step: the lowest common multiple is [lcm].
  String stepLcmIs(String lcm);

  /// [number] is not prime, because it can be divided by [factor].
  String stepNotPrime(String number, String factor);

  /// [number] is prime.
  String stepIsPrime(String number);

  /// Lists the factor [pairs], such as `2 × 12`, of [number].
  String stepFactorPairs(String number, List<String> pairs);

  /// The pair [root] × [root] gives only one factor.
  String stepSquareFactorOnce(String root);

  /// The closing step: [number] has [count] factors.
  String stepFactorCount(String number, String count);

  /// For the highest common factor, use the lower power of each shared prime.
  String stepLowerPowers();

  /// For the lowest common multiple, use the higher power of every prime.
  String stepHigherPowers();

  /// Divide [number] by the [known] factor, such as `3²`.
  String stepDivideByKnownFactor(String number, String known);

  /// Describes the factors and primes questions at [difficulty].
  String describeFactorsAndPrimes(Difficulty difficulty);

  /// An expression such as `3n + 2` or `23 − 3n`: [coefficient] times
  /// [variable], plus [constant] (nothing when it is 0).
  String formatLinearExpression(int coefficient, int constant, String variable);

  /// [number] as a position in a list, such as `20th`.
  String formatOrdinal(int number);

  /// Asks for the number after the [terms] of a sequence.
  String promptNextTerm(List<String> terms);

  /// Asks for the missing number of a sequence; one of the [terms] is `?`.
  String promptMissingTerm(List<String> terms);

  /// Asks for the term at [position] (such as `10th`) of the sequence whose
  /// nth term is [rule], such as `3n + 2`.
  String promptTermFromRule(String rule, String position);

  /// Asks for the nth term of the sequence that starts with [terms].
  String promptNthTerm(List<String> terms);

  /// Asks for the term at [position] (such as `20th`) of the sequence that
  /// starts with [terms].
  String promptTermAt(List<String> terms, String position);

  /// Asks which term of the sequence whose nth term is [rule] is [term].
  String promptWhichTerm(String rule, String term);

  /// How each number of a sequence comes from the one before: [change] is
  /// `add`, `subtract`, `multiply` or `divide`, by [amount].
  String stepSequenceChange(String change, String amount);

  /// Apply the [change] of [stepSequenceChange] to [number], the one before.
  String stepNextTerm(String change, String number, String amount);

  /// The closing step: the number asked for is [term].
  String stepTermIs(String term);

  /// Put [position] in place of `n` in the rule.
  String stepReplaceN(String position);

  /// Multiply first, then add or subtract.
  String stepMultiplyBeforeAdding();

  /// The closing step: the term at [position] (such as `20th`) is [term].
  String stepTermAtIs(String position, String term);

  /// The [change] (`add` or `subtract`) is the same each time, so the rule
  /// adds or takes away the [term], such as `3n`.
  String stepRuleStart(String change, String term);

  /// In a sequence that goes down, the rule starts from the number that would
  /// come before the [first] one: [amount] more.
  String stepRuleBeforeFirst(String first, String amount);

  /// When `n` is 1 the [term] is [value], but the [first] number is needed:
  /// take one from the other to find what to add.
  String stepRuleConstant(String term, String value, String first);

  /// The closing step: the nth term is [rule].
  String stepNthTermIs(String rule);

  /// The number at [position] is this many [times] a step after the first:
  /// one fewer than the position. Each step is to [change] (`add` or
  /// `subtract`) the [amount].
  String stepRepeatStep(
      String change, String amount, String times, String position);

  /// [change] (`add` or `subtract`) the whole [amount] to or from the [first]
  /// number.
  String stepFromFirstTerm(String change, String amount, String first);

  /// Set the rule equal to [term].
  String stepRuleEqualsTerm(String term);

  /// The closing step: [term] is the one at [position], such as `20th`.
  String stepWhichTermIs(String term, String position);

  /// Describes the sequences questions at [difficulty].
  String describeSequences(Difficulty difficulty);

  /// A quadratic expression such as `x² − 5x + 6`: [a] times [variable]², plus
  /// [b] times [variable], plus [c]. Parts that are 0 are left out.
  String formatQuadraticExpression(int a, int b, int c, String variable);

  /// A product with brackets such as `3(2x + 5)` or `(x + 2)(x − 3)`: [factor],
  /// then [variable] when [timesVariable], then the [brackets]. A bracket that
  /// comes twice is squared unless [writtenOut].
  String formatProduct(List<(int coefficient, int constant)> brackets,
      {int factor = 1,
      bool timesVariable = false,
      String variable = 'x',
      bool writtenOut = false});

  /// Every one of the [solutions] of an equation, such as `x = 2` and `x = 3`.
  String formatSolutions(List<String> solutions);

  /// Asks to expand the brackets of [expression], and to [simplify] when there
  /// are parts to collect.
  String promptExpand(String expression, {required bool simplify});

  /// Asks to factorise [expression]; [fully] when it could be left half done.
  String promptFactorise(String expression, {required bool fully});

  /// Asks to solve [equation], giving answers to [decimalPlaces] places.
  String promptSolveRounded(String equation, int decimalPlaces);

  /// Multiply every part of a bracket by what is [outside] it, such as `3`.
  String stepMultiplyBracket(String outside);

  /// Multiply the second part of the bracket in the same way.
  String stepMultiplySecondPart();

  /// Expand the `first` or `second` bracket ([position]) by multiplying it by
  /// what is [outside] it, with its sign.
  String stepExpandBracket(String position, String outside);

  /// Squaring a bracket means multiplying it by itself.
  String stepSquareBracket();

  /// Multiply the `first`, `outside`, `inside` or `last` [parts] of two
  /// brackets.
  String stepMultiplyParts(String parts);

  /// Collect the parts with [variable] in them.
  String stepCollectTerms(String variable);

  /// Collect the numbers.
  String stepCollectNumbers();

  /// The closing step: the answer is [expression].
  String stepExpressionIs(String expression);

  /// [factor] is the highest common factor of [a] and [b].
  String stepCommonNumber(String factor, String a, String b);

  /// Both parts have [variable] in them, so it can go outside too.
  String stepCommonVariable(String variable);

  /// Put the common factor [outside] the bracket and divide each part by it to
  /// find what goes inside.
  String stepDivideParts(String outside);

  /// Divide the second part by the common factor in the same way.
  String stepDivideSecondPart();

  /// Find two numbers with this [product] and [sum].
  String stepFindTwoNumbers(String product, String sum);

  /// The two numbers of [stepFindTwoNumbers] are [first] and [second].
  String stepTwoNumbersAre(String first, String second);

  /// The two numbers of [stepFindTwoNumbers] are both [number].
  String stepSameNumberTwice(String number);

  /// Both parts are squares, of [first] and [second], and one is taken from
  /// the other.
  String stepDifferenceOfSquares(String first, String second);

  /// A difference of two squares gives one bracket with + and one with −.
  String stepPlusAndMinus();

  /// Multiply the number of x² by the number on its own.
  String stepMultiplyEnds();

  /// Use the two numbers to split the [middle] part, such as `7x`, in two.
  String stepSplitMiddle(String middle);

  /// Factorise the first two parts, then the last two; the bracket is the same.
  String stepFactorisePairs();

  /// Write the expression as [brackets].
  String stepWriteBrackets(String brackets);

  /// Take the square root of both sides, remembering the negative one.
  String stepSquareRootBothSides();

  /// When two things multiply to make 0, one of them is 0.
  String stepProductIsZero();

  /// Solve [equation], one part equal to 0, giving [solution].
  String stepPartIsZero(String equation, String solution);

  /// The [variable] itself is one of the parts, giving [solution].
  String stepVariableIsZero(String variable, String solution);

  /// Move everything to one side, so the other side is 0.
  String stepMakeOneSideZero();

  /// Use the quadratic formula with these values of [a], [b] and [c].
  String stepQuadraticFormula(String a, String b, String c);

  /// Work out the part of the formula under the square root.
  String stepDiscriminant();

  /// Work out the formula with the `plus` or `minus` [sign].
  String stepFormulaRoot(String sign);

  /// The closing step: the [solutions], [rounded] when they are not exact.
  String stepSolutionsAre(String solutions, {bool rounded = false});

  /// Describes the expanding brackets questions at [difficulty].
  String describeExpandingBrackets(Difficulty difficulty);

  /// Describes the factorising questions at [difficulty].
  String describeFactorising(Difficulty difficulty);

  /// Describes the quadratic equations questions at [difficulty].
  String describeQuadraticEquations(Difficulty difficulty);

  /// Describes the powers and roots questions at [difficulty].
  String describePowersAndRoots(Difficulty difficulty);

  /// Names a regular polygon with [sides] sides, with its article, for
  /// example "a regular hexagon", "an equilateral triangle" or "a square".
  String regularPolygon(int sides);

  /// Names any polygon with [sides] sides, with its article, for example
  /// "a pentagon", "an octagon" or "a quadrilateral".
  String polygon(int sides);

  /// Asks for the missing angle when angles meet at [place]: `line` (a
  /// straight line), `point` (around a point) or `right` (a right angle
  /// split into parts). [known] are the angles given, with their unit.
  String promptMissingAngle(String place, List<String> known);

  /// Asks for the third angle of a triangle with angles [a] and [b].
  String promptTriangleThirdAngle(String a, String b);

  /// Asks for the fourth angle of a quadrilateral with angles [known].
  String promptQuadrilateralFourthAngle(List<String> known);

  /// An isosceles triangle with [angle] between its two equal sides
  /// (when [apex] is true) or with two equal angles of [angle] each;
  /// asks for each other angle, or the third angle.
  String promptIsoscelesAngle(String angle, {required bool apex});

  /// Two straight lines cross and one of the angles is [angle]; asks for
  /// the angle vertically opposite it, or (when [opposite] is false) the
  /// angle next to it.
  String promptCrossingLines(String angle, {required bool opposite});

  /// A line crosses two parallel lines and one angle is [angle]; asks for
  /// its [relation]: `alternate`, `corresponding` or `co_interior`.
  String promptParallelLines(String angle, String relation);

  /// Asks for each exterior angle (or, when [exterior] is false, each
  /// interior angle) of [polygon], a regular polygon from
  /// [regularPolygon].
  String promptPolygonAngle(String polygon, {required bool exterior});

  /// Asks what the interior angles of [polygon] (from [polygon]) add up to.
  String promptPolygonAngleSum(String polygon);

  /// States the angle fact for [place]: `line`, `point`, `right`,
  /// `triangle` or `quadrilateral`, whose angles add up to [total].
  String stepAngleFact(String place, String total);

  /// Add the angles you know.
  String stepAddKnownAngles();

  /// Take that away from [total].
  String stepTakeFromTotal(String total);

  /// In an isosceles triangle the two angles that are not between the
  /// equal sides are equal.
  String stepIsoscelesEqualAngles();

  /// Share what is left equally between the two equal angles.
  String stepShareBetweenTwo();

  /// Add the two equal angles, then take them away from 180°.
  String stepTwoEqualAngles();

  /// Vertically opposite angles are equal.
  String stepVerticallyOpposite();

  /// States the rule for parallel lines and [relation] (`alternate`,
  /// `corresponding` or `co_interior`).
  String stepParallelRule(String relation);

  /// The exterior angles of any polygon add up to 360°.
  String stepExteriorAnglesSum();

  /// An interior angle and its exterior angle make a straight line.
  String stepInteriorFromExterior();

  /// A polygon with [sides] sides splits into [triangles] triangles, each
  /// with angles adding up to 180°.
  String stepPolygonTriangles(int sides, int triangles);

  /// The closing step: the angle is [value].
  String stepAngleIs(String value);

  /// The closing step for an isosceles triangle: each of the other two
  /// angles is [value].
  String stepEachAngleIs(String value);

  /// The closing step for a sum: the interior angles add up to [value].
  String stepAnglesAddUpTo(String value);

  /// Describes the angles questions at [difficulty].
  String describeAngles(Difficulty difficulty);

  // ---------------------------------------------------------------------
  // Word problems (D24, D46–D54)

  /// The singular and plural names of the built-in item [key] (one of
  /// `builtInItemKeys`), such as `apple` and
  /// `apples`.
  ItemNoun itemNoun(String key);

  /// [count] of [noun], such as `7 apples` or `1 apple`.
  String countOf(int count, ItemNoun noun);

  /// A whole amount of [majorUnits] in [currency] with no minor units, as
  /// on a note: `£10`.
  String formatNote(int majorUnits, String currency);

  /// Easy: [name] has [a] items and [giver] gives them [b] more.
  String promptGetsMore(String name, int a, ItemNoun item, String giver, int b);

  /// Easy: [name] has [a] items and gives [b] to [receiver].
  String promptGivesAway(
      String name, int a, ItemNoun item, String receiver, int b);

  /// Easy: [name] has [a] items and [other] has [b]; how many altogether?
  String promptAltogether(
      String name, int a, ItemNoun item, String other, int b);

  /// Easy: [name] has [a] items and [other] has [b]; how many more does
  /// [name] have?
  String promptHowManyMore(
      String name, int a, ItemNoun item, String other, int b);

  /// Medium: [name] buys [packs] packs of [each] items and gives [given] to
  /// [receiver].
  String promptPacksGiveAway(String name, int packs, int each, ItemNoun item,
      int given, String receiver);

  /// Medium: [name] shares [total] items equally between [people] friends,
  /// and each friend gives [used] away.
  String promptShareThenGiveAway(
      String name, int total, ItemNoun item, int people, int used);

  /// Medium: [name] has [a] items, [giver] gives them [b] more, then they
  /// give [c] to [receiver].
  String promptMoreThenGiveAway(String name, int a, ItemNoun item, String giver,
      int b, int c, String receiver);

  /// Medium: [name] puts [each] items in each of [rows] rows with [extra]
  /// left over.
  String promptRowsAndLeftOver(
      String name, int rows, int each, ItemNoun item, int extra);

  /// Money: [name] buys [count] items at [price] each and pays with a
  /// [note] note. [price] and [note] are already formatted.
  String promptChange(
      String name, int count, ItemNoun item, String price, String note);

  /// Money: [name] buys [count1] of [item1] at [price1] each and [count2]
  /// of [item2] at [price2] each. Prices are already formatted.
  String promptTwoItems(String name, int count1, ItemNoun item1, String price1,
      int count2, ItemNoun item2, String price2);

  /// Time: event [event] (0 to 4) starts at [start] and lasts [length];
  /// when does it finish? Times are already formatted.
  String promptEndTime(int event, String start, String length);

  /// Time: [name]'s journey [journey] (0 to 3) leaves at [start] and
  /// arrives at [end]; how long is it?
  String promptTimeBetween(String name, int journey, String start, String end);

  /// Time: [name] spends [length1] on activity [activity1] and [length2] on
  /// activity [activity2] (each 0 to 4); how long altogether?
  String promptTotalTime(String name, int activity1, String length1,
      int activity2, String length2);

  /// Measures: [name] takes [count] amounts of [each] from [whole] of
  /// quantity [quantity] (0 mass, 1 volume, 2 length); how much is left, in
  /// the small unit? Amounts are already formatted with units.
  String promptMeasureLeft(
      int quantity, String name, String whole, int count, String each);

  /// Measures: [name] has [whole] and [count] more amounts of [each] of
  /// quantity [quantity]; how much altogether, in the small unit?
  String promptMeasureTotal(
      int quantity, String name, String whole, int count, String each);

  /// Adding on: [calculation].
  String stepAddOn(String calculation);

  /// Multiplying: [calculation].
  String stepMultiply(String calculation);

  /// Taking away: [calculation].
  String stepTakeAway(String calculation);

  /// Finding the difference: [calculation].
  String stepFindDifference(String calculation);

  /// Multiplying to find how many in all the groups: [calculation].
  String stepMultiplyGroups(String calculation);

  /// Dividing to share equally: [calculation].
  String stepShareEqually(String calculation);

  /// Finding the cost of some [item]s: [calculation].
  String stepFindCost(ItemNoun item, String calculation);

  /// Adding the costs: [calculation].
  String stepAddCosts(String calculation);

  /// Taking the cost away from the [note]: [calculation].
  String stepTakeFromNote(String note, String calculation);

  /// Adding [amount] (a length of time) gives the time [time].
  String stepAddTime(String amount, String time);

  /// From [from] to [to] is [length].
  String stepTimeSpan(String from, String to, String length);

  /// Adding the lengths of time: [calculation].
  String stepAddTimes(String calculation);

  /// Changing [from] into the small unit of quantity [quantity]: [to].
  String stepConvert(int quantity, String from, String to);

  /// The closing step: [name] has [answer] items.
  String conclusionHas(String name, int answer, ItemNoun item);

  /// The closing step: they have [answer] items altogether.
  String conclusionAltogether(int answer, ItemNoun item);

  /// The closing step: [name] has [answer] more items than [other].
  String conclusionMore(String name, int answer, ItemNoun item, String other);

  /// The closing step: each friend has [answer] items left.
  String conclusionEach(int answer, ItemNoun item);

  /// The closing step: [name] gets [amount] change.
  String conclusionChange(String name, String amount);

  /// The closing step: [name] spends [amount] altogether.
  String conclusionSpend(String name, String amount);

  /// The closing step: event [event] finishes at [time].
  String conclusionEndTime(int event, String time);

  /// The closing step: journey [journey] takes [length].
  String conclusionTimeBetween(int journey, String length);

  /// The closing step: [name] spends [length] altogether.
  String conclusionTotalTime(String name, String length);

  /// The closing step: [amount] of quantity [quantity] is left.
  String conclusionMeasureLeft(int quantity, String amount);

  /// The closing step: [amount] of quantity [quantity] altogether.
  String conclusionMeasureTotal(int quantity, String amount);

  /// Describes word problems at [difficulty]; hard questions cover only the
  /// enabled groups ([money], [time] and [measures]; at least one is true).
  String describeWordProblems(
    Difficulty difficulty, {
    bool money = true,
    bool time = true,
    bool measures = true,
  });

  // Worksheets (the CLI, D61)

  /// The name of the topic with [topicId], for worksheet titles; for
  /// example `Times tables`. Unknown (custom) ids are returned as they are.
  String topicName(String topicId);

  /// The name of [difficulty], for worksheet titles; for example `medium`.
  String difficultyName(Difficulty difficulty);

  /// A worksheet title from the [topics] (from [topicName]) and the
  /// [difficulty] (from [difficultyName]).
  String worksheetTitle(List<String> topics, String difficulty);

  /// The heading of the answer key at the end of a worksheet.
  String get answerKeyHeading;

  /// The label of the line where a learner writes their name on a printed
  /// worksheet.
  String get worksheetNameLabel;

  /// The label of the line where a learner writes the date on a printed
  /// worksheet.
  String get worksheetDateLabel;

  /// The line that gives the [answer] to a question.
  String answerLine(String answer);

  /// The label of the choice at [index] (0 to 6): `A` to `G`.
  String choiceLabel(int index);
}

/// The singular and plural name of a thing counted in a word problem, such
/// as `apple` and `apples`.
final class ItemNoun {
  /// Creates a noun with its [singular] and [plural] forms.
  const ItemNoun(this.singular, this.plural);

  /// The name of one, such as `apple`.
  final String singular;

  /// The name of several, such as `apples`.
  final String plural;

  @override
  bool operator ==(Object other) =>
      other is ItemNoun && other.singular == singular && other.plural == plural;

  @override
  int get hashCode => Object.hash(singular, plural);

  @override
  String toString() => 'ItemNoun($singular, $plural)';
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
      unit == '%' || unit == '°C' || unit == '°'
          ? '$number$unit'
          : '$number $unit';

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
      '${formatInteger(quotient)} $remainderWord ${formatInteger(remainder)}';

  @override
  String formatRatio(List<int> parts) => parts.map(formatInteger).join(':');

  @override
  String get remainderWord => 'r';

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

  static const List<String> _placesSingular = [
    'one',
    'ten',
    'hundred',
    'thousand',
    'ten thousand',
    'hundred thousand',
    'million',
  ];

  static const List<String> _decimalPlacesSingular = [
    'tenth',
    'hundredth',
    'thousandth',
    'ten-thousandth',
    'hundred-thousandth',
    'millionth',
  ];

  @override
  String placeName(int power, {bool plural = true}) {
    final name = power < 0
        ? (-power <= _decimalPlacesSingular.length
            ? _decimalPlacesSingular[-power - 1]
            : '10^$power')
        : power < _placesSingular.length
            ? _placesSingular[power]
            : '10^$power';
    return plural ? '${name}s' : name;
  }

  @override
  String promptCalculate(String expression) => 'What is $expression?';

  @override
  String promptMissingNumber(String equation) =>
      'What is the missing number? $equation';

  @override
  String promptDivideWithRemainder(String expression) =>
      'What is $expression? Give your answer with a remainder.';

  @override
  String stepSo(String equation) => 'So $equation.';

  @override
  String stepMissingNumberIs(String number) =>
      'So the missing number is $number.';

  @override
  String stepCountOn(String start, String count) =>
      'Start at $start and count on $count.';

  @override
  String stepCountBack(String start, String count) =>
      'Start at $start and count back $count.';

  @override
  String stepAddColumn(
    int power,
    List<String> digits,
    String? carriedIn,
    String total, {
    String? write,
    String? carry,
  }) {
    final sum = [
      ...digits,
      if (carriedIn != null) '$carriedIn (carried)',
    ].join(' + ');
    final carrying = carry == null ? '' : ' Write $write and carry $carry.';
    return 'Add the ${placeName(power)}: $sum = $total.$carrying';
  }

  @override
  String stepSubtractColumn(
    int power,
    String top,
    String bottom,
    String result,
  ) =>
      'Subtract the ${placeName(power)}: $top \u2212 $bottom = $result.';

  @override
  String stepCopyColumn(int power, String digit) =>
      'Only $digit is in the ${placeName(power)}, so write $digit.';

  @override
  String stepExchange(String top, String bottom, int fromPower, int toPower) {
    final exchanges = [
      for (var p = fromPower; p > toPower; p--)
        '1 ${placeName(p, plural: false)} for 10 ${placeName(p - 1)}',
    ];
    final empty = [
      for (var p = toPower + 1; p < fromPower; p++) placeName(p),
    ];
    final because = empty.isEmpty
        ? ', so exchange'
        : ', but there are no ${empty.join(' or ')}, so exchange';
    return '$top is smaller than $bottom$because ${exchanges.join(', then ')}.';
  }

  @override
  String stepLineUpPoints() => 'Line up the decimal points.';

  @override
  String stepPadWithZeros(String number, String padded, int places) =>
      'Write $number as $padded so both numbers have $places decimal '
      'places.';

  @override
  String stepMoveDigits(String power, int places, {required bool multiply}) {
    final verb = multiply ? 'Multiplying' : 'Dividing';
    final distance = places == 1 ? '1 place' : '$places places';
    return '$verb by $power moves every digit $distance to the '
        '${multiply ? 'left' : 'right'}.';
  }

  @override
  String stepIgnorePoints(String calculation) =>
      'Leave out the decimal points and work out $calculation.';

  @override
  String stepCountDecimalPlaces(int places, String result) {
    final count = places == 1 ? '1 decimal place' : '$places decimal places';
    return 'The numbers being multiplied have $count altogether, so the '
        'answer has $count too: $result.';
  }

  @override
  String stepDivisionPoint(String dividend, String result) =>
      'Put the decimal point in the answer in line with the point in '
      '$dividend: $result.';

  @override
  String promptTemperatureChange(
    String start,
    String change, {
    required bool rise,
  }) =>
      'The temperature is $start. It ${rise ? 'rises' : 'falls'} by $change. '
      'What is the temperature now?';

  @override
  String stepCountAlong(
    String start,
    String count,
    List<String> stops, {
    required bool up,
  }) =>
      'Start at $start and count ${up ? 'on' : 'back'} $count: '
      '${stops.join(', ')}.';

  @override
  String stepAddingNegative(String negative, String size) =>
      'Adding $negative is the same as subtracting $size.';

  @override
  String stepSubtractingNegative(String negative, String size) =>
      'Subtracting $negative is the same as adding $size.';

  @override
  String stepSignRule(String result, {required bool sameSigns}) => sameSigns
      ? 'The signs are the same, so the answer is positive: $result.'
      : 'The signs are different, so the answer is negative: $result.';

  @override
  String stepTemperatureIs(String temperature) =>
      'So the temperature is now $temperature.';

  @override
  String stepSwapForNegative(String smaller, String larger) =>
      '$larger is bigger than $smaller, so work out $larger \u2212 $smaller '
      'and make the answer negative.';

  @override
  String stepDifferentSigns(String larger, String smaller) =>
      'One number is negative, so take the smaller size from the larger: '
      '$larger \u2212 $smaller.';

  @override
  String stepTakeSign(String number, {required bool negative}) =>
      '$number is further from zero, so the answer is '
      '${negative ? 'negative' : 'positive'}.';

  @override
  String stepTimesTableFact(String table) => 'Use the $table times table.';

  @override
  String stepCountUpTo(String table, String product) =>
      'Count up in ${table}s until you reach $product.';

  @override
  String stepPartition(String number, List<String> parts) =>
      'Split $number into ${parts.join(' + ')}.';

  @override
  String stepMultiplyPart(String part, String by) => 'Multiply $part by $by.';

  @override
  String stepAddParts() => 'Add the parts together.';

  @override
  String stepMultiplyByPlace(String number, String value, int power) =>
      'Multiply $number by $value (the ${placeName(power)}).';

  @override
  String stepIgnoreSign() =>
      'Work out the answer without the minus sign first.';

  @override
  String stepIgnoreSigns() =>
      'Work out the answer without the minus signs first.';

  @override
  String stepNegativeProduct() =>
      'One of the numbers is negative, so the answer is negative.';

  @override
  String stepDivisionFact(String divisor) => 'Use the $divisor times table.';

  @override
  String stepDivisionStart(String divisor, String digit, String combined) =>
      '$divisor does not go into $digit, so start with $combined.';

  @override
  String stepShortDivision(
    String working,
    String divisor,
    String quotient,
    String remainder, {
    required bool carry,
  }) {
    final question = 'How many ${divisor}s go into $working?';
    if (remainder == '0') return '$question $quotient exactly.';
    final carrying = carry ? ' Carry the $remainder.' : '';
    return '$question $quotient, with $remainder left over.$carrying';
  }

  @override
  String stepLongDivision(
    String working,
    String divisor,
    String quotient,
    String product,
    String remainder, {
    String? next,
  }) {
    final bringDown =
        next == null ? '' : ' Bring down the next digit to make $next.';
    return 'How many ${divisor}s go into $working? $quotient. '
        '$quotient \u00d7 $divisor = $product, and '
        '$working \u2212 $product = $remainder.$bringDown';
  }

  @override
  String formatRange(int min, int max) =>
      '${formatInteger(min)} to ${formatInteger(max)}';

  @override
  String formatList(List<String> items) => items.length <= 1
      ? items.join()
      : '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';

  @override
  String describeAddition(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Add two numbers from 1 to 9.',
        Difficulty.medium =>
          'Add two 2-digit numbers, carrying from the ones (47 + 38).',
        Difficulty.hard =>
          'Add 3- and 4-digit numbers with at least two carries.',
      };

  @override
  String describeAdditionRanges(String first, String second) =>
      'Add a number from $first to a number from $second.';

  @override
  String describeSubtraction(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Subtract numbers up to 9.',
        Difficulty.medium =>
          'Subtract 2-digit numbers, exchanging in the ones (52 \u2212 17).',
        Difficulty.hard =>
          'Subtract from 3- and 4-digit numbers, exchanging across a zero '
              '(503 \u2212 128).',
      };

  @override
  String describeSubtractionRanges(String first, String second) =>
      'Take a number from $second away from a number from $first.';

  @override
  String describeMultiplication(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Multiply two numbers from 2 to 9.',
        Difficulty.medium => 'Multiply a 2-digit number by a 1-digit number.',
        Difficulty.hard =>
          'Long multiplication: up to 3 digits \u00d7 2 digits (347 \u00d7 26).',
      };

  @override
  String describeMultiplicationRanges(String first, String second) =>
      'Multiply a number from $first by a number from $second.';

  @override
  String describeDivision(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Division facts from the 2 to 10 times tables.',
        Difficulty.medium => 'Divide up to 999 by 2 to 9 exactly.',
        Difficulty.hard =>
          'Divide up to 9,999 by 2 to 12 with a remainder (1,234 \u00f7 7).',
      };

  @override
  String describeDivisionRanges(
    String divisors,
    String quotients, {
    required bool remainder,
  }) =>
      'Divide by a number from $divisors, with an answer from $quotients'
      '${remainder ? ' and a remainder' : ''}.';

  @override
  String describeTimesTables(
    List<String> tables,
    String minFactor,
    String maxFactor, {
    String? missingPercent,
    String? missingExample,
  }) {
    final missing = missingPercent == null
        ? ''
        : '; $missingPercent missing factor'
            '${missingExample == null ? '' : ' ($missingExample)'}';
    return 'The ${formatList(tables)} times table'
        '${tables.length == 1 ? '' : 's'} \u00d7 $minFactor to $maxFactor'
        '$missing.';
  }

  // Fractions

  static const List<(String, String, String)> _fractionStories = [
    ('sweets in a bag', 'sweets', 'red'),
    ('counters on a table', 'counters', 'blue'),
    ('marbles in a jar', 'marbles', 'green'),
    ('flowers in a vase', 'flowers', 'yellow'),
    ('cars in a car park', 'cars', 'white'),
  ];

  @override
  String promptSimplifyFraction(String fraction) =>
      'Write $fraction in its simplest form.';

  @override
  String promptIdentifyFraction(int story, int part, int whole) {
    final (place, things, colour) = _fractionStories[story];
    return '${formatInteger(part)} of the ${formatInteger(whole)} $place '
        '${part == 1 ? 'is' : 'are'} $colour. '
        'What fraction of the $things ${part == 1 ? 'is' : 'are'} $colour?';
  }

  @override
  String stepPartOfWhole(String part, String whole, String fraction) =>
      '$part out of $whole is $fraction.';

  @override
  String stepHighestCommonFactor(String a, String b, String hcf) =>
      'The highest common factor of $a and $b is $hcf.';

  @override
  String stepDivideByHcf(String hcf) =>
      'Divide the numerator and the denominator by $hcf.';

  @override
  String stepSameDenominator({required bool add}) =>
      'The denominators are the same, so '
      '${add ? 'add' : 'subtract'} the numerators.';

  @override
  String stepCommonDenominator(String a, String b, String lcd) =>
      'The lowest common denominator of $a and $b is $lcd.';

  @override
  String stepEquivalentFraction(
    String fraction,
    String denominator,
    String factor,
  ) =>
      'Write $fraction with a denominator of $denominator: multiply the '
      'numerator and the denominator by $factor.';

  @override
  String stepMultiplyFractions() =>
      'Multiply the numerators together and the denominators together.';

  @override
  String stepDivideByFraction(String divisor, String reciprocal) =>
      'Dividing by $divisor is the same as multiplying by $reciprocal.';

  @override
  String stepMixedToImproper(String mixed) =>
      'Write $mixed as an improper fraction.';

  @override
  String stepImproperToMixed(String fraction) =>
      'Write $fraction as a mixed number.';

  @override
  String describeFractions(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Simplify fractions with denominators up to 10, '
            'and say what fraction of a group has a property.',
        Difficulty.medium =>
          'Add and subtract fractions with the same denominator (2 to 12).',
        Difficulty.hard =>
          'Add, subtract, multiply and divide fractions with different '
              'denominators (2 to 12), including mixed numbers.',
      };

  // Percentages

  /// "a" or "an" before a number written in figures, by how it is said:
  /// an 8, an 11, an 18, an 80.
  static String _article(String number) {
    final digits = number.replaceAll(RegExp('[^0-9]'), '');
    final an = digits.startsWith('8') ||
        ((digits.length == 2 || digits.length == 5) &&
            (digits.startsWith('11') || digits.startsWith('18')));
    return an ? 'an' : 'a';
  }

  @override
  String promptPercentOf(String percent, String amount) =>
      'What is $percent of $amount?';

  @override
  String promptPercentageChange(
    String from,
    String to, {
    required bool increase,
  }) =>
      'A number ${increase ? 'goes up' : 'goes down'} from $from to $to. '
      'What is the percentage ${increase ? 'increase' : 'decrease'}?';

  @override
  String promptReversePercentage(
    String percent,
    String after, {
    required bool increase,
  }) =>
      'After ${_article(percent)} $percent '
      '${increase ? 'increase' : 'decrease'}, a number is '
      '$after. What was the number before the '
      '${increase ? 'increase' : 'decrease'}?';

  @override
  String promptReversePrice(
    String percent,
    String after, {
    required bool increase,
  }) =>
      increase
          ? 'After ${_article(percent)} $percent price rise, a bike costs '
              '$after. '
              'What did it cost before the rise?'
          : 'In a sale with $percent off, a coat costs $after. '
              'What did it cost before the sale?';

  @override
  String stepPercentIsFraction(
    String percent,
    String fraction,
    String divisor,
  ) =>
      '$percent is $fraction, so divide by $divisor.';

  @override
  String stepFindOnePercent() => 'Find 1% by dividing by 100.';

  @override
  String stepScaleOnePercent(String count, String percent) =>
      'Multiply by $count to find $percent.';

  @override
  String stepMultiplyThenDivideBy100(String count) =>
      'Multiply by $count, then divide by 100.';

  @override
  String stepPercentOfIs(String percent, String amount, String result) =>
      'So $percent of $amount is $result.';

  @override
  String stepFindChange() => 'Work out the change.';

  @override
  String stepChangeOverOriginal() =>
      'Divide the change by the original amount, then multiply by 100.';

  @override
  String stepPercentageChangeIs(String percent, {required bool increase}) =>
      'So the percentage ${increase ? 'increase' : 'decrease'} is $percent.';

  @override
  String stepAmountIsPercentOfOriginal(String amount, String percent) =>
      '$amount is $percent of the original amount.';

  @override
  String stepDivideThenMultiplyBy100(String divisor) =>
      'Divide by $divisor, then multiply by 100.';

  @override
  String stepOriginalWas(String amount) =>
      'So the original amount was $amount.';

  @override
  String describePercentages(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Find 10%, 25% or 50% of a multiple of 20.',
        Difficulty.medium =>
          'Find any whole-number percentage of an amount (7% of 300).',
        Difficulty.hard =>
          'Percentage increase and decrease, and finding the original '
              'amount after a change (including prices).',
      };

  // Order of operations and linear equations

  @override
  String formatVariableValue(String variable, String value) =>
      '$variable = $value';

  @override
  String formatTerm(int coefficient, String variable) => switch (coefficient) {
        1 => variable,
        -1 => '$minusSign$variable',
        _ => '${formatInteger(coefficient)}$variable',
      };

  @override
  String formatPower(String base, int exponent) => '$base${[
        for (final d in '$exponent'.split(''))
          const [
            '⁰',
            '¹',
            '²',
            '³',
            '⁴',
            '⁵',
            '⁶',
            '⁷',
            '⁸',
            '⁹',
          ][int.parse(d)],
      ].join()}';

  @override
  String promptSolve(String equation) => 'Solve $equation.';

  @override
  String stepInsideBrackets(String calculation) =>
      'Work out the brackets: $calculation.';

  @override
  String stepPower(String calculation) => 'Work out the power: $calculation.';

  @override
  String stepMultiplyOrDivide(String calculation) =>
      'Multiply and divide before adding and subtracting: $calculation.';

  @override
  String stepAddOrSubtract(String calculation) =>
      'Add and subtract from left to right: $calculation.';

  @override
  String stepAddToBothSides(String amount) => 'Add $amount to both sides.';

  @override
  String stepSubtractFromBothSides(String amount) =>
      'Subtract $amount from both sides.';

  @override
  String stepDivideBothSides(String divisor) =>
      'Divide both sides by $divisor.';

  @override
  String stepCheck(String solution, String calculation) =>
      'Check: when $solution, $calculation ✓';

  @override
  String describeOrderOfOperations(Difficulty difficulty) =>
      switch (difficulty) {
        Difficulty.easy =>
          'Two operations where × or ÷ comes first (3 + 4 × 2).',
        Difficulty.medium =>
          'Three operations with one pair of brackets ((3 + 4) × 2 − 5).',
        Difficulty.hard =>
          'Five or six operations with nested brackets, squares and cubes.',
      };

  @override
  String describeLinearEquations(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Solve x + a = b and x − a = b.',
        Difficulty.medium => 'Solve two-step equations such as 3x + 5 = 20.',
        Difficulty.hard =>
          'Solve equations with x on both sides, such as 5x + 3 = 2x + 12.',
      };

  @override
  String describeDecimals(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy =>
          'Add or subtract numbers with 1 decimal place, carrying or '
              'exchanging (3.4 + 2.7).',
        Difficulty.medium =>
          'Multiply or divide by 10, 100 or 1,000, and add or subtract '
              'numbers with 1 and 2 decimal places (4.5 + 2.37).',
        Difficulty.hard =>
          'Multiply a decimal by a whole number or a decimal (0.3 × 0.4), '
              'and divide a decimal by a whole number (7.2 ÷ 4).',
      };

  /// The things of each ratio story: the first and second things, all of
  /// them, and short names for the first and second things.
  static const List<(String, String, String, String, String)> _ratioStories = [
    ('red counters', 'blue counters', 'counters', 'red', 'blue'),
    ('boys', 'girls', 'children', 'boys', 'girls'),
    ('apples', 'pears', 'pieces of fruit', 'apples', 'pears'),
    ('cars', 'vans', 'vehicles', 'cars', 'vans'),
    ('adults', 'children', 'people', 'adults', 'children'),
  ];

  static (String, String, String, String, String) _ratioStory(int story) =>
      _ratioStories[story % _ratioStories.length];

  static String _names(List<String> names) => names.length <= 2
      ? names.join(' and ')
      : '${names.take(names.length - 1).join(', ')} and ${names.last}';

  @override
  String promptSimplifyRatio(String ratio) =>
      'Write $ratio in its simplest form.';

  @override
  String promptForEvery(
    int story,
    String first,
    String second,
    String known, {
    required bool knowFirst,
  }) {
    final (a, b, _, _, _) = _ratioStory(story);
    final (knownThings, askedThings) = knowFirst ? (a, b) : (b, a);
    return 'There are $first $a for every $second $b. There are $known '
        '$knownThings. How many $askedThings are there?';
  }

  @override
  String promptShareTotal(
    List<String> names,
    String ratio,
    String total,
    String asked,
  ) =>
      '${_names(names)} share $total in the ratio $ratio. '
      'How much does $asked get?';

  @override
  String promptShareFromPart(
    List<String> names,
    String ratio,
    String knownName,
    String known,
    String? asked,
  ) =>
      '${_names(names)} share some money in the ratio $ratio. '
      '$knownName gets $known. '
      '${asked == null ? 'How much money do they share altogether?' : 'How much does $asked get?'}';

  @override
  String promptShareDifference(
    List<String> names,
    String ratio,
    String more,
    String less,
    String difference,
    String asked,
  ) =>
      '${_names(names)} share some money in the ratio $ratio. '
      '$more gets $difference more than $less. How much does $asked get?';

  @override
  String promptRatioToFraction(int story, String ratio, {required bool first}) {
    final (a, b, all, shortA, shortB) = _ratioStory(story);
    return 'The ratio of $a to $b is $ratio. '
        'What fraction of the $all are ${first ? shortA : shortB}?';
  }

  @override
  String stepDivideRatioByHcf(String hcf) => 'Divide both parts by $hcf.';

  @override
  String stepScaleFactor() =>
      'Divide to find how many times bigger the numbers are.';

  @override
  String stepScaleOtherPart() =>
      'Multiply the other part of the ratio by the same number.';

  @override
  String stepThereAre(int story, String count, {required bool first}) {
    final (a, b, _, _, _) = _ratioStory(story);
    return 'So there are $count ${first ? a : b}.';
  }

  @override
  String stepAddRatioParts() =>
      'Add the parts to find the total number of parts.';

  @override
  String stepOnePart() => 'Divide by the number of parts to find one part.';

  @override
  String stepOnePartFrom(String name, int parts, String amount) =>
      "$name's ${_parts(parts)} ${parts == 1 ? 'is' : 'are'} worth "
      '$amount, so divide to find one part.';

  /// [count] parts, for example `1 part` or `3 parts`.
  String _parts(int count) =>
      '${formatInteger(count)} ${count == 1 ? 'part' : 'parts'}';

  @override
  String stepDifferenceInParts(String more, String less) =>
      'Find how many more parts $more gets than $less.';

  @override
  String stepOnePartFromDifference(int parts, String amount) =>
      'The difference of ${_parts(parts)} is worth $amount, '
      'so divide to find one part.';

  @override
  String stepPartsOf(String name, int parts) =>
      '$name gets ${_parts(parts)}, so multiply one part by '
      '${formatInteger(parts)}.';

  @override
  String stepTotalParts() => 'Multiply one part by the total number of parts.';

  @override
  String stepGets(String name, String amount) => 'So $name gets $amount.';

  @override
  String stepSharedAltogether(String amount) =>
      'So they share $amount altogether.';

  @override
  String stepRatioFraction(
    int story,
    String part,
    String total,
    String fraction, {
    required bool first,
  }) {
    final (a, b, _, _, _) = _ratioStory(story);
    return 'The ${first ? a : b} are $part of the $total parts, '
        'so the fraction is $fraction.';
  }

  @override
  String promptRectangle(String length, String? width, {required bool area}) {
    final what = area ? 'area' : 'perimeter';
    return width == null
        ? 'A square has sides of $length. What is its $what?'
        : 'A rectangle is $length long and $width wide. What is its $what?';
  }

  @override
  String promptMissingSide(
    String given,
    String width, {
    required bool fromArea,
  }) =>
      'A rectangle has ${fromArea ? 'an area' : 'a perimeter'} of $given '
      'and is $width wide. How long is it?';

  @override
  String promptTriangleArea(String base, String height) =>
      'A triangle has a base of $base and a perpendicular height of '
      '$height. What is its area?';

  @override
  String promptLShape(
    String length,
    String width,
    String cutLength,
    String cutWidth, {
    required bool area,
  }) =>
      'A rectangle $length long and $width wide has a corner cut out, '
      '$cutLength along its length and $cutWidth along its width. What is '
      'the ${area ? 'area' : 'perimeter'} of the shape that is left?';

  @override
  String promptParallelogramArea(String base, String slant, String height) =>
      'A parallelogram has a base of $base, slanted sides of $slant and a '
      'perpendicular height of $height. What is its area?';

  @override
  String promptTrapeziumArea(String a, String b, String height) =>
      'A trapezium has parallel sides of $a and $b and a perpendicular '
      'height of $height. What is its area?';

  @override
  String stepRectangleArea() =>
      'The area of a rectangle is its length × its width.';

  @override
  String stepSquareArea() =>
      'All four sides of a square are the same, so its area is side × side.';

  @override
  String stepAddFourSides() => 'The perimeter is the total of all four sides.';

  @override
  String stepLengthFromArea() =>
      'Length × width = area, so the length is the area ÷ the width.';

  @override
  String stepHalfPerimeter() =>
      'Half the perimeter is one length and one width.';

  @override
  String stepTakeAwayWidth() => 'Take away the width to find the length.';

  @override
  String stepBaseTimesHeight() =>
      'Multiply the base by the perpendicular height.';

  @override
  String stepHalveTriangle() =>
      'A triangle is half of a rectangle with the same base and height, '
      'so halve it.';

  @override
  String stepWholeRectangle() => 'Find the area of the whole rectangle first.';

  @override
  String stepCutOutArea() => 'Find the area of the rectangle cut out.';

  @override
  String stepTakeAwayCutOut() =>
      'Take the cut-out away from the whole rectangle.';

  @override
  String stepLShapePerimeter() =>
      'Cutting out a corner moves two sides inwards but does not change '
      'their total length, so the perimeter is the same as the whole '
      "rectangle's.";

  @override
  String stepParallelogramArea() =>
      'The area of a parallelogram is base × perpendicular height. The '
      'slanted side is not used.';

  @override
  String stepAddParallelSides() => 'Add the parallel sides.';

  @override
  String stepTimesHeight() => 'Multiply by the perpendicular height.';

  @override
  String stepHalve() => 'Halve the result.';

  @override
  String stepAreaIs(String value) => 'So the area is $value.';

  @override
  String promptRadiusOrDiameter(String given, {required bool givenRadius}) =>
      'A circle has a ${givenRadius ? 'radius' : 'diameter'} of $given. What is its ${givenRadius ? 'diameter' : 'radius'}?';

  @override
  String promptCircumference(String given, {required bool givenRadius}) =>
      'A circle has a ${givenRadius ? 'radius' : 'diameter'} of $given. What is its circumference? Give your answer to 1 decimal place.';

  @override
  String promptCircleArea(String given, {required bool givenRadius}) =>
      'A circle has a ${givenRadius ? 'radius' : 'diameter'} of $given. What is its area? Give your answer to 1 decimal place.';

  @override
  String promptFromCircumference(String circumference,
          {required bool askRadius}) =>
      'A circle has a circumference of $circumference. What is its ${askRadius ? 'radius' : 'diameter'}? Give your answer to 1 decimal place.';

  @override
  String promptSemicircle(String diameter, {required bool area}) =>
      'A semicircle has a diameter of $diameter. What is its ${area ? 'area' : 'perimeter'}? Give your answer to 1 decimal place.';

  @override
  String unroundedValue(String digits) => '$digits…';

  @override
  String stepDiameterFromRadius() => 'The diameter is twice the radius.';

  @override
  String stepRadiusFromDiameter() => 'The radius is half the diameter.';

  @override
  String stepCircumferenceFormula() => 'The circumference is π × the diameter.';

  @override
  String stepCircleAreaFormula() =>
      'The area of a circle is π × the radius × the radius (πr²).';

  @override
  String stepSquareRadius() => 'Square the radius.';

  @override
  String stepTimesPi() =>
      'Multiply by π, which is 3.14159… (use the π button on a calculator).';

  @override
  String stepDiameterFromCircumference() =>
      'The circumference is π × the diameter, so the diameter is the circumference ÷ π (π is 3.14159…).';

  @override
  String stepSemicircleHalf() =>
      'A semicircle is half a circle, so halve the area of the whole circle.';

  @override
  String stepCurvedEdge() =>
      'The curved edge is half the circumference: π × the diameter ÷ 2 (π is 3.14159…).';

  @override
  String stepAddStraightEdge() =>
      'Add the straight edge, which is the diameter.';

  @override
  String stepRoundToOneDecimalPlace() =>
      'Round to 1 decimal place: look at the second decimal place, and round up if it is 5 or more.';

  @override
  String stepCircumferenceIs(String value) => 'So the circumference is $value.';

  @override
  String stepDiameterIs(String value) => 'So the diameter is $value.';

  @override
  String stepRadiusIs(String value) => 'So the radius is $value.';

  @override
  String describeCircles(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy =>
          'The diameter from the radius, or the radius from the diameter.',
        Difficulty.medium =>
          'The circumference from the radius or diameter, to 1 decimal place.',
        Difficulty.hard => 'The area of a circle, the radius or diameter from '
            'the circumference, and the area or perimeter of a semicircle.',
      };

  @override
  String promptAverage(String kind, List<String> numbers) =>
      'Find the $kind of these numbers: ${numbers.join(', ')}.';

  @override
  String promptMissingFromMean(int count, String mean, List<String> known) =>
      'The mean of $count numbers is $mean. ${_countWord(count - 1)} of them are ${formatList(known)}. What is the ${_ordinalWord(count)} number?';

  @override
  String promptNewMean(int count, String mean, String added) =>
      'The mean of $count numbers is $mean. A ${_ordinalWord(count + 1)} number, $added, is added to the list. What is the new mean?';

  @override
  String promptFrequencyMean(List<(int pupils, int score)> results) =>
      'In a quiz, ${formatList([
            for (final (pupils, score) in results)
              '${formatInteger(pupils)} ${pupils == 1 ? 'pupil' : 'pupils'} scored ${formatInteger(score)}'
          ])}. What was the mean score?';

  @override
  String stepModeMeaning() => 'The mode is the number that appears most often.';

  @override
  String stepAppears(String number, int times) =>
      '$number appears $times times, more than any other number.';

  @override
  String stepRangeMeaning() =>
      'The range is the largest number take away the smallest number.';

  @override
  String stepPutInOrder(List<String> numbers) =>
      'Put the numbers in order: ${numbers.join(', ')}.';

  @override
  String stepMiddleNumber(String number) =>
      'The median is the middle number, $number.';

  @override
  String stepTwoMiddleNumbers(String a, String b) =>
      'There are two middle numbers, $a and $b, so find the number halfway between them.';

  @override
  String stepAddTheNumbers() => 'Add the numbers.';

  @override
  String stepDivideByHowMany(int count) =>
      'There are $count numbers, so divide the total by $count.';

  @override
  String stepAverageIs(String kind, String value) => 'So the $kind is $value.';

  @override
  String stepTotalFromMean(int count) =>
      'The mean is the total ÷ $count, so the total of the $count numbers is the mean × $count.';

  @override
  String stepAddKnownNumbers() => 'Add the numbers you know.';

  @override
  String stepAddNewNumber() => 'Add the new number to the total.';

  @override
  String stepDivideByNewCount(int count) =>
      'There are now $count numbers, so divide the new total by $count.';

  @override
  String stepNewMeanIs(String value) => 'So the new mean is $value.';

  @override
  String stepMultiplyScores() =>
      'Multiply each score by how many pupils got it, then add to find the total score.';

  @override
  String stepAddPupils() => 'Add to find how many pupils there are.';

  @override
  String stepDivideByPupils() =>
      'Divide the total score by the number of pupils.';

  @override
  String stepMeanScoreIs(String value) => 'So the mean score is $value.';

  @override
  String describeStatistics(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy =>
          'The mode or range of up to 7 numbers, or the median of 5.',
        Difficulty.medium =>
          'The mean of 4 to 6 numbers, or the median of an even count.',
        Difficulty.hard => 'A missing number from the mean, the new mean when '
            'a number is added, and the mean from frequencies.',
      };

  /// [n] from 4 to 7 as an ordinal in words.
  static String _ordinalWord(int n) =>
      const {4: 'fourth', 5: 'fifth', 6: 'sixth', 7: 'seventh'}[n] ?? '${n}th';

  @override
  String formatRoot(String number, int degree) =>
      '${degree == 3 ? '∛' : '√'}$number';

  @override
  String promptIndexLaw(String expression, String base) =>
      '$expression = $base to the power of what?';

  @override
  String promptMissingPower(String base, String number) =>
      '$base to what power is $number?';

  @override
  String stepPowerMeans(String base, int exponent) =>
      'The power, $exponent, says how many ${base}s to multiply together.';

  @override
  String stepPowerDown(String base) =>
      'When the power goes down by 1, divide by $base.';

  @override
  String stepPowerDownAgain(String base) =>
      'Divide by $base again to get to the power 0.';

  @override
  String stepIndexLawReason(String law, String base, int first, int second) {
    final start = 'In ${formatPower(base, first)}, the number $base is used '
        '$first times';
    return switch (law) {
      'multiply' => '$start. In ${formatPower(base, second)}, it is used '
          '$second more times.',
      'divide' => '$start. Dividing by ${formatPower(base, second)} cancels '
          '$second of them.',
      _ => '$start. The power $second outside the brackets repeats that '
          '$second times.',
    };
  }

  @override
  String stepPowerOfZero() =>
      'Any number to the power 0 is 1 (except 0 itself).';

  @override
  String stepPowerOfOne() => 'Any number to the power 1 is the number itself.';

  @override
  String stepRootMeans(String number, int degree) => degree == 3
      ? 'The cube root of $number is the number that gives $number when you multiply three of it together.'
      : 'The square root of $number is the number that gives $number when multiplied by itself.';

  @override
  String stepPowersAndRootsFirst() => 'Work out the powers and roots first.';

  @override
  String stepThenMultiply() => 'Then multiply, before adding or subtracting.';

  @override
  String stepIndexLaw(String law) => switch (law) {
        'multiply' => 'To multiply powers of the same number, add the powers.',
        'divide' => 'To divide powers of the same number, subtract the powers.',
        _ => 'For a power of a power, multiply the powers.',
      };

  @override
  String stepMultiplyUntil(String base, String number) =>
      'Keep multiplying by $base until you reach $number, and count how many ${base}s you used.';

  @override
  String stepPowerIs(String power) => 'So the power is $power.';

  @override
  String promptHighestCommonFactor(List<String> numbers) =>
      'What is the highest common factor of ${formatList(numbers)}?';

  @override
  String promptLowestCommonMultiple(List<String> numbers) =>
      'What is the lowest common multiple of ${formatList(numbers)}?';

  @override
  String promptNextPrime(String number) =>
      'What is the smallest prime number greater than $number?';

  @override
  String promptFactorCount(String number) =>
      'How many factors does $number have?';

  @override
  String promptPrimeFactorsHcf(String a, String b) =>
      'A = $a and B = $b. What is the highest common factor of A and B?';

  @override
  String promptPrimeFactorsLcm(String a, String b) =>
      'A = $a and B = $b. What is the lowest common multiple of A and B?';

  @override
  String promptMissingFactorPower(String number, String known, String base) =>
      '$number = $known × $base to the power of what?';

  @override
  String promptFactorStory(String story, String a, String b) => switch (story) {
        'buses' => 'Bus A leaves every $a minutes and bus B leaves every $b '
            'minutes. They leave together now. After how many minutes will '
            'they next leave together?',
        'lights' => 'A red light flashes every $a seconds and a blue light '
            'flashes every $b seconds. They flash together now. After how '
            'many seconds will they next flash together?',
        'bags' => '$a apples and $b oranges are shared into identical bags, '
            'with nothing left over. What is the greatest possible number of '
            'bags?',
        _ => 'Two ribbons are $a cm and $b cm long. They are cut into pieces '
            'that are all the same length, with nothing left over. What is '
            'the greatest possible length of each piece?',
      };

  @override
  String stepFactorStory(String story, String a, String b) => switch (story) {
        'buses' => 'They leave together after a number of minutes that is a '
            'multiple of $a and of $b, so find the lowest common multiple.',
        'lights' => 'They flash together after a number of seconds that is a '
            'multiple of $a and of $b, so find the lowest common multiple.',
        'bags' => 'The number of bags must be a factor of $a and of $b, so '
            'find the highest common factor.',
        _ => 'The length of each piece must be a factor of $a and of $b, so '
            'find the highest common factor.',
      };

  @override
  String stepFactorStoryAnswer(String story, String answer) => switch (story) {
        'buses' => 'So they next leave together after $answer.',
        'lights' => 'So they next flash together after $answer.',
        'bags' => 'So the greatest possible number of bags is $answer.',
        _ => 'So the greatest possible length of each piece is $answer.',
      };

  @override
  String stepFactorsOf(String number, List<String> factors) =>
      'The factors of $number are ${formatList(factors)}.';

  @override
  String stepCommonFactors(List<String> factors) =>
      'The factors in every list are ${formatList(factors)}.';

  @override
  String stepHcfIs(String hcf) => 'So the highest common factor is $hcf.';

  @override
  String stepMultiplesOf(String number, List<String> multiples) =>
      'Count up in ${number}s: ${multiples.join(', ')}.';

  @override
  String stepFirstCommonMultiple(String multiple, List<String> numbers) =>
      '$multiple is the first of these that is also a multiple of ${formatList(numbers)}.';

  @override
  String stepLcmIs(String lcm) => 'So the lowest common multiple is $lcm.';

  @override
  String stepNotPrime(String number, String factor) =>
      '$number is not prime, because it can be divided by $factor.';

  @override
  String stepIsPrime(String number) =>
      '$number is prime: its only factors are 1 and $number.';

  @override
  String stepFactorPairs(String number, List<String> pairs) =>
      'Find the pairs that multiply to make $number: ${formatList(pairs)}.';

  @override
  String stepSquareFactorOnce(String root) =>
      '$root × $root gives only one factor, $root.';

  @override
  String stepFactorCount(String number, String count) =>
      'Count the numbers in the pairs: $number has $count factors.';

  @override
  String stepLowerPowers() =>
      'For the highest common factor, use only the primes in both numbers, each with its lower power.';

  @override
  String stepHigherPowers() =>
      'For the lowest common multiple, use every prime, each with its higher power.';

  @override
  String stepDivideByKnownFactor(String number, String known) =>
      'Divide $number by $known.';

  @override
  String describeFactorsAndPrimes(Difficulty difficulty) =>
      switch (difficulty) {
        Difficulty.easy => 'The highest common factor of two numbers up to 30, '
            'the lowest common multiple of two numbers up to 10, and the next '
            'prime number.',
        Difficulty.medium => 'The highest common factor of two numbers up to '
            '100, the lowest common multiple of two numbers up to 20, and how '
            'many factors a number has.',
        Difficulty.hard => 'Highest common factors and lowest common '
            'multiples of three numbers, from prime factors (2³ × 3) and in '
            'stories, and missing powers.',
      };

  @override
  String formatLinearExpression(
      int coefficient, int constant, String variable) {
    if (coefficient < 0 && constant > 0) {
      return '${formatInteger(constant)} $minusSign ${formatTerm(-coefficient, variable)}';
    }
    final term = formatTerm(coefficient, variable);
    if (constant == 0) return term;
    return '$term ${constant < 0 ? minusSign : '+'} ${formatInteger(constant.abs())}';
  }

  @override
  String formatOrdinal(int number) =>
      '${formatInteger(number)}${ordinalSuffix(number)}';

  @override
  String promptNextTerm(List<String> terms) =>
      'What is the next number in this sequence? ${terms.join(', ')}, …';

  @override
  String promptMissingTerm(List<String> terms) =>
      'What is the missing number in this sequence? ${terms.join(', ')}';

  @override
  String promptTermFromRule(String rule, String position) =>
      'The nth term of a sequence is $rule. What is the $position term?';

  @override
  String promptNthTerm(List<String> terms) =>
      'What is the nth term of this sequence? ${terms.join(', ')}, …';

  @override
  String promptTermAt(List<String> terms, String position) =>
      'What is the $position term of this sequence? ${terms.join(', ')}, …';

  @override
  String promptWhichTerm(String rule, String term) =>
      'The nth term of a sequence is $rule. Which term is $term?';

  @override
  String stepSequenceChange(String change, String amount) => switch (change) {
        'add' => 'Each number is $amount more than the one before.',
        'subtract' => 'Each number is $amount less than the one before.',
        'divide' => 'Each number is the one before divided by $amount.',
        _ => 'Each number is $amount times the one before.',
      };

  @override
  String stepNextTerm(String change, String number, String amount) =>
      switch (change) {
        'add' => 'Add $amount to $number, the number before.',
        'subtract' => 'Subtract $amount from $number, the number before.',
        'divide' => 'Divide $number, the number before, by $amount.',
        _ => 'Multiply $number, the number before, by $amount.',
      };

  @override
  String stepTermIs(String term) => 'So the number is $term.';

  @override
  String stepReplaceN(String position) =>
      'Replace n with $position. Remember that a number next to n means multiply.';

  @override
  String stepMultiplyBeforeAdding() => 'Multiply first, then add or subtract.';

  @override
  String stepTermAtIs(String position, String term) =>
      'So the $position term is $term.';

  @override
  String stepRuleStart(String change, String term) => change == 'add'
      ? 'The step is the same each time, so the rule has $term in it.'
      : 'The step is the same each time and goes down, so the rule takes away '
          '$term.';

  @override
  String stepRuleBeforeFirst(String first, String amount) =>
      'The number before $first would be $amount more. The rule starts from '
      'that number.';

  @override
  String stepRuleConstant(String term, String value, String first) =>
      'When n = 1, $term is $value. The first number is $first, so find the '
      'difference: this is the number to add.';

  @override
  String stepNthTermIs(String rule) => 'So the nth term is $rule.';

  @override
  String stepRepeatStep(
          String change, String amount, String times, String position) =>
      'The $position number is $times steps after the first, and each step '
      '${change == 'add' ? 'adds' : 'subtracts'} $amount.';

  @override
  String stepFromFirstTerm(String change, String amount, String first) =>
      change == 'add'
          ? 'Add this to the first number, $first.'
          : 'Subtract this from the first number, $first.';

  @override
  String stepRuleEqualsTerm(String term) =>
      'Find the n that makes the rule equal to $term.';

  @override
  String stepWhichTermIs(String term, String position) =>
      'So $term is the $position term.';

  @override
  String describeSequences(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'The next or a missing number in a sequence that '
            'adds or subtracts up to 10 each time.',
        Difficulty.medium => 'Bigger steps, sequences that multiply or '
            'divide, and a term from the nth term rule (3n + 2).',
        Difficulty.hard => 'Finding the nth term rule, the 20th or 50th '
            'term, and which term a number is.',
      };

  @override
  String formatQuadraticExpression(int a, int b, int c, String variable) {
    final parts = StringBuffer(formatTerm(a, formatPower(variable, 2)));
    for (final (value, text) in [
      (b, b == 0 ? '' : formatTerm(b.abs(), variable)),
      (c, formatInteger(c.abs())),
    ]) {
      if (value != 0) parts.write(' ${value < 0 ? minusSign : '+'} $text');
    }
    return '$parts';
  }

  @override
  String formatProduct(
    List<(int coefficient, int constant)> brackets, {
    int factor = 1,
    bool timesVariable = false,
    String variable = 'x',
    bool writtenOut = false,
  }) {
    final front = timesVariable
        ? formatTerm(factor, variable)
        : switch (factor) {
            1 => '',
            -1 => minusSign,
            _ => formatInteger(factor),
          };
    final shown = [
      for (final (a, b) in brackets)
        '(${formatLinearExpression(a, b, variable)})',
    ];
    if (!writtenOut && brackets.length == 2 && brackets[0] == brackets[1]) {
      return '$front${formatPower(shown[0], 2)}';
    }
    return '$front${shown.join()}';
  }

  @override
  String formatSolutions(List<String> solutions) => solutions.join(' or ');

  @override
  String promptExpand(String expression, {required bool simplify}) =>
      simplify ? 'Expand and simplify $expression.' : 'Expand $expression.';

  @override
  String promptFactorise(String expression, {required bool fully}) =>
      fully ? 'Factorise fully $expression.' : 'Factorise $expression.';

  @override
  String promptSolveRounded(String equation, int decimalPlaces) =>
      'Solve $equation. Give your answers to $decimalPlaces decimal places.';

  @override
  String stepMultiplyBracket(String outside) =>
      'Multiply everything inside the bracket by $outside.';

  @override
  String stepMultiplySecondPart() =>
      'Do the same with the second part, and keep its sign.';

  @override
  String stepExpandBracket(String position, String outside) =>
      'Expand the $position bracket: multiply everything inside it by $outside.';

  @override
  String stepSquareBracket() =>
      'Squaring a bracket means multiplying it by itself.';

  @override
  String stepMultiplyParts(String parts) => switch (parts) {
        'first' => 'Multiply the first parts of the two brackets.',
        'outside' => 'Multiply the two outside parts.',
        'inside' => 'Multiply the two inside parts.',
        _ => 'Multiply the last parts of the two brackets.',
      };

  @override
  String stepCollectTerms(String variable) => 'Collect the $variable parts.';

  @override
  String stepCollectNumbers() => 'Collect the numbers.';

  @override
  String stepExpressionIs(String expression) => 'So the answer is $expression.';

  @override
  String stepCommonNumber(String factor, String a, String b) =>
      'The biggest number that goes into both $a and $b is $factor.';

  @override
  String stepCommonVariable(String variable) =>
      'Both parts have $variable in them, so $variable goes outside the bracket.';

  @override
  String stepDivideParts(String outside) =>
      'Write $outside outside the bracket. Divide each part by $outside to find what goes inside.';

  @override
  String stepDivideSecondPart() => 'Do the same with the second part.';

  @override
  String stepFindTwoNumbers(String product, String sum) =>
      'Find two numbers that multiply to make $product and add to make $sum.';

  @override
  String stepTwoNumbersAre(String first, String second) =>
      'They are $first and $second.';

  @override
  String stepSameNumberTwice(String number) => 'They are both $number.';

  @override
  String stepDifferenceOfSquares(String first, String second) =>
      'This is one square take away another: the square of $first and the square of $second.';

  @override
  String stepPlusAndMinus() =>
      'So one bracket has a plus and the other has a minus.';

  @override
  String stepMultiplyEnds() =>
      'Multiply the number in front of the squared part by the number on its own.';

  @override
  String stepSplitMiddle(String middle) =>
      'Use them to split $middle into two parts.';

  @override
  String stepFactorisePairs() =>
      'Factorise the first two parts, then the last two. The bracket is the same both times.';

  @override
  String stepWriteBrackets(String brackets) =>
      'Write it with brackets: $brackets.';

  @override
  String stepSquareRootBothSides() =>
      'Take the square root of both sides. A negative number squared is positive too, so there are two answers.';

  @override
  String stepProductIsZero() =>
      'Two things multiply to make 0, so one of them must be 0.';

  @override
  String stepPartIsZero(String equation, String solution) =>
      'If $equation, then $solution.';

  @override
  String stepVariableIsZero(String variable, String solution) =>
      'The $variable outside the bracket can be 0, so one answer is $solution.';

  @override
  String stepMakeOneSideZero() =>
      'Move everything to one side, so the other side is 0.';

  @override
  String stepQuadraticFormula(String a, String b, String c) =>
      'Use the quadratic formula x = (${minusSign}b ± √(b² $minusSign 4ac)) ÷ 2a, with a = $a, b = $b and c = $c.';

  @override
  String stepDiscriminant() =>
      'Work out the part under the square root, b² $minusSign 4ac.';

  @override
  String stepFormulaRoot(String sign) => 'Use the $sign sign.';

  @override
  String stepSolutionsAre(String solutions, {bool rounded = false}) =>
      rounded ? 'Round the answers: $solutions.' : 'So $solutions.';

  @override
  String describeExpandingBrackets(Difficulty difficulty) =>
      switch (difficulty) {
        Difficulty.easy => 'One bracket with a number outside (3(2x + 5)).',
        Difficulty.medium =>
          'One bracket with an x outside (2x(3x − 4)), and two brackets to expand and simplify.',
        Difficulty.hard =>
          'Two brackets multiplied ((x + 2)(x − 3)), a bracket squared, and brackets with a number in front of x.',
      };

  @override
  String describeFactorising(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Taking out a number (6x + 15).',
        Difficulty.medium =>
          'Taking out an x as well (12x² + 18x), and quadratics with only plus signs (x² + 5x + 6).',
        Difficulty.hard =>
          'Quadratics with minus signs, the difference of two squares, and quadratics with a number in front of x².',
      };

  @override
  String describeQuadraticEquations(Difficulty difficulty) =>
      switch (difficulty) {
        Difficulty.easy =>
          'Square roots (x² = 49) and equations already in brackets.',
        Difficulty.medium =>
          'Factorising to solve x² + 5x + 6 = 0 and x² − 4x = 0.',
        Difficulty.hard =>
          'A number in front of x², equations to rearrange first, and the quadratic formula to 2 decimal places.',
      };

  @override
  String describePowersAndRoots(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Squares up to 12², cubes up to 5³ and square '
            'roots up to √144.',
        Difficulty.medium => 'Higher powers (2⁵), cube roots (∛64), and '
            'adding or subtracting powers and roots (3² + √16).',
        Difficulty.hard => 'The index laws (2³ × 2⁴), missing powers, powers '
            'of 0 and 1, and order of operations with powers and roots.',
      };

  @override
  String stepPerimeterIs(String value) => 'So the perimeter is $value.';

  @override
  String stepLengthIs(String value) => 'So the rectangle is $value long.';

  static const Map<int, String> _polygonNames = {
    3: 'triangle',
    4: 'quadrilateral',
    5: 'pentagon',
    6: 'hexagon',
    7: 'heptagon',
    8: 'octagon',
    9: 'nonagon',
    10: 'decagon',
    12: 'dodecagon',
  };

  /// "an" before a vowel sound, including "8-", "11-" and "18-sided".
  static String _withArticle(String noun) =>
      '${RegExp(r'^([aeiou]|8|1[18]\b|1[18]-)').hasMatch(noun) ? 'an' : 'a'} '
      '$noun';

  @override
  String regularPolygon(int sides) => switch (sides) {
        3 => 'an equilateral triangle',
        4 => 'a square',
        _ => 'a regular ${_polygonNames[sides] ?? '$sides-sided shape'}',
      };

  @override
  String polygon(int sides) =>
      _withArticle(_polygonNames[sides] ?? '$sides-sided shape');

  /// "a and b", or "a, b and c": two or more items.
  static String _list(List<String> items) =>
      '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';

  @override
  String promptMissingAngle(String place, List<String> known) {
    final count = known.length + 1;
    final given = known.length == 1
        ? 'One of them is ${known.single}.'
        : '${known.length == 2 ? 'Two' : 'Three'} of them are '
            '${_list(known)}.';
    return switch (place) {
      'right' => 'A right angle is split into two angles. One of them is '
          '${known.single}. What is the other angle?',
      'point' => '${_countWord(count)} angles meet at a point. $given '
          'What is the other angle?',
      _ => '${_countWord(count)} angles make a straight line. $given '
          'What is the other angle?',
    };
  }

  static String _countWord(int n) =>
      const {2: 'Two', 3: 'Three', 4: 'Four', 5: 'Five'}[n] ?? '$n';

  @override
  String promptTriangleThirdAngle(String a, String b) =>
      'Two angles of a triangle are $a and $b. What is the third angle?';

  @override
  String promptQuadrilateralFourthAngle(List<String> known) =>
      'Three angles of a quadrilateral are ${_list(known)}. What is the '
      'fourth angle?';

  @override
  String promptIsoscelesAngle(String angle, {required bool apex}) => apex
      ? 'In an isosceles triangle, the angle between the two equal sides '
          'is $angle. What is each of the other two angles?'
      : 'In an isosceles triangle, the two equal angles are $angle each. '
          'What is the third angle?';

  @override
  String promptCrossingLines(String angle, {required bool opposite}) =>
      'Two straight lines cross. One of the angles is $angle. What is the '
      '${opposite ? 'angle vertically opposite it' : 'angle next to it on '
          'the same straight line'}?';

  static String _relationName(String relation) =>
      relation == 'co_interior' ? 'co-interior' : relation;

  @override
  String promptParallelLines(String angle, String relation) =>
      'A straight line crosses two parallel lines. One of the angles is '
      '$angle. What is its ${_relationName(relation)} angle?';

  @override
  String promptPolygonAngle(String polygon, {required bool exterior}) =>
      'What is each ${exterior ? 'exterior' : 'interior'} angle of '
      '$polygon?';

  @override
  String promptPolygonAngleSum(String polygon) =>
      'What do the interior angles of $polygon add up to?';

  @override
  String stepAngleFact(String place, String total) => switch (place) {
        'point' => 'Angles around a point add up to $total.',
        'right' => 'A right angle is $total.',
        'triangle' => 'The angles in a triangle add up to $total.',
        'quadrilateral' => 'The angles in a quadrilateral add up to $total.',
        _ => 'Angles on a straight line add up to $total.',
      };

  @override
  String stepAddKnownAngles() => 'Add the angles you know.';

  @override
  String stepTakeFromTotal(String total) => 'Take that away from $total.';

  @override
  String stepIsoscelesEqualAngles() =>
      'The angles in a triangle add up to 180°, and in an isosceles '
      'triangle the other two angles are equal.';

  @override
  String stepShareBetweenTwo() =>
      'Share what is left equally between the two equal angles.';

  @override
  String stepTwoEqualAngles() =>
      'Add the two equal angles, then take them away from 180°.';

  @override
  String stepVerticallyOpposite() => 'Vertically opposite angles are equal.';

  @override
  String stepParallelRule(String relation) => relation == 'co_interior'
      ? 'Co-interior angles add up to 180°.'
      : '${relation == 'alternate' ? 'Alternate' : 'Corresponding'} angles '
          'are equal.';

  @override
  String stepExteriorAnglesSum() =>
      'The exterior angles of any polygon add up to 360°, and in a regular '
      'polygon they are all equal.';

  @override
  String stepInteriorFromExterior() =>
      'Each interior angle and its exterior angle make a straight line, '
      'so they add up to 180°.';

  @override
  String stepPolygonTriangles(int sides, int triangles) => triangles == 1
      ? 'A triangle is a single triangle, and its angles add up to 180°.'
      : 'A shape with ${formatInteger(sides)} sides splits into '
          '${formatInteger(triangles)} triangles, and the angles in each '
          'triangle add up to 180°.';

  @override
  String stepAngleIs(String value) => 'So the angle is $value.';

  @override
  String stepEachAngleIs(String value) =>
      'So each of the other two angles is $value.';

  @override
  String stepAnglesAddUpTo(String value) =>
      'So the interior angles add up to $value.';

  @override
  String describeAngles(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'The missing angle on a straight line, around a '
            'point or in a right angle.',
        Difficulty.medium => 'Angles in triangles (including isosceles) '
            'and quadrilaterals, and where two lines cross.',
        Difficulty.hard => 'Angles with parallel lines, the angles of '
            'regular polygons and the sum of interior angles.',
      };

  @override
  String describeAreaAndPerimeter(Difficulty difficulty) =>
      switch (difficulty) {
        Difficulty.easy =>
          'The area or perimeter of a rectangle or square with sides up to '
              '12.',
        Difficulty.medium =>
          'A missing side from the area or perimeter, and the area of a '
              'triangle.',
        Difficulty.hard =>
          'The area or perimeter of an L-shape, and the area of a '
              'parallelogram or trapezium.',
      };

  @override
  String describeRatio(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy =>
          'Simplify a ratio (12:18 = 2:3) and scale a "for every" ratio up.',
        Difficulty.medium =>
          'Share an amount in a ratio (£40 in the ratio 3:5), and find the '
              'total or another share from one share.',
        Difficulty.hard =>
          'Share in a three-part ratio, share from a difference, and write '
              'a ratio as a fraction (3:5 → 3/8).',
      };

  @override
  String describeNegativeNumbers(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy =>
          'Add or subtract across zero with numbers from −10 to 10, '
              'including temperature changes (−3 + 5).',
        Difficulty.medium =>
          'Add and subtract negative numbers from −20 to 20, including '
              'subtracting a negative (4 − (−6)).',
        Difficulty.hard =>
          'Multiply and divide with negative numbers up to 12 × 12 '
              '(−6 × 4, −24 ÷ (−3)).',
      };

  static const Map<String, ItemNoun> _itemNouns = {
    'apple': ItemNoun('apple', 'apples'),
    'banana': ItemNoun('banana', 'bananas'),
    'pencil': ItemNoun('pencil', 'pencils'),
    'notebook': ItemNoun('notebook', 'notebooks'),
    'sticker': ItemNoun('sticker', 'stickers'),
    'marble': ItemNoun('marble', 'marbles'),
    'shell': ItemNoun('shell', 'shells'),
    'card': ItemNoun('card', 'cards'),
    'sweet': ItemNoun('sweet', 'sweets'),
    'balloon': ItemNoun('balloon', 'balloons'),
    'cupcake': ItemNoun('cupcake', 'cupcakes'),
    'book': ItemNoun('book', 'books'),
    'comic': ItemNoun('comic', 'comics'),
    'badge': ItemNoun('badge', 'badges'),
    'toy_car': ItemNoun('toy car', 'toy cars'),
  };

  @override
  ItemNoun itemNoun(String key) =>
      _itemNouns[key] ??
      (throw ArgumentError.value(key, 'key', 'unknown item'));

  @override
  String countOf(int count, ItemNoun noun) =>
      '${formatInteger(count)} ${count == 1 ? noun.singular : noun.plural}';

  @override
  String formatNote(int majorUnits, String currency) {
    final (major, _) = currencySymbols[currency] ?? ('$currency ', '');
    return '$major${formatInteger(majorUnits)}';
  }

  @override
  String promptGetsMore(
          String name, int a, ItemNoun item, String giver, int b) =>
      '$name has ${countOf(a, item)}. $giver gives $name ${formatInteger(b)} '
      'more. How many ${item.plural} does $name have now?';

  @override
  String promptGivesAway(
          String name, int a, ItemNoun item, String receiver, int b) =>
      '$name has ${countOf(a, item)} and gives ${formatInteger(b)} to '
      '$receiver. How many ${item.plural} does $name have left?';

  @override
  String promptAltogether(
          String name, int a, ItemNoun item, String other, int b) =>
      '$name has ${countOf(a, item)} and $other has ${countOf(b, item)}. '
      'How many ${item.plural} do they have altogether?';

  @override
  String promptHowManyMore(
          String name, int a, ItemNoun item, String other, int b) =>
      '$name has ${countOf(a, item)} and $other has ${countOf(b, item)}. '
      'How many more ${item.plural} does $name have than $other?';

  @override
  String promptPacksGiveAway(String name, int packs, int each, ItemNoun item,
          int given, String receiver) =>
      '$name buys ${formatInteger(packs)} packs of ${countOf(each, item)} '
      'and gives ${countOf(given, item)} to $receiver. '
      'How many ${item.plural} does $name have now?';

  @override
  String promptShareThenGiveAway(
          String name, int total, ItemNoun item, int people, int used) =>
      '$name shares ${countOf(total, item)} equally between '
      '${formatInteger(people)} friends. Each friend then gives '
      '${formatInteger(used)} away. How many ${item.plural} does each '
      'friend have left?';

  @override
  String promptMoreThenGiveAway(String name, int a, ItemNoun item, String giver,
          int b, int c, String receiver) =>
      '$name has ${countOf(a, item)}. $giver gives $name ${formatInteger(b)} '
      'more, then $name gives ${formatInteger(c)} to $receiver. '
      'How many ${item.plural} does $name have now?';

  @override
  String promptRowsAndLeftOver(
          String name, int rows, int each, ItemNoun item, int extra) =>
      '$name puts ${countOf(each, item)} in each of ${formatInteger(rows)} '
      'rows and has ${formatInteger(extra)} left over. '
      'How many ${item.plural} does $name have altogether?';

  @override
  String promptChange(
          String name, int count, ItemNoun item, String price, String note) =>
      '$name buys ${countOf(count, item)} at $price each and pays with a '
      '$note note. How much change does $name get?';

  @override
  String promptTwoItems(String name, int count1, ItemNoun item1, String price1,
          int count2, ItemNoun item2, String price2) =>
      '$name buys ${countOf(count1, item1)} at $price1 each and '
      '${countOf(count2, item2)} at $price2 each. '
      'How much does $name spend altogether?';

  static const List<(String, String)> _events = [
    ('A film', 'film'),
    ('A swimming lesson', 'swimming lesson'),
    ('A football match', 'football match'),
    ('A school trip', 'school trip'),
    ('A party', 'party'),
  ];

  @override
  String promptEndTime(int event, String start, String length) =>
      '${_events[event].$1} starts at $start and lasts $length. '
      'What time does it finish?';

  static const List<String> _journeys = ['train', 'bus', 'coach', 'ferry'];

  @override
  String promptTimeBetween(
          String name, int journey, String start, String end) =>
      "$name's ${_journeys[journey]} leaves at $start and arrives at $end. "
      'How long is the journey?';

  static const List<String> _activities = [
    'doing homework',
    'reading',
    'practising the piano',
    'playing football',
    'drawing',
  ];

  @override
  String promptTotalTime(String name, int activity1, String length1,
          int activity2, String length2) =>
      '$name spends $length1 ${_activities[activity1]} and $length2 '
      '${_activities[activity2]}. How long is that altogether?';

  static const List<String> _smallUnits = [
    'grams',
    'millilitres',
    'centimetres'
  ];

  @override
  String promptMeasureLeft(
      int quantity, String name, String whole, int count, String each) {
    final n = formatInteger(count);
    final story = switch (quantity) {
      0 => 'A bag holds $whole of flour. $name uses $n scoops of $each.',
      1 => 'A jug holds $whole of water. $name pours out $n glasses of $each.',
      _ => 'A ribbon is $whole long. $name cuts off $n pieces of $each.',
    };
    return '$story How much ${_stuff(quantity)} is left, in '
        '${_smallUnits[quantity]}?';
  }

  @override
  String promptMeasureTotal(
      int quantity, String name, String whole, int count, String each) {
    final n = formatInteger(count);
    final story = switch (quantity) {
      0 => '$name buys a $whole bag of flour and $n bags of $each.',
      1 => '$name has a $whole bottle of juice and $n cartons of $each.',
      _ => '$name has a $whole piece of ribbon and $n pieces of $each.',
    };
    return '$story How much ${_totalStuff(quantity)} is that altogether, in '
        '${_smallUnits[quantity]}?';
  }

  static String _totalStuff(int quantity) =>
      const ['flour', 'juice', 'ribbon'][quantity];

  static String _stuff(int quantity) =>
      const ['flour', 'water', 'ribbon'][quantity];

  @override
  String stepAddOn(String calculation) => 'Add: $calculation.';

  @override
  String stepMultiply(String calculation) => 'Multiply: $calculation.';

  @override
  String stepTakeAway(String calculation) => 'Take away: $calculation.';

  @override
  String stepFindDifference(String calculation) =>
      'Find the difference: $calculation.';

  @override
  String stepMultiplyGroups(String calculation) =>
      'Multiply to find how many in all the groups: $calculation.';

  @override
  String stepShareEqually(String calculation) =>
      'Divide to share equally: $calculation.';

  @override
  String stepFindCost(ItemNoun item, String calculation) =>
      'Find the cost of the ${item.plural}: $calculation.';

  @override
  String stepAddCosts(String calculation) => 'Add the two costs: $calculation.';

  @override
  String stepTakeFromNote(String note, String calculation) =>
      'Take the cost away from $note: $calculation.';

  @override
  String stepAddTime(String amount, String time) => 'Add $amount: $time.';

  @override
  String stepTimeSpan(String from, String to, String length) =>
      'From $from to $to is $length.';

  @override
  String stepAddTimes(String calculation) => 'Add the times: $calculation.';

  @override
  String stepConvert(int quantity, String from, String to) =>
      'Change $from to ${_smallUnits[quantity]}: $from = $to.';

  @override
  String conclusionHas(String name, int answer, ItemNoun item) =>
      '$name has ${countOf(answer, item)}.';

  @override
  String conclusionAltogether(int answer, ItemNoun item) =>
      'They have ${countOf(answer, item)} altogether.';

  @override
  String conclusionMore(String name, int answer, ItemNoun item, String other) =>
      '$name has ${formatInteger(answer)} more '
      '${answer == 1 ? item.singular : item.plural} than $other.';

  @override
  String conclusionEach(int answer, ItemNoun item) =>
      'Each friend has ${countOf(answer, item)} left.';

  @override
  String conclusionChange(String name, String amount) =>
      '$name gets $amount change.';

  @override
  String conclusionSpend(String name, String amount) =>
      '$name spends $amount altogether.';

  @override
  String conclusionEndTime(int event, String time) =>
      'The ${_events[event].$2} finishes at $time.';

  @override
  String conclusionTimeBetween(int journey, String length) =>
      'The journey takes $length.';

  @override
  String conclusionTotalTime(String name, String length) =>
      '$name spends $length altogether.';

  @override
  String conclusionMeasureLeft(int quantity, String amount) =>
      '$amount of ${_stuff(quantity)} is left.';

  @override
  String conclusionMeasureTotal(int quantity, String amount) =>
      'That is $amount of ${_totalStuff(quantity)} altogether.';

  @override
  String describeWordProblems(
    Difficulty difficulty, {
    bool money = true,
    bool time = true,
    bool measures = true,
  }) =>
      switch (difficulty) {
        Difficulty.easy => 'One-step + or − stories with numbers up to 20.',
        Difficulty.medium =>
          'Two-step stories with numbers up to 100, including × and ÷.',
        Difficulty.hard => 'Multi-step stories about ${formatList([
                if (money) 'money (change, two items)',
                if (time) 'time (clock times, lengths of time)',
                if (measures) 'measures (g/kg, ml/l, cm/m)',
              ])}.',
      };

  // Worksheets

  @override
  String topicName(String topicId) => switch (topicId) {
        'addition' => 'Addition',
        'subtraction' => 'Subtraction',
        'multiplication' => 'Multiplication',
        'division' => 'Division',
        'times_tables' => 'Times tables',
        'fractions' => 'Fractions',
        'percentages' => 'Percentages',
        'order_of_operations' => 'Order of operations',
        'linear_equations' => 'Linear equations',
        'word_problems' => 'Word problems',
        'decimals' => 'Decimals',
        'negative_numbers' => 'Negative numbers',
        'ratio' => 'Ratio',
        'area_and_perimeter' => 'Area and perimeter',
        'angles' => 'Angles',
        'circles' => 'Circles',
        'statistics' => 'Statistics',
        'powers_and_roots' => 'Powers and roots',
        'factors_and_primes' => 'Factors and primes',
        'sequences' => 'Sequences',
        'expanding_brackets' => 'Expanding brackets',
        'factorising' => 'Factorising',
        'quadratic_equations' => 'Quadratic equations',
        _ => topicId,
      };

  @override
  String difficultyName(Difficulty difficulty) => difficulty.name;

  @override
  String worksheetTitle(List<String> topics, String difficulty) =>
      '${formatList(topics)} ($difficulty)';

  @override
  String get answerKeyHeading => 'Answer key';

  @override
  String get worksheetNameLabel => 'Name';

  @override
  String get worksheetDateLabel => 'Date';

  @override
  String answerLine(String answer) => 'Answer: $answer';

  @override
  String choiceLabel(int index) {
    if (index < 0 || index > 6) {
      throw RangeError.range(index, 0, 6, 'index');
    }
    return String.fromCharCode(0x41 + index);
  }
}
