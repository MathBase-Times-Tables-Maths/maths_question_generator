import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import '../utils/number_utils.dart';
import 'expression.dart';
import 'options.dart';
import 'written_methods.dart';

/// Adding two whole numbers (spec §8).
///
/// | Difficulty | Numbers |
/// |---|---|
/// | Easy | a, b from 1 to 9 |
/// | Medium | a, b from 10 to 99; the ones must carry |
/// | Hard | a, b from 100 to 9,999; at least 2 carries |
///
/// With `allowNegatives`, one number may be negative at medium and hard
/// (about 25% of questions).
///
/// [options] can set custom ranges per difficulty for the first and second
/// number; a custom range replaces the carrying rule.
final class AdditionGenerator extends QuestionGenerator {
  /// Creates an addition generator.
  const AdditionGenerator({this.options = ArithmeticOptions.defaults});

  /// The options in use.
  final ArithmeticOptions options;

  /// The percentage of medium and hard questions with a negative number
  /// when negatives are allowed.
  static const int negativePercent = 25;

  @override
  TopicKey get topic => Topic.addition;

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
      return strings.describeAdditionRanges(
        strings.formatRange(r.first.min, r.first.max),
        strings.formatRange(r.second.min, r.second.max),
      );
    }
    return strings.describeAddition(difficulty);
  }

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final ranges = options.rangesFor(ctx.difficulty);
    var (a, b) = switch ((ranges, ctx.difficulty)) {
      (final r?, _) => (
          rng.nextIntInRange(r.first.min, r.first.max),
          rng.nextIntInRange(r.second.min, r.second.max),
        ),
      (null, Difficulty.easy) => (
          rng.nextIntInRange(1, 9),
          rng.nextIntInRange(1, 9)
        ),
      (null, Difficulty.medium) => ctx.retry(
          () {
            final a = rng.nextIntInRange(10, 99);
            final b = rng.nextIntInRange(10, 99);
            return a % 10 + b % 10 >= 10 ? (a, b) : null;
          },
          what: 'a carry in the ones',
        ),
      (null, Difficulty.hard) => ctx.retry(
          () {
            final a = rng.nextIntInRange(100, 9999);
            final b = rng.nextIntInRange(100, 9999);
            return carryCount(a, b) >= 2 ? (a, b) : null;
          },
          what: 'at least two carries',
        ),
    };
    if (ctx.allowNegatives &&
        ctx.difficulty != Difficulty.easy &&
        rng.nextPercent(negativePercent) &&
        a != b) {
      if (rng.nextBool()) {
        a = -a;
      } else {
        b = -b;
      }
    }

    final sum = a + b;
    final question = Expr([a, Op.plus, b]);
    final w = StepWriter(ctx);
    if (a < 0 || b < 0) {
      final (larger, smaller) = a.abs() > b.abs() ? (a, b) : (b, a);
      w.add(
          w.strings.stepDifferentSigns(w.n(larger.abs()), w.n(smaller.abs())));
      columnSubtraction(w, larger.abs(), smaller.abs());
      w.add(w.strings.stepTakeSign(w.n(larger), negative: larger < 0));
    } else if (a < 10 && b < 10) {
      final (larger, smaller) = a >= b ? (a, b) : (b, a);
      w.add(w.strings.stepCountOn(w.n(larger), w.n(smaller)),
          question.equals(sum));
    } else {
      columnAddition(w, a, b);
    }
    w.so(question.equals(sum));

    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: IntegerAnswer(sum),
      steps: w.steps,
      metadata: {
        'operands': [a, b],
      },
    );
  }

  /// Mistake-based distractors (spec §9): forgot to carry, subtracted
  /// instead, digit swap, place-value error, off by one. With a negative
  /// number: sign error and added the sizes.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final [a as int, b as int] = question.metadata['operands']! as List<Object>;
    final sum = a + b;
    final sizes = a.abs() + b.abs();
    return integerCandidates([
      if (a < 0 || b < 0) ...[
        signError(sum),
        sum < 0 ? -sizes : sizes,
      ] else ...[
        forgotToCarry(a, b),
        (a - b).abs(),
      ],
      digitSwap(sum),
      placeValueError(sum),
      offByOne(sum, ctx.rng),
    ]);
  }

  @override
  bool verify(Question question) {
    final [a as int, b as int] = question.metadata['operands']! as List<Object>;
    return question.answer == IntegerAnswer(a + b);
  }
}
