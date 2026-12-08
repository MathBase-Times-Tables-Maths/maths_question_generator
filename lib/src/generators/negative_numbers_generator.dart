import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Adding, subtracting, multiplying and dividing with negative numbers
/// (spec §8, D77).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | + or − of 1–10 that crosses zero, from −10 to 10 (−3 + 5, 2 − 7); about half are temperature changes in °C |
/// | Medium | + and − with at least one negative number, sizes 1–20, including subtracting a negative (4 − (−6)) |
/// | Hard | × or ÷ with sizes 2–12 and at least one negative number (−6 × 4, −24 ÷ (−3)) |
///
/// Negative numbers are the point of this topic, so its questions and
/// distractors use them whatever `allowNegatives` says
/// ([alwaysUsesNegatives], D78). Answers are never zero.
final class NegativeNumbersGenerator extends QuestionGenerator {
  /// Creates a negative-numbers generator.
  const NegativeNumbersGenerator();

  /// The unit of temperature questions.
  static const String temperatureUnit = '°C';

  /// The percentage of easy questions that are temperature changes.
  static const int temperaturePercent = 50;

  @override
  TopicKey get topic => Topic.negativeNumbers;

  /// Always `true`: this topic is about negative numbers.
  @override
  bool get alwaysUsesNegatives => true;

  /// Answers are never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeNegativeNumbers(difficulty);

  @override
  Question generate(QuestionContext ctx) => switch (ctx.difficulty) {
        Difficulty.easy => _acrossZero(ctx),
        Difficulty.medium => _addOrSubtract(ctx),
        Difficulty.hard => ctx.rng.nextBool() ? _multiply(ctx) : _divide(ctx),
      };

  /// + or − of 1–10 from a number in −10…10, crossing zero.
  Question _acrossZero(QuestionContext ctx) {
    final rng = ctx.rng;
    final temperature = rng.nextPercent(temperaturePercent);
    final (a, b, add) = ctx.retry(
      () {
        final a = rng.nextIntInRange(-10, 10);
        final b = rng.nextIntInRange(1, 10);
        final add = rng.nextBool();
        final r = add ? a + b : a - b;
        return a != 0 && r != 0 && r >= -10 && r <= 10 && (a < 0) != (r < 0)
            ? (a, b, add)
            : null;
      },
      what: 'a count across zero',
    );
    final result = add ? a + b : a - b;
    final question = Expr([a, add ? Op.plus : Op.minus, b]);
    final strings = ctx.strings;
    final unit = temperature ? temperatureUnit : null;
    String degrees(int v) =>
        strings.withUnit(strings.formatInteger(v), temperatureUnit);

    final w = StepWriter(ctx);
    final count = strings.stepCountAlong(
      w.n(a),
      w.n(b),
      [for (var i = 1; i <= b; i++) w.n(add ? a + i : a - i)],
      up: add,
    );
    // The closing step shows the equation, so a plain question does not
    // repeat it here; a temperature question shows it here only.
    w.add(count, temperature ? question.equals(result) : null);
    if (temperature) {
      w.add(strings.stepTemperatureIs(degrees(result)));
    } else {
      w.so(question.equals(result));
    }
    return ctx.question(
      prompt: temperature
          ? strings.promptTemperatureChange(degrees(a), degrees(b), rise: add)
          : strings.promptCalculate(question.plain(strings)),
      latex: ctx.includeLatex && !temperature ? question.latex(strings) : null,
      answer: IntegerAnswer(result, unit: unit),
      steps: w.steps,
      metadata: {
        'kind': add ? 'add' : 'subtract',
        'operands': [a, b],
        if (temperature) 'context': 'temperature',
      },
    );
  }

