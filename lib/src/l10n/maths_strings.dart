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

  /// The name of a place-value column: 0 is the ones, 1 the tens and so on.
  /// [plural] gives "tens" rather than "ten".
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
      '${formatInteger(quotient)} $remainderWord ${formatInteger(remainder)}';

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

  @override
  String placeName(int power, {bool plural = true}) {
    final name =
        power < _placesSingular.length ? _placesSingular[power] : '10^$power';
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
      'Work out the brackets first: $calculation.';

  @override
  String stepPower(String calculation) =>
      'Work out the power next: $calculation.';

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
          'Four to six operations with nested brackets, squares and cubes.',
      };

  @override
  String describeLinearEquations(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => 'Solve x + a = b and x − a = b.',
        Difficulty.medium => 'Solve two-step equations such as 3x + 5 = 20.',
        Difficulty.hard =>
          'Solve equations with x on both sides, such as 5x + 3 = 2x + 12.',
      };
}
