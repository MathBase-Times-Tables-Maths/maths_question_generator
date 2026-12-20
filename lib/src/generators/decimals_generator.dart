import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import '../utils/fraction.dart';
import 'expression.dart';
import 'written_methods.dart';

/// A decimal number as a scaled integer: `(34, 1)` is 3.4.
typedef _Dec = (int scaled, int places);

int _pow10(int power) {
  var v = 1;
  for (var i = 0; i < power; i++) {
    v *= 10;
  }
  return v;
}

/// [scaled] / 10^[places] as a decimal answer without trailing zeros, or
/// `null` when that is a whole number or has too many decimal places.
DecimalAnswer? _decimal(int scaled, int places) {
  var v = scaled;
  var p = places;
  while (p > 0 && v % 10 == 0) {
    v ~/= 10;
    p--;
  }
  if (p < 1 || p > maxDecimalPlaces) return null;
  return DecimalAnswer(v, p);
}

/// Adding, subtracting, multiplying and dividing decimals (spec §8, D76).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | add or subtract numbers from 1.1 to 9.9 with 1 decimal place; addition carries from the tenths, subtraction exchanges |
/// | Medium | × or ÷ by 10, 100 or 1,000; add or subtract a number with 1 decimal place and one with 2 (up to 99.99) |
/// | Hard | a decimal (1 or 2 places) × 2–9; a decimal ÷ 2–9, exact; a decimal with 1 place × 0.2–0.9 |
///
/// Answers always have at least one decimal place and never end in 0
/// (they are never whole numbers). With `allowNegatives`, about 25% of
/// medium subtractions have a negative answer.
final class DecimalsGenerator extends QuestionGenerator {
  /// Creates a decimals generator.
  const DecimalsGenerator();

  /// The percentage of medium subtractions with a negative answer when
  /// negatives are allowed.
  static const int negativePercent = 25;

  @override
  TopicKey get topic => Topic.decimals;

  /// A negative choice is offered only when the answer is negative.
  @override
  bool negativeAnswersPossible(Question question) => switch (question.answer) {
        DecimalAnswer(:final scaledValue) => scaledValue < 0,
        _ => false,
      };