  /// + or − with sizes 1–20 and at least one negative number.
  Question _addOrSubtract(QuestionContext ctx) {
    final rng = ctx.rng;
    final (a, b, add) = ctx.retry(
      () {
        final x = rng.nextIntInRange(1, 20);
        final y = rng.nextIntInRange(1, 20);
        final (a, b, add) = switch (rng.nextInt(6)) {
          0 => (-x, y, true),
          1 => (x, -y, true),
          2 => (-x, -y, true),
          3 => (-x, y, false),
          4 => (x, -y, false),
          _ => (-x, -y, false),
        };
        return (add ? a + b : a - b) != 0 ? (a, b, add) : null;
      },
      what: 'a non-zero answer',
    );
    final result = add ? a + b : a - b;
    final question = Expr([a, add ? Op.plus : Op.minus, b]);
    final w = StepWriter(ctx);
    // Count on for adding a positive or subtracting a negative.
    final up = add == (b > 0);
    if (b < 0) {
      w.add(
        add
            ? w.strings.stepAddingNegative(w.n(b), w.n(-b))
            : w.strings.stepSubtractingNegative(w.n(b), w.n(-b)),
        Expr([
          a,
          add ? Op.plus : Op.minus,
          b,
          Op.equals,
          a,
          up ? Op.plus : Op.minus,
          -b,
        ]),
      );
    }
    final size = b.abs();
    w.add(
      up
          ? w.strings.stepCountOn(w.n(a), w.n(size))
          : w.strings.stepCountBack(w.n(a), w.n(size)),
      Expr([a, up ? Op.plus : Op.minus, size]).equals(result),
    );
    w.so(question.equals(result));
    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: IntegerAnswer(result),
      steps: w.steps,
      metadata: {
        'kind': add ? 'add' : 'subtract',
        'operands': [a, b],
      },
    );
  }

  /// The signs of two sizes, with at least one negative.
  static (int, int) _signed(QuestionContext ctx, int x, int y) =>
      switch (ctx.rng.nextInt(3)) {
        0 => (-x, y),
        1 => (x, -y),
        _ => (-x, -y),
      };

  Question _multiply(QuestionContext ctx) {
    final rng = ctx.rng;
    final (a, b) = _signed(
      ctx,
      rng.nextIntInRange(2, 12),
      rng.nextIntInRange(2, 12),
    );
    return _multiplyOrDivide(ctx, a, b, a * b, Op.times, 'multiply');
  }

  Question _divide(QuestionContext ctx) {
    final rng = ctx.rng;
    final quotient = rng.nextIntInRange(2, 12);
    final divisor = rng.nextIntInRange(2, 12);
    final (a, b) = _signed(ctx, quotient * divisor, divisor);
    return _multiplyOrDivide(ctx, a, b, a ~/ b, Op.divide, 'divide');
  }

  Question _multiplyOrDivide(
    QuestionContext ctx,
    int a,
    int b,
    int result,
    Op op,
    String kind,
  ) {
    final question = Expr([a, op, b]);
    final w = StepWriter(ctx);
    w.add(
      a < 0 && b < 0 ? w.strings.stepIgnoreSigns() : w.strings.stepIgnoreSign(),
      Expr([a.abs(), op, b.abs()]).equals(result.abs()),
    );
    w.add(w.strings.stepSignRule(w.n(result), sameSigns: (a < 0) == (b < 0)));
    w.so(question.equals(result));
    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: IntegerAnswer(result),
      steps: w.steps,
      metadata: {
        'kind': kind,
        'operands': [a, b],
      },
    );
  }

  static (String, int, int) _read(Question question) {
    final [a as int, b as int] = question.metadata['operands']! as List<Object>;
    return (question.metadata['kind']! as String, a, b);
  }

  static int _sign(int v) => v < 0 ? -1 : 1;

  /// Mistake-based distractors (spec §9, D77), best first.
  ///
  /// - Adding and subtracting: the sign forgotten (−4 → 4), counted the
  ///   wrong way along the number line (−3 + 5 → −8; for 4 − (−6) this is
  ///   treating subtracting a negative as subtracting, → −2), zero counted
  ///   twice or skipped when crossing it (−3 + 5 → 1 or 3, one of the two,
  ///   chosen by `ctx.rng`, since the answer lies halfway between them),
  ///   both mistakes at once (−3 + 5 → 8), off by one when the count does
  ///   not cross zero (crossing, off by one is the zero mistake).
  /// - Multiplying: the wrong sign rule (−6 × −4 → −24), added instead
  ///   (−6 × 4 → −2), a neighbouring table fact, off by one.
  /// - Dividing: the wrong sign rule, a neighbouring table fact with the
  ///   right and the wrong sign, subtracted instead.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final (kind, a, b) = _read(question);
    final answer = question.answer as IntegerAnswer;
    final r = answer.value;
    switch (kind) {
      case 'add' || 'subtract':
        final wrongWay = kind == 'add' ? a - b : a + b;
        final direction = _sign(r - a);
        final crosses = (a < 0) != (r < 0);
        return integerCandidates([
          -r,
          wrongWay,
          if (crosses)
            ctx.rng.nextBool() ? r - direction : r + direction
          else
            offByOne(r, ctx.rng),
          -wrongWay,
        ], unit: answer.unit);
      case 'multiply':
        final [lower, higher, ...] = timesTableNeighbours(a, b);
        return integerCandidates([
          -r,
          a + b,
          lower,
          higher,
          offByOne(r, ctx.rng),
        ]);
      default:
        final next = r + _sign(r);
        return integerCandidates([-r, next, -next, a - b]);
    }
  }

  @override
  bool verify(Question question) {
    final (kind, a, b) = _read(question);
    final expected = switch (kind) {
      'add' => a + b,
      'subtract' => a - b,
      'multiply' => a * b,
      _ => b != 0 && a % b == 0 ? a ~/ b : null,
    };
    final answer = question.answer;
    return expected != null &&
        expected != 0 &&
        answer is IntegerAnswer &&
        answer.value == expected;
  }
}
