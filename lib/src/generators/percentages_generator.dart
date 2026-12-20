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

/// Percentages (spec §8, D30).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | 10%, 25% or 50% of a multiple of 20 (20 to 400) |
/// | Medium | p% of n for p from 1 to 99, with n from 10 to 1,000 (not 100) chosen so the answer is a whole number |
/// | Hard | percentage increase or decrease between two whole numbers (a whole-number `%` answer, direction stated in the prompt); or a reverse percentage (a multiple of 5%) whose original is a whole number or a whole number of pounds |
///
/// Answers are never negative.
final class PercentagesGenerator extends QuestionGenerator {
  /// Creates a percentages generator.
  const PercentagesGenerator();

  /// The currency of reverse-percentage price questions.
  static const String currency = 'GBP';

  @override
  TopicKey get topic => Topic.percentages;

  /// Answers are never negative (spec §8).
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero, so zero is never offered as a distractor.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describePercentages(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    switch (ctx.difficulty) {
      case Difficulty.easy:
        return _percentOf(
          ctx,
          rng.pick(const [10, 25, 50]),
          20 * rng.nextIntInRange(1, 20),
        );
      case Difficulty.medium:
        final p = rng.nextIntInRange(1, 99);
        return _percentOf(ctx, p, _amountFor(ctx, p));
      case Difficulty.hard:
        return rng.nextBool() ? _change(ctx) : _reverse(ctx);
    }
  }

  /// A whole amount from 10 to 1,000 that is a multiple of
  /// 100 / gcd([p], 100), so that [p]% of it is a whole number.
  /// It is never 100, where the answer would just repeat the percentage.
  static int _amountFor(QuestionContext ctx, int p) {
    final step = 100 ~/ gcd(p, 100);
    final minK = (10 + step - 1) ~/ step;
    return ctx.retry(
      () {
        final n = step * ctx.rng.nextIntInRange(minK, 1000 ~/ step);
        return n == 100 ? null : n;
      },
      what: 'an amount other than 100',
    );
  }

  Question _percentOf(QuestionContext ctx, int p, int n) {
    final result = n * p ~/ 100;
    final s = ctx.strings;
    final percent = s.withUnit(s.formatInteger(p), '%');
    final w = StepWriter(ctx);
    if (p == 10 || p == 25 || p == 50) {
      final divisor = 100 ~/ p;
      w.add(
        s.stepPercentIsFraction(
          percent,
          s.formatFraction(1, divisor),
          w.n(divisor),
        ),
        Expr([n, Op.divide, divisor]).equals(result),
      );
    } else if (n % 100 == 0) {
      w.add(s.stepFindOnePercent(), Expr([n, Op.divide, 100]).equals(n ~/ 100));
      if (p != 1) {
        w.add(
          s.stepScaleOnePercent(w.n(p), percent),
          Expr([n ~/ 100, Op.times, p]).equals(result),
        );
      }
    } else {
      w.add(
        s.stepMultiplyThenDivideBy100(w.n(p)),
        Expr([n, Op.times, p, Op.divide, 100]).equals(result),
      );
    }
    w.add(s.stepPercentOfIs(percent, w.n(n), w.n(result)));
    return ctx.question(
      prompt: s.promptPercentOf(percent, w.n(n)),
      answer: IntegerAnswer(result),
      steps: w.steps,
      metadata: {'kind': 'of', 'percent': p, 'amount': n},
    );
  }

  Question _change(QuestionContext ctx) {
    final rng = ctx.rng;
    final increase = rng.nextBool();
    final p = increase ? rng.nextIntInRange(1, 100) : rng.nextIntInRange(1, 99);
    final from = _amountFor(ctx, p);
    final change = from * p ~/ 100;
    final to = increase ? from + change : from - change;
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(
      s.stepFindChange(),
      (increase ? Expr([to, Op.minus, from]) : Expr([from, Op.minus, to]))
          .equals(change),
    );
    w.add(
      s.stepChangeOverOriginal(),
      Expr([change, Op.divide, from, Op.times, 100]).equals(p),
    );
    final answer = IntegerAnswer(p, unit: '%');
    w.add(s.stepPercentageChangeIs(answer.displayWith(s), increase: increase));
    return ctx.question(
      prompt: s.promptPercentageChange(w.n(from), w.n(to), increase: increase),
      answer: answer,
      steps: w.steps,
      metadata: {'kind': 'change', 'from': from, 'to': to},
    );
  }