  /// Answers are never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeDecimals(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    return switch (ctx.difficulty) {
      Difficulty.easy => rng.nextBool() ? _easyAdd(ctx) : _easySubtract(ctx),
      Difficulty.medium => rng.nextBool()
          ? _shift(ctx)
          : _mixedPlaces(ctx, subtract: rng.nextBool()),
      Difficulty.hard => switch (rng.nextInt(3)) {
          0 => _timesWhole(ctx),
          1 => _divideByWhole(ctx),
          _ => _timesDecimal(ctx),
        },
    };
  }

  Question _easyAdd(QuestionContext ctx) {
    final rng = ctx.rng;
    final (a, b) = ctx.retry(
      () {
        final a = rng.nextIntInRange(11, 99);
        final b = rng.nextIntInRange(11, 99);
        final tenths = a % 10 + b % 10;
        return a % 10 != 0 && b % 10 != 0 && tenths > 10 ? (a, b) : null;
      },
      what: 'a carry from the tenths',
    );
    return _addOrSubtract(ctx, (a, 1), (b, 1), subtract: false);
  }

  Question _easySubtract(QuestionContext ctx) {
    final rng = ctx.rng;
    final (a, b) = ctx.retry(
      () {
        final a = rng.nextIntInRange(21, 99);
        final b = rng.nextIntInRange(11, a - 1);
        return a % 10 != 0 && b % 10 != 0 && a % 10 < b % 10 ? (a, b) : null;
      },
      what: 'an exchange in the tenths',
    );
    return _addOrSubtract(ctx, (a, 1), (b, 1), subtract: true);
  }

  /// One number with 1 decimal place and one with 2, both below 100.
  Question _mixedPlaces(QuestionContext ctx, {required bool subtract}) {
    final rng = ctx.rng;
    final (one, two) = ctx.retry(
      () {
        final one = rng.nextIntInRange(11, 999);
        final two = rng.nextIntInRange(101, 9999);
        return one % 10 != 0 && two % 10 != 0 ? (one, two) : null;
      },
      what: 'non-zero last digits',
    );
    _Dec a = (one, 1);
    _Dec b = (two, 2);
    if (subtract ? one * 10 < two : rng.nextBool()) (a, b) = (b, a);
    if (subtract && ctx.allowNegatives && rng.nextPercent(negativePercent)) {
      (a, b) = (b, a);
    }
    return _addOrSubtract(ctx, a, b, subtract: subtract);
  }

  Question _addOrSubtract(
    QuestionContext ctx,
    _Dec a,
    _Dec b, {
    required bool subtract,
  }) {
    final places = a.$2 > b.$2 ? a.$2 : b.$2;
    final x = a.$1 * _pow10(places - a.$2);
    final y = b.$1 * _pow10(places - b.$2);
    final result = subtract ? x - y : x + y;
    final question = Expr([_term(a), subtract ? Op.minus : Op.plus, _term(b)]);

    final w = StepWriter(ctx);
    String f(int scaled) => w.strings.formatDecimal(scaled, places);
    w.add(w.strings.stepLineUpPoints());
    if (a.$2 != b.$2) {
      final (shorter, padded) = a.$2 < b.$2 ? (a, x) : (b, y);
      w.add(
        w.strings.stepPadWithZeros(
          w.strings.formatDecimal(shorter.$1, shorter.$2),
          f(padded),
          places,
        ),
      );
    }
    if (!subtract) {
      columnAddition(w, x, y, decimalPlaces: places);
    } else if (result < 0) {
      w.add(w.strings.stepSwapForNegative(f(x), f(y)));
      columnSubtraction(w, y, x, decimalPlaces: places);
    } else {
      columnSubtraction(w, x, y, decimalPlaces: places);
    }
    return _finish(
      ctx,
      w,
      question,
      DecimalAnswer(result, places),
      subtract ? 'subtract' : 'add',
      a,
      b,
    );
  }

  /// × or ÷ by 10, 100 or 1,000.
  Question _shift(QuestionContext ctx) {
    final rng = ctx.rng;
    final power = rng.nextIntInRange(1, 3);
    final multiply = rng.nextBool();
    final digits = ctx.retry(
      () {
        final n = rng.nextIntInRange(11, 9999);
        return n % 10 != 0 ? n : null;
      },
      what: 'a non-zero last digit',
    );
    // Multiplying: the answer keeps 1 or 2 decimal places. Dividing: the
    // number has 0 to 2 decimal places.
    final places =
        multiply ? power + rng.nextIntInRange(1, 2) : rng.nextIntInRange(0, 2);
    final number = (digits, places);
    final factor = _pow10(power);
    final question =
        Expr([_term(number), multiply ? Op.times : Op.divide, factor]);
    final answer = DecimalAnswer(
      digits,
      multiply ? places - power : places + power,
    );

    final w = StepWriter(ctx);
    w.add(
      w.strings.stepMoveDigits(w.n(factor), power, multiply: multiply),
    );
    return _finish(
      ctx,
      w,
      question,
      answer,
      multiply ? 'multiply' : 'divide',
      number,
      (factor, 0),
    );
  }

  /// A decimal with 1 or 2 places × 2–9.
  Question _timesWhole(QuestionContext ctx) {
    final rng = ctx.rng;
    final places = rng.nextIntInRange(1, 2);
    final (digits, factor) = ctx.retry(
      () {
        final digits = rng.nextIntInRange(11, 999);
        final factor = rng.nextIntInRange(2, 9);
        return digits % 10 != 0 && digits * factor % 10 != 0
            ? (digits, factor)
            : null;
      },
      what: 'a product that is not whole',
    );
    final a = (digits, places);
    final b = (factor, 0);
    return rng.nextBool()
        ? _multiply(ctx, a, b, digits, factor)
        : _multiply(ctx, b, a, factor, digits);
  }

  /// A decimal with 1 place × 0.2–0.9.
  Question _timesDecimal(QuestionContext ctx) {
    final rng = ctx.rng;
    final (x, y) = ctx.retry(
      () {
        final x = rng.nextIntInRange(2, 99);
        final y = rng.nextIntInRange(2, 9);
        return x % 10 != 0 && x * y % 10 != 0 ? (x, y) : null;
      },
      what: 'a product that is not whole',
    );
    return rng.nextBool()
        ? _multiply(ctx, (x, 1), (y, 1), x, y)
        : _multiply(ctx, (y, 1), (x, 1), y, x);
  }

  Question _multiply(QuestionContext ctx, _Dec a, _Dec b, int x, int y) {
    final places = a.$2 + b.$2;
    final product = x * y;
    final question = Expr([_term(a), Op.times, _term(b)]);
    final w = StepWriter(ctx);
    w.add(w.strings.stepIgnorePoints(Expr([x, Op.times, y]).plain(w.strings)));
    writtenMultiplication(w, x, y);
    w.add(
      w.strings.stepCountDecimalPlaces(
        places,
        w.strings.formatDecimal(product, places),
      ),
    );
    return _finish(
      ctx,
      w,
      question,
      DecimalAnswer(product, places),
      'multiply',
      a,
      b,
    );
  }

  /// A decimal with 1 or 2 places, below 100, ÷ 2–9 with an exact answer.
  Question _divideByWhole(QuestionContext ctx) {
    final rng = ctx.rng;
    final places = rng.nextIntInRange(1, 2);
    final limit = 100 * _pow10(places);
    final (quotient, divisor) = ctx.retry(
      () {
        final quotient = rng.nextIntInRange(11, 999);
        final divisor = rng.nextIntInRange(2, 9);
        final dividend = quotient * divisor;
        return quotient % 10 != 0 && dividend % 10 != 0 && dividend < limit
            ? (quotient, divisor)
            : null;
      },
      what: 'an exact quotient below 100',
    );
    final dividend = quotient * divisor;
    final a = (dividend, places);
    final question = Expr([_term(a), Op.divide, divisor]);
    final w = StepWriter(ctx);
    w.add(
      w.strings.stepIgnorePoints(
        Expr([dividend, Op.divide, divisor]).plain(w.strings),
      ),
    );
    writtenDivision(w, dividend, divisor);
    w.add(
      w.strings.stepDivisionPoint(
        w.strings.formatDecimal(dividend, places),
        w.strings.formatDecimal(quotient, places),
      ),
    );
    return _finish(
      ctx,
      w,
      question,
      DecimalAnswer(quotient, places),
      'divide',
      a,
      (divisor, 0),
    );
  }

  Question _finish(
    QuestionContext ctx,
    StepWriter w,
    Expr question,
    DecimalAnswer answer,
    String kind,
    _Dec a,
    _Dec b,
  ) {
    w.so(
      question.equals(DecimalTerm(answer.scaledValue, answer.decimalPlaces)),
    );
    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: answer,
      steps: w.steps,
      metadata: {
        'kind': kind,
        'operands': [
          [a.$1, a.$2],
          [b.$1, b.$2],
        ],
      },
    );
  }

  static Object _term(_Dec d) => placeValueTerm(d.$1, d.$2);

  static (String, _Dec, _Dec) _read(Question question) {
    final m = question.metadata;
    final [first as List<Object>, second as List<Object>] =
        m['operands']! as List<Object>;
    final [sa as int, da as int] = first;
    final [sb as int, db as int] = second;
    return (m['kind']! as String, (sa, da), (sb, db));
  }

  /// Its candidates end with its own nearby values (D86).
  @override
  bool get suppliesNearbyValues => true;

  /// Mistake-based distractors (spec §9, D76), best first.
  ///
  /// - Adding or subtracting: digits lined up on the right instead of on
  ///   the point (4.5 + 2.37 → 2.82), no carry or exchange (3.4 + 2.7 →
  ///   5.1), the other operation, then the point one place out.
  /// - × or ÷ by 10, 100 or 1,000: digits moved the wrong way, one place
  ///   too few or too far, two places out, not at all, three places out.
  /// - Multiplying: the whole number and decimal parts multiplied
  ///   separately (3.4 × 6 → 18.24), the point one place out either way
  ///   (0.3 × 0.4 → 1.2 or 0.012), added instead, the point two places out.
  /// - Dividing by a whole number: the point one place out either way,
  ///   subtracted instead, the point two places out.
  ///
  /// Then off by one in the last decimal place, and last nearby values in
  /// the last decimal place that do not end in 0, which the engine would
  /// otherwise fill in. A sign error comes first for a negative answer.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final (kind, (sa, da), (sb, db)) = _read(question);
    final answer = question.answer as DecimalAnswer;
    final r = answer.scaledValue;
    final rp = answer.decimalPlaces;
    final places = da > db ? da : db;
    final x = sa * _pow10(places - da);
    final y = sb * _pow10(places - db);
    // × or ÷ by 10, 100 or 1,000 (whole-number factors are at most 9).
    final shift = db == 0 && sb >= 10;

    final candidates = <DecimalAnswer?>[
      if (r < 0) _decimal(-r, rp),
      ...switch (kind) {
        'add' => [
            if (da != db) _decimal(sa + sb, places),
            if (forgotToCarry(x, y) case final v?) _decimal(v, places),
            _decimal((x - y).abs(), places),
          ],
        'subtract' => [
            if (da != db) _decimal(_sameSign((sa - sb).abs(), r), places),
            if ((x >= y ? forgotToBorrow(x, y) : forgotToBorrow(y, x))
                case final v?)
              _decimal(_sameSign(v, r), places),
            _decimal(x + y, places),
          ],
        'multiply' when shift => _missedShifts(r, rp, _placesOf(sb), 1),
        'divide' when shift => _missedShifts(r, rp, _placesOf(sb), -1),
        'multiply' => [
            ..._separateParts((sa, da), (sb, db)),
            ..._separateParts((sb, db), (sa, da)),
            _decimal(r, rp - 1),
            _decimal(r, rp + 1),
            _decimal(x + y, places),
            _decimal(r, rp - 2),
            _decimal(r, rp + 2),
          ],
        _ => [
            _decimal(r, rp + 1),
            _decimal(r, rp - 1),
            _decimal((x - y).abs(), places),
            _decimal(r, rp + 2),
            _decimal(r, rp - 2),
          ],
      },
      if (kind == 'add' || kind == 'subtract') ...[
        _decimal(r, rp + 1),
        _decimal(r, rp - 1),
      ],
      _decimal(offByOne(r, ctx.rng), rp),
      // Nearby values, so the engine never has to fill in values such as
      // 7.0 that end in 0 and give themselves away.
      for (final d in const [2, 3, 4, 11, 12, 13, 21, 22, 23]) ...[
        _decimal(r + d, rp),
        _decimal(r - d, rp),
      ],
    ];
    return [
      for (final c in candidates)
        if (c != null) c,
    ];
  }

  /// The digits of the answer [r] (with [rp] decimal places) moved the
  /// wrong number of places when multiplying ([sign] 1) or dividing
  /// ([sign] −1) by 10^[power]: the wrong way, one place too few or too
  /// far, two places out, not at all, three places out.
  static List<DecimalAnswer?> _missedShifts(
    int r,
    int rp,
    int power,
    int sign,
  ) {
    // How many more decimal places each mistake leaves than the answer has,
    // when multiplying.
    final extra = <int>[];
    for (final e in [2 * power, -1, 1, -2, 2, power, -3, 3]) {
      if (e != 0 && !extra.contains(e)) extra.add(e);
    }
    return [for (final e in extra) _decimal(r, rp + sign * e)];
  }

  /// The whole-number and decimal parts of [a] multiplied by the whole
  /// number [b] separately and written side by side: 3.4 × 6 → 18.24.
  /// Only for 1 decimal place when the tenths product has two digits.
  static List<DecimalAnswer?> _separateParts(_Dec a, _Dec b) {
    final (sa, da) = a;
    final (sb, db) = b;
    if (da != 1 || db != 0 || sb >= 10) return const [];
    final tenths = sa % 10 * sb;
    if (tenths < 10) return const [];
    return [_decimal(sa ~/ 10 * sb * 100 + tenths, 2)];
  }

  static int _sameSign(int size, int like) => like < 0 ? -size : size;

  /// The number of zeros in a power of ten such as 100.
  static int _placesOf(int powerOfTen) {
    var p = 0;
    for (var v = powerOfTen; v >= 10; v ~/= 10) {
      p++;
    }
    return p;
  }

  @override
  bool verify(Question question) {
    final (kind, (sa, da), (sb, db)) = _read(question);
    final a = Fraction(sa, _pow10(da));
    final b = Fraction(sb, _pow10(db));
    final expected = switch (kind) {
      'add' => a + b,
      'subtract' => a - b,
      'multiply' => a * b,
      _ => a / b,
    };
    final answer = question.answer;
    return answer is DecimalAnswer &&
        answer.scaledValue % 10 != 0 &&
        Fraction(answer.scaledValue, _pow10(answer.decimalPlaces)) == expected;
  }
}
