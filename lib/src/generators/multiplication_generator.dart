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

/// Multiplying two whole numbers (spec §8).
///
/// | Difficulty | Numbers |
/// |---|---|
/// | Easy | a, b from 2 to 9 |
/// | Medium | a from 11 to 99 (not a multiple of 10) × b from 2 to 9 |
/// | Hard | a from 11 to 999 × b from 11 to 99, with long multiplication |
///
/// With `allowNegatives`, one factor may be negative at hard (about 25% of
/// questions).
///
/// [options] can set custom ranges per difficulty for a and b. Above easy,
/// a factor of 1 is never used.
final class MultiplicationGenerator extends QuestionGenerator {
  /// Creates a multiplication generator.
  ///
  /// Throws an [ArgumentError] if a custom medium or hard range contains
  /// only 1.
  MultiplicationGenerator({this.options = ArithmeticOptions.defaults}) {
    for (final d in [Difficulty.medium, Difficulty.hard]) {
      final r = options.rangesFor(d);
      if (r != null && (r.first.max < 2 || r.second.max < 2)) {
        throw ArgumentError.value(
          options,
          'options',
          'the ${d.name} ranges $r must allow factors other than 1',
        );
      }
    }
  }

  /// The options in use.
  final ArithmeticOptions options;

  /// The percentage of hard questions with a negative factor when negatives
  /// are allowed.
  static const int negativePercent = 25;

  @override
  TopicKey get topic => Topic.multiplication;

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
      return strings.describeMultiplicationRanges(
        strings.formatRange(r.first.min, r.first.max),
        strings.formatRange(r.second.min, r.second.max),
      );
    }
    return strings.describeMultiplication(difficulty);
  }

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final d = ctx.difficulty;
    final ranges = options.rangesFor(d);
    int draw(OperandRange r) {
      final min = d != Difficulty.easy && r.min < 2 ? 2 : r.min;
      return rng.nextIntInRange(min, r.max);
    }

    var (a, b) = switch ((ranges, d)) {
      (final r?, _) => (draw(r.first), draw(r.second)),
      (null, Difficulty.easy) => (
          rng.nextIntInRange(2, 9),
          rng.nextIntInRange(2, 9)
        ),
      (null, Difficulty.medium) => (
          rng.nextIntInRange(1, 9) * 10 + rng.nextIntInRange(1, 9),
          rng.nextIntInRange(2, 9),
        ),
      (null, Difficulty.hard) => (
          rng.nextIntInRange(11, 999),
          rng.nextIntInRange(11, 99)
        ),
    };
    final negative = ctx.allowNegatives &&
        d == Difficulty.hard &&
        rng.nextPercent(negativePercent);
    if (negative) {
      if (rng.nextBool()) {
        a = -a;
      } else {
        b = -b;
      }
    }

    final product = a * b;
    final question = Expr([a, Op.times, b]);
    final w = StepWriter(ctx);
    if (negative) w.add(w.strings.stepIgnoreSign());
    writtenMultiplication(w, a.abs(), b.abs());
    if (negative) w.add(w.strings.stepNegativeProduct());
    w.so(question.equals(product));

    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: IntegerAnswer(product),
      steps: w.steps,
      metadata: {
        'operands': [a, b],
      },
    );
  }

  /// Mistake-based distractors (spec §9): times-table neighbours, added
  /// instead, digit swap, place-value error, off by one. With a negative
  /// factor: the sign forgotten first.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final [a as int, b as int] = question.metadata['operands']! as List<Object>;
    final product = a * b;
    final neighbours = timesTableNeighbours(a, b);
    return integerCandidates([
      if (product < 0) signError(product),
      neighbours.first,
      neighbours.last,
      a + b,
      digitSwap(product),
      placeValueError(product),
      ...neighbours,
      offByOne(product, ctx.rng),
    ]);
  }

  @override
  bool verify(Question question) {
    final [a as int, b as int] = question.metadata['operands']! as List<Object>;
    return question.answer == IntegerAnswer(a * b);
  }
}