  Question _reverse(QuestionContext ctx) {
    final rng = ctx.rng;
    final increase = rng.nextBool();
    final money = rng.nextBool();
    final p =
        5 * (increase ? rng.nextIntInRange(1, 20) : rng.nextIntInRange(1, 18));
    final scale = increase ? 100 + p : 100 - p;
    final s = ctx.strings;
    final percent = s.withUnit(s.formatInteger(p), '%');
    final scalePercent = s.withUnit(s.formatInteger(scale), '%');
    final w = StepWriter(ctx);
    final Answer answer;
    final String prompt;
    final Map<String, Object> metadata;
    if (money) {
      final original = 100 * rng.nextIntInRange(2, 200);
      final after = original * scale ~/ 100;
      final afterText = s.formatMoney(after, currency);
      answer = MoneyAnswer(original, currency: currency);
      prompt = s.promptReversePrice(percent, afterText, increase: increase);
      w.add(s.stepAmountIsPercentOfOriginal(afterText, scalePercent));
      w.add(
        s.stepDivideThenMultiplyBy100(w.n(scale)),
        Expr([DecimalTerm(after, 2), Op.divide, scale, Op.times, 100])
            .equals(DecimalTerm(original, 2)),
      );
      metadata = {
        'kind': 'reverse',
        'percent': p,
        'increase': increase,
        'after': after,
        'money': true,
      };
    } else {
      final original = _amountFor(ctx, scale);
      final after = original * scale ~/ 100;
      answer = IntegerAnswer(original);
      prompt =
          s.promptReversePercentage(percent, w.n(after), increase: increase);
      w.add(s.stepAmountIsPercentOfOriginal(w.n(after), scalePercent));
      w.add(
        s.stepDivideThenMultiplyBy100(w.n(scale)),
        Expr([after, Op.divide, scale, Op.times, 100]).equals(original),
      );
      metadata = {
        'kind': 'reverse',
        'percent': p,
        'increase': increase,
        'after': after,
      };
    }
    w.add(s.stepOriginalWas(answer.displayWith(s)));
    return ctx.question(
      prompt: prompt,
      answer: answer,
      steps: w.steps,
      metadata: metadata,
    );
  }

  /// Mistake-based distractors (spec §9). Answers are never negative or
  /// zero, so candidates that are (such as the wrong base after a 100%
  /// increase, or one less than 1%) are left out.
  ///
  /// - Percentage of an amount: the percentage as a number (20% of 50 → 20
  ///   and 70), place-value error, digit swap, off by one.
  /// - Percentage change: the change on the wrong base (divided by the new
  ///   amount), the change itself as a percentage, digit swap, off by one.
  /// - Reverse percentage: the change applied to the wrong base (the new
  ///   amount), the new amount divided by p instead of 100 ± p, then digit swap, place-value error and off by one, or
  ///   pounds and pence confusion for money.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) => [
        for (final c in _candidates(question, ctx))
          if (_isPositive(c)) c,
      ];

  static bool _isPositive(Answer answer) => switch (answer) {
        IntegerAnswer(:final value) => value > 0,
        MoneyAnswer(:final minorUnits) => minorUnits > 0,
        _ => true,
      };

  List<Answer> _candidates(Question question, QuestionContext ctx) {
    final m = question.metadata;
    switch (m['kind']) {
      case 'of':
        final p = m['percent']! as int;
        final n = m['amount']! as int;
        final result = n * p ~/ 100;
        return integerCandidates([
          p,
          n + p,
          // Stopped at 10% or 1% of the amount (D86).
          if (p != 10 && n % 10 == 0) n ~/ 10,
          if (p != 1 && n % 100 == 0) n ~/ 100,
          placeValueError(result),
          digitSwap(result),
          offByOne(result, ctx.rng),
        ]);
      case 'change':
        final from = m['from']! as int;
        final to = m['to']! as int;
        final change = (to - from).abs();
        final p = change * 100 ~/ from;
        return integerCandidates(
          [
            if (change * 100 % to == 0) change * 100 ~/ to,
            change,
            digitSwap(p),
            offByOne(p, ctx.rng),
          ],
          unit: '%',
        );
      default:
        final p = m['percent']! as int;
        final increase = m['increase']! as bool;
        final after = m['after']! as int;
        final change = after * p;
        final wrongBase = change % 100 == 0
            ? (increase ? after - change ~/ 100 : after + change ~/ 100)
            : null;
        // Treated the new amount as p% instead of (100 ± p)%.
        // At 100% this is the new amount itself, which is no mistake.
        final byPercent =
            after * 100 % p == 0 && p != 100 ? after * 100 ~/ p : null;
        final answer = question.answer;
        if (answer is MoneyAnswer) {
          return [
            if (wrongBase != null) MoneyAnswer(wrongBase, currency: currency),
            if (byPercent != null) MoneyAnswer(byPercent, currency: currency),
            ...poundsPenceConfusion(answer),
          ];
        }
        final original = (answer as IntegerAnswer).value;
        return integerCandidates([
          wrongBase,
          byPercent,
          digitSwap(original),
          placeValueError(original),
          offByOne(original, ctx.rng),
        ]);
    }
  }

  @override
  bool verify(Question question) {
    final m = question.metadata;
    final answer = question.answer;
    switch (m['kind']) {
      case 'of':
        final p = m['percent']! as int;
        final n = m['amount']! as int;
        return n * p % 100 == 0 && answer == IntegerAnswer(n * p ~/ 100);
      case 'change':
        final from = m['from']! as int;
        final to = m['to']! as int;
        final change = (to - from).abs();
        return change * 100 % from == 0 &&
            answer == IntegerAnswer(change * 100 ~/ from, unit: '%');
      case 'reverse':
        final p = m['percent']! as int;
        final increase = m['increase']! as bool;
        final after = m['after']! as int;
        final scale = increase ? 100 + p : 100 - p;
        if (after * 100 % scale != 0) return false;
        final original = after * 100 ~/ scale;
        return m['money'] == true
            ? answer == MoneyAnswer(original, currency: currency)
            : answer == IntegerAnswer(original);
      default:
        return false;
    }
  }
}
