import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';
import 'options.dart';
import 'written_methods.dart';

/// Subtracting one whole number from another (spec §8).
///
/// | Difficulty | Numbers |
/// |---|---|
/// | Easy | 1 ≤ b < a ≤ 9 |
/// | Medium | a from 20 to 99, b from 10 to a − 1; the ones must exchange |
/// | Hard | a from 100 to 9,999; an exchange must pass a zero digit of a |
///
/// Above easy, the answer never equals b. With `allowNegatives`, about 25%
/// of medium and hard questions have a negative answer.
///
/// [options] can set custom ranges per difficulty for a (the first number)
/// and b (the second number), which replace the exchange rule. b is always
/// smaller than a before any sign change.
final class SubtractionGenerator extends QuestionGenerator {
  /// Creates a subtraction generator.
  ///
  /// Throws an [ArgumentError] if a custom range cannot give a question
  /// (for example when every b is at least every a).
  SubtractionGenerator({this.options = ArithmeticOptions.defaults}) {
    for (final d in Difficulty.values) {
      final r = options.rangesFor(d);
      if (r != null && !_feasible(r, d)) {
        throw ArgumentError.value(
          options,
          'options',
          'the ${d.name} ranges $r leave no question with b < a'
              '${d == Difficulty.easy ? '' : ' and an answer different from b'}',
        );
      }
    }
  }

  /// The options in use.
  final ArithmeticOptions options;

  /// The percentage of medium and hard questions with a negative answer
  /// when negatives are allowed.
  static const int negativePercent = 25;

  @override
  TopicKey get topic => Topic.subtraction;

  @override
  String get variant => options.variant;

  /// A negative choice is offered only when the question involves a
  /// negative number.
  @override
  bool negativeAnswersPossible(Question question) => involvesNegative(question);

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) {
    if (options.rangesFor(difficulty) case final r?) {
      return strings.describeSubtractionRanges(
        strings.formatRange(r.first.min, r.first.max),
        strings.formatRange(r.second.min, r.second.max),
      );
    }
    return strings.describeSubtraction(difficulty);
  }

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final d = ctx.difficulty;
    final ranges = options.rangesFor(d);
    var (a, b) = switch ((ranges, d)) {
      (final r?, _) => ctx.retry(
          () {
            final low =
                r.first.min > r.second.min ? r.first.min : r.second.min + 1;
            final a = rng.nextIntInRange(low, r.first.max);
            final bMax = r.second.max < a ? r.second.max : a - 1;
            final b = rng.nextIntInRange(r.second.min, bMax);
            return d != Difficulty.easy && a == 2 * b ? null : (a, b);
          },
          what: 'an answer different from b',
        ),
      (null, Difficulty.easy) => () {
          final a = rng.nextIntInRange(2, 9);
          return (a, rng.nextIntInRange(1, a - 1));
        }(),
      (null, Difficulty.medium) => ctx.retry(
          () {
            final a = rng.nextIntInRange(20, 99);
            final b = rng.nextIntInRange(10, a - 1);
            return a % 10 < b % 10 && a != 2 * b ? (a, b) : null;
          },
          what: 'an exchange in the ones',
        ),
      (null, Difficulty.hard) => ctx.retry(
          () {
            final a = rng.nextIntInRange(100, 9999);
            final b = rng.nextIntInRange(10, a - 1);
            return a != 2 * b && columnSubtraction(null, a, b) ? (a, b) : null;
          },
          what: 'an exchange across a zero',
        ),
    };
    final negative = ctx.allowNegatives &&
        d != Difficulty.easy &&
        rng.nextPercent(negativePercent);
    if (negative) (a, b) = (b, a);

    final difference = a - b;
    final question = Expr([a, Op.minus, b]);
    final w = StepWriter(ctx);
    if (negative) {
      w.add(w.strings.stepSwapForNegative(w.n(a), w.n(b)));
      columnSubtraction(w, b, a);
    } else if (a <= 10) {
      w.add(
          w.strings.stepCountBack(w.n(a), w.n(b)), question.equals(difference));
    } else {
      columnSubtraction(w, a, b);
    }
    w.so(question.equals(difference));

    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: IntegerAnswer(difference),
      steps: w.steps,
      metadata: {
        'operands': [a, b],
      },
    );
  }

  /// Mistake-based distractors (spec §9): forgot to exchange (smaller digit
  /// from larger), added instead, digit swap, place-value error, off by
  /// one. With a negative answer: the sign forgotten first.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final [a as int, b as int] = question.metadata['operands']! as List<Object>;
    final difference = a - b;
    final noExchange = a >= b ? forgotToBorrow(a, b) : forgotToBorrow(b, a);
    return integerCandidates([
      if (difference < 0) signError(difference),
      if (noExchange != null) a >= b ? noExchange : -noExchange,
      a + b,
      if (a >= b) exchangedTwice(a, b),
      digitSwap(difference),
      placeValueError(difference),
      offByOne(difference, ctx.rng),
    ]);
  }

  @override
  bool verify(Question question) {
    final [a as int, b as int] = question.metadata['operands']! as List<Object>;
    return question.answer == IntegerAnswer(a - b);
  }

  /// Whether [r] has a pair with b < a (and a ≠ 2b above easy). Checks a few
  /// of the smallest b and largest a, which is enough because a ≠ 2b rules
  /// out at most one a for each b.
  static bool _feasible(OperandRanges r, Difficulty d) {
    for (var b = r.second.min; b <= r.second.max && b < r.second.min + 3; b++) {
      for (var a = r.first.max; a >= r.first.min && a > r.first.max - 3; a--) {
        if (b < a && (d == Difficulty.easy || a != 2 * b)) return true;
      }
    }
    return false;
  }
}
