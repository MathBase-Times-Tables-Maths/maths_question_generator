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

/// Dividing whole numbers (spec §8).
///
/// | Difficulty | Numbers |
/// |---|---|
/// | Easy | (d × q) ÷ d with d, q from 2 to 10 |
/// | Medium | a dividend from 10 to 999 ÷ d from 2 to 9, exact, quotient ≥ 2 |
/// | Hard | a dividend from 100 to 9,999 ÷ d from 2 to 12, with a remainder from 1 to d − 1 |
///
/// Hard answers are [QuotientRemainderAnswer]s. Steps use short division,
/// or long division when the divisor is 10 or more. Answers are never
/// negative.
///
/// [options] can set custom ranges per difficulty for the divisor (first)
/// and the quotient (second); hard questions then add a remainder from 1 to
/// d − 1.
final class DivisionGenerator extends QuestionGenerator {
  /// Creates a division generator.
  ///
  /// Throws an [ArgumentError] if a custom divisor range allows 1, or a
  /// custom medium or hard quotient range contains only 1.
  DivisionGenerator({this.options = ArithmeticOptions.defaults}) {
    for (final d in Difficulty.values) {
      final r = options.rangesFor(d);
      if (r == null) continue;
      if (r.first.min < 2) {
        throw ArgumentError.value(
          options,
          'options',
          'the ${d.name} divisor range ${r.first} must start at 2 or more',
        );
      }
      if (d != Difficulty.easy && r.second.max < 2) {
        throw ArgumentError.value(
          options,
          'options',
          'the ${d.name} quotient range ${r.second} must allow 2 or more',
        );
      }
    }
  }

  /// The options in use.
  final ArithmeticOptions options;

  @override
  TopicKey get topic => Topic.division;

  @override
  String get variant => options.variant;

  /// Answers are never negative (spec §8).
  @override
  bool negativeAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) {
    if (options.rangesFor(difficulty) case final r?) {
      return strings.describeDivisionRanges(
        strings.formatRange(r.first.min, r.first.max),
        strings.formatRange(r.second.min, r.second.max),
        remainder: difficulty == Difficulty.hard,
      );
    }
    return strings.describeDivision(difficulty);
  }

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final d = ctx.difficulty;
    final ranges = options.rangesFor(d);
    final (dividend, divisor) = switch ((ranges, d)) {
      (final r?, _) => () {
          final divisor = rng.nextIntInRange(r.first.min, r.first.max);
          final qMin =
              d != Difficulty.easy && r.second.min < 2 ? 2 : r.second.min;
          final q = rng.nextIntInRange(qMin, r.second.max);
          final remainder =
              d == Difficulty.hard ? rng.nextIntInRange(1, divisor - 1) : 0;
          return (divisor * q + remainder, divisor);
        }(),
      (null, Difficulty.easy) => () {
          final divisor = rng.nextIntInRange(2, 10);
          return (divisor * rng.nextIntInRange(2, 10), divisor);
        }(),
      (null, Difficulty.medium) => () {
          final divisor = rng.nextIntInRange(2, 9);
          final qMin = (10 + divisor - 1) ~/ divisor;
          final q = rng.nextIntInRange(qMin < 2 ? 2 : qMin, 999 ~/ divisor);
          return (divisor * q, divisor);
        }(),
      (null, Difficulty.hard) => () {
          final divisor = rng.nextIntInRange(2, 12);
          final dividend = ctx.retry(
            () {
              final n = rng.nextIntInRange(100, 9999);
              return n % divisor == 0 ? null : n;
            },
            what: 'a remainder',
          );
          return (dividend, divisor);
        }(),
    };

    final quotient = dividend ~/ divisor;
    final remainder = dividend % divisor;
    final question = Expr([dividend, Op.divide, divisor]);
    final result = d == Difficulty.hard
        ? question.equals((quotient, remainder))
        : question.equals(quotient);
    final w = StepWriter(ctx);
    if (remainder == 0 && divisor <= 10 && quotient <= 10) {
      w.add(
        w.strings.stepDivisionFact(w.n(divisor)),
        Expr([quotient, Op.times, divisor]).equals(dividend),
      );
    } else {
      writtenDivision(w, dividend, divisor);
    }
    w.so(result);

    final plain = question.plain(ctx.strings);
    return ctx.question(
      prompt: d == Difficulty.hard
          ? ctx.strings.promptDivideWithRemainder(plain)
          : ctx.strings.promptCalculate(plain),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: d == Difficulty.hard
          ? QuotientRemainderAnswer(quotient, remainder)
          : IntegerAnswer(quotient),
      steps: w.steps,
      metadata: {'dividend': dividend, 'divisor': divisor},
    );
  }

  /// Mistake-based distractors (spec §9). With a remainder: remainder
  /// errors. Exact: dropped zero in the quotient, subtracted instead, digit
  /// swap, place-value error, a neighbouring table fact (off by one).
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final dividend = question.metadata['dividend']! as int;
    final divisor = question.metadata['divisor']! as int;
    final quotient = dividend ~/ divisor;
    if (question.answer is QuotientRemainderAnswer) {
      return remainderErrors(quotient, dividend % divisor, divisor);
    }
    return integerCandidates([
      droppedZero(quotient),
      remainderNotCarried(dividend, divisor),
      dividend - divisor,
      digitSwap(quotient),
      placeValueError(quotient),
      offByOne(quotient, ctx.rng),
    ]);
  }

  @override
  bool verify(Question question) {
    final dividend = question.metadata['dividend']! as int;
    final divisor = question.metadata['divisor']! as int;
    return switch (question.answer) {
      IntegerAnswer(:final value) => value * divisor == dividend,
      QuotientRemainderAnswer(:final quotient, :final remainder) =>
        quotient * divisor + remainder == dividend &&
            remainder > 0 &&
            remainder < divisor,
      _ => false,
    };
  }
}
