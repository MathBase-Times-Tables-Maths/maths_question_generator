import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'algebra.dart';
import 'expression.dart';

/// Factorising questions (spec §8, D99).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | Taking out a number: `6x + 15` |
/// | Medium | Taking out x as well, `12x² + 18x`, and quadratics with only plus signs, `x² + 5x + 6` |
/// | Hard | Quadratics with minus signs, the difference of two squares, `9x² − 25`, and a number in front of x², `2x² + 7x + 3` |
///
/// Every answer is a [FactorisedAnswer]. `allowNegatives` has no effect.
///
/// The metadata keeps `kind` (`common`, `quadratic` or `squares`) and the
/// numbers `a`, `b` and `c` of `ax² + bx + c`.
final class FactorisingGenerator extends QuestionGenerator {
  /// Creates a factorising generator.
  const FactorisingGenerator();

  @override
  TopicKey get topic => Topic.factorising;

  /// An answer never starts with a minus sign.
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// An expression with x in it is never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeFactorising(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    switch (ctx.difficulty) {
      case Difficulty.easy:
        return _common(ctx, withVariable: false);
      case Difficulty.medium:
        if (rng.nextBool()) return _common(ctx, withVariable: true);
        final q = rng.nextIntInRange(1, 10);
        return _quadratic(ctx, (p: 1, q: q, s: rng.nextIntInRange(1, 10)));
      case Difficulty.hard:
        final i = rng.nextInt(10);
        if (i < 3) return _squares(ctx);
        final f = ctx.retry(
          () {
            final p = i < 6 ? rng.pick(const [2, 3, 5]) : 1;
            final q = signedUpTo(ctx, p == 1 ? 12 : 7);
            final s = signedUpTo(ctx, p == 1 ? 12 : 7);
            if (p == 1 && q > 0 && s > 0) return null;
            return isFinished(p, q) && p * s + q != 0
                ? (p: p, q: q, s: s)
                : null;
          },
          what: 'a quadratic that factorises',
        );
        return _quadratic(ctx, f);
    }
  }

  static Question _question(
    QuestionContext ctx,
    StepWriter w,
    String kind,
    (int, int, int) numbers,
    FactorisedAnswer answer,
  ) {
    final s = ctx.strings;
    final (a, b, c) = numbers;
    final expression = Expr(quadraticTokens(a, b, c));
    w.add(s.stepExpressionIs(answer.displayWith(s)));
    return ctx.question(
      prompt: s.promptFactorise(
        expression.plain(s),
        fully: kind == 'common',
      ),
      latex: ctx.includeLatex ? expression.latex(s) : null,
      answer: answer,
      steps: w.steps,
      metadata: {'kind': kind, 'a': a, 'b': b, 'c': c},
    );
  }

  /// `kpx + kq`, or `kpx² + kqx` when [withVariable].
  Question _common(QuestionContext ctx, {required bool withVariable}) {
    final rng = ctx.rng;
    final (k, p, q) = ctx.retry(
      () {
        final k = rng.nextIntInRange(withVariable ? 1 : 2, 9);
        final p = rng.nextIntInRange(1, 7);
        final q = signedUpTo(ctx, 9);
        return isFinished(p, q) ? (k, p, q) : null;
      },
      what: 'an expression with a common factor',
    );
    final w = StepWriter(ctx);
    addCommonFactorSteps(
      w,
      k * p,
      k * q,
      factor: k,
      withVariable: withVariable,
    );
    return _question(
      ctx,
      w,
      'common',
      withVariable ? (k * p, k * q, 0) : (0, k * p, k * q),
      FactorisedAnswer([(p, q)], factor: k, timesVariable: withVariable),
    );
  }

  Question _quadratic(QuestionContext ctx, Factors f) {
    final w = StepWriter(ctx);
    addQuadraticFactorSteps(w, f);
    return _question(
      ctx,
      w,
      'quadratic',
      expandFactors(f),
      FactorisedAnswer(bracketsOf(f)),
    );
  }

  /// `x² − 49` or `9x² − 25`.
  Question _squares(QuestionContext ctx) {
    final rng = ctx.rng;
    final (root, k) = ctx.retry(
      () {
        final root = rng.nextBool() ? 1 : rng.nextIntInRange(2, 5);
        final k = rng.nextIntInRange(root == 1 ? 2 : 1, 12);
        return isFinished(root, k) ? (root, k) : null;
      },
      what: 'a difference of two squares',
    );
    final w = StepWriter(ctx);
    addSquaresSteps(w, root, k);
    return _question(
      ctx,
      w,
      'squares',
      (root * root, 0, -k * k),
      FactorisedAnswer([(root, k), (root, -k)]),
    );
  }

  /// Mistake-based distractors (spec §9, D99), the most instructive first,
  /// then the others in a seeded order.
  ///
  /// - A common factor: the second part not divided by it; then a smaller
  ///   factor taken out (not factorised fully), only the number or only the
  ///   x taken out, and the wrong sign.
  /// - A quadratic: both signs wrong; then one sign wrong, and numbers that
  ///   multiply to the right number but do not add to it.
  /// - Two squares: the minus bracket squared; then the plus bracket
  ///   squared, and the numbers not square-rooted.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final correct = question.answer as FactorisedAnswer;
    final m = question.metadata;
    final FactorisedAnswer first;
    final List<FactorisedAnswer> rest;
    switch (m['kind']) {
      case 'common':
        final k = correct.factor;
        final (p, q) = correct.brackets.single;
        final x = correct.timesVariable;
        FactorisedAnswer made(int p, int q, int k, {bool? timesVariable}) =>
            FactorisedAnswer(
              [(p, q)],
              factor: k,
              timesVariable: timesVariable ?? x,
            );
        first = k == 1 ? made(p, -q, k) : made(p, k * q, k);
        rest = [
          if (k > 1) made(p, -q, k),
          for (var d = 2; d < k; d++)
            if (k % d == 0) made(p * (k ~/ d), q * (k ~/ d), d),
          if (x && k > 1) ...[
            made(k * p, k * q, 1),
            made(p, q, k, timesVariable: false),
          ],
          if (p != q.abs()) made(q.abs(), q < 0 ? -p : p, k),
          made(p, q < 0 ? q - k : q + k, k),
        ];
      case 'squares':
        final (root, k) = (correct.brackets[0].$1, correct.brackets[1].$2);
        first = FactorisedAnswer([(root, -k), (root, -k)]);
        rest = [
          FactorisedAnswer([(root, k), (root, k)]),
          FactorisedAnswer([(root, k * k), (root, -k * k)]),
          FactorisedAnswer([(root * root, k), (1, -k)]),
          FactorisedAnswer([(1, k * k), (root * root, -1)]),
        ];
      default:
        final [(p, q), (_, s)] = correct.brackets;
        FactorisedAnswer made(int q, int s) =>
            FactorisedAnswer([(p, q), (1, s)]);
        first = made(-q, -s);
        rest = [
          made(q, -s),
          made(-q, s),
          if (p != 1) made(s, q),
          for (final (i, j) in factorPairs(q * s)) ...[
            if (i.sign == q.sign || i.sign == s.sign) made(i, j),
            if (p != 1) made(j, i),
          ],
        ];
    }
    ctx.rng.shuffle(rest);
    return [
      for (final c in [first, ...rest])
        if (c != correct) c,
    ];
  }

  /// Expands the answer again, and checks nothing more can be taken out.
  @override
  bool verify(Question question) {
    final answer = question.answer;
    if (answer is! FactorisedAnswer ||
        !answer.brackets.every((b) => isFinished(b.$1, b.$2))) {
      return false;
    }
    final m = question.metadata;
    final [a, b, c] = [
      for (final k in const ['a', 'b', 'c']) m[k]! as int
    ];
    for (final x in const [-3, 0, 1, 10]) {
      var value = answer.factor * (answer.timesVariable ? x : 1);
      for (final (p, q) in answer.brackets) {
        value *= p * x + q;
      }
      if (value != a * x * x + b * x + c) return false;
    }
    return true;
  }
}
