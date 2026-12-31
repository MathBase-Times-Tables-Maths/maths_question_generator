import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'algebra.dart';
import 'expression.dart';

/// Expanding brackets questions (spec §8, D97).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | One bracket with a number outside: `3(2x + 5)` |
/// | Medium | One bracket with x outside, `2x(3x − 4)`, and two brackets to expand and simplify, `4(2x + 3) − 2(x − 4)` |
/// | Hard | Two brackets multiplied, a bracket squared, `(x + 7)(x − 7)`, and brackets with a number in front of x |
///
/// Answers are [LinearExpressionAnswer]s in x or [QuadraticExpressionAnswer]s
/// and always start with a positive number of x or x². `allowNegatives` has
/// no effect.
///
/// The metadata keeps `kind` and the `numbers`: a, b and c of `a(bx + c)`
/// (`single`) or `ax(bx + c)` (`single_x`); a to f of
/// `a(bx + c) + d(ex + f)` (`two_singles`); a to d of `(ax + b)(cx + d)`
/// (`double`).
final class ExpandingBracketsGenerator extends QuestionGenerator {
  /// Creates an expanding brackets generator.
  const ExpandingBracketsGenerator();

  @override
  TopicKey get topic => Topic.expandingBrackets;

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
      strings.describeExpandingBrackets(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    switch (ctx.difficulty) {
      case Difficulty.easy:
        return _single(ctx, withVariable: false);
      case Difficulty.medium:
        return rng.nextBool()
            ? _single(ctx, withVariable: true)
            : _twoSingles(ctx);
      case Difficulty.hard:
        final i = rng.nextInt(10);
        final (a, b, c, d) = ctx.retry(
          () {
            final b = signedUpTo(ctx, 9);
            final d = signedUpTo(ctx, 9);
            if (i < 4) return b.abs() == d.abs() ? null : (1, b, 1, d);
            if (i < 6) {
              final a = rng.nextIntInRange(1, 3);
              return isFinished(a, b) ? (a, b, a, b) : null;
            }
            if (i < 7) return (1, b.abs() + 1, 1, -b.abs() - 1);
            final a = rng.nextIntInRange(2, 5);
            final c = rng.nextIntInRange(1, 3);
            return a != c &&
                    isFinished(a, b) &&
                    isFinished(c, d) &&
                    a * d + b * c != 0
                ? (a, b, c, d)
                : null;
          },
          what: 'two brackets',
        );
        return _double(ctx, a, b, c, d);
    }
  }

  static Question _question(
    QuestionContext ctx,
    StepWriter w,
    Expr expression,
    Answer answer,
    String kind,
    List<int> numbers, {
    bool simplify = false,
  }) {
    final s = ctx.strings;
    w.add(s.stepExpressionIs(answer.displayWith(s)));
    return ctx.question(
      prompt: s.promptExpand(expression.plain(s), simplify: simplify),
      latex: ctx.includeLatex ? expression.latex(s) : null,
      answer: answer,
      steps: w.steps,
      metadata: {'kind': kind, 'numbers': numbers},
    );
  }

  static LinearExpressionAnswer _linear(int a, int b) =>
      LinearExpressionAnswer(a, b, variable: algebraVariable);

  /// `a(bx + c)`, or `ax(bx + c)` when [withVariable].
  Question _single(QuestionContext ctx, {required bool withVariable}) {
    final rng = ctx.rng;
    final w = StepWriter(ctx);
    final s = w.strings;
    final a = rng.nextIntInRange(withVariable ? 1 : 2, 9);
    final b = rng.nextIntInRange(1, withVariable ? 6 : 5);
    final c = signedUpTo(ctx, withVariable ? 9 : 10);
    final outside = withVariable ? VarTerm(a) : a;
    w
      ..add(
        s.stepMultiplyBracket(Expr([outside]).plain(s)),
        Expr([outside, Op.times, VarTerm(b)])
            .equals(VarTerm(a * b, algebraVariable, withVariable)),
      )
      ..add(
        s.stepMultiplySecondPart(),
        Expr([outside, Op.times, c]).equals(
          withVariable ? VarTerm(a * c) : a * c,
        ),
      );
    return _question(
      ctx,
      w,
      Expr([
        ProductTerm([(b, c)], factor: a, timesVariable: withVariable),
      ]),
      withVariable
          ? QuadraticExpressionAnswer(a * b, a * c, 0)
          : _linear(a * b, a * c),
      withVariable ? 'single_x' : 'single',
      [a, b, c],
    );
  }

  /// `a(bx + c) + d(ex + f)`, where d may be negative.
  Question _twoSingles(QuestionContext ctx) {
    final rng = ctx.rng;
    final w = StepWriter(ctx);
    final s = w.strings;
    final (a, b, c, d, e, f) = ctx.retry(
      () {
        final a = rng.nextIntInRange(2, 6);
        final b = rng.nextIntInRange(1, 5);
        final c = signedUpTo(ctx, 9);
        final d = rng.nextIntInRange(2, 6) * (rng.nextBool() ? 1 : -1);
        final e = rng.nextIntInRange(1, 5);
        final f = signedUpTo(ctx, 9);
        return a * b + d * e > 0 && a * c + d * f != 0
            ? (a, b, c, d, e, f)
            : null;
      },
      what: 'two brackets to simplify',
    );
    final first = ProductTerm([(b, c)], factor: a);
    w
      ..add(
        s.stepExpandBracket('first', w.n(a)),
        Expr([
          first,
          Op.equals,
          ...sumTokens([(a * b, 1), (a * c, 0)])
        ]),
      )
      ..add(
        s.stepExpandBracket('second', w.n(d)),
        Expr([
          ProductTerm([(e, f)], factor: d),
          Op.equals,
          ...sumTokens([(d * e, 1), (d * f, 0)]),
        ]),
      )
      ..add(
        s.stepCollectTerms(algebraVariable),
        Expr(sumTokens([(a * b, 1), (d * e, 1)])).equals(
          VarTerm(a * b + d * e),
        ),
      )
      ..add(
        s.stepCollectNumbers(),
        Expr(sumTokens([(a * c, 0), (d * f, 0)])).equals(a * c + d * f),
      );
    return _question(
      ctx,
      w,
      Expr([
        first,
        if (d < 0) Op.minus else Op.plus,
        ProductTerm([(e, f)], factor: d.abs()),
      ]),
      _linear(a * b + d * e, a * c + d * f),
      'two_singles',
      [a, b, c, d, e, f],
      simplify: true,
    );
  }

  /// `(ax + b)(cx + d)`.
  Question _double(QuestionContext ctx, int a, int b, int c, int d) {
    final w = StepWriter(ctx);
    final s = w.strings;
    final brackets = [(a, b), (c, d)];
    final expression = Expr([ProductTerm(brackets)]);
    if (brackets[0] == brackets[1]) {
      w.add(
        s.stepSquareBracket(),
        expression.equals(ProductTerm(brackets, writtenOut: true)),
      );
    }
    final middle = a * d + b * c;
    w
      ..add(
        s.stepMultiplyParts('first'),
        Expr([VarTerm(a), Op.times, VarTerm(c)])
            .equals(VarTerm(a * c, algebraVariable, true)),
      )
      ..add(
        s.stepMultiplyParts('outside'),
        Expr([VarTerm(a), Op.times, d]).equals(VarTerm(a * d)),
      )
      ..add(
        s.stepMultiplyParts('inside'),
        Expr([b, Op.times, VarTerm(c)]).equals(VarTerm(b * c)),
      )
      ..add(
        s.stepMultiplyParts('last'),
        Expr([b, Op.times, d]).equals(b * d),
      )
      ..add(
        s.stepCollectTerms(algebraVariable),
        Expr(sumTokens([(a * d, 1), (b * c, 1)]))
            .equals(middle == 0 ? 0 : VarTerm(middle)),
      );
    return _question(
      ctx,
      w,
      expression,
      QuadraticExpressionAnswer(a * c, middle, b * d),
      'double',
      [a, b, c, d],
      simplify: true,
    );
  }

  static List<int> _numbers(Question question) =>
      (question.metadata['numbers']! as List).cast<int>();

  /// Mistake-based distractors (spec §9, D97), the most instructive first,
  /// then the others in a seeded order.
  ///
  /// - One bracket: only the first part multiplied; then the wrong sign,
  ///   and adding instead of multiplying.
  /// - Two brackets to simplify: the second bracket's sign mistake (`−2 ×
  ///   −4` as −8); then only the first part of each multiplied, and the
  ///   second bracket added when it is taken away.
  /// - Two brackets multiplied: only the first parts and the last parts
  ///   multiplied, so the middle is missing (for `(x + 7)(x − 7)`, a middle
  ///   that should have gone); then wrong signs, and the middle and last
  ///   numbers mixed up.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final n = _numbers(question);
    final Answer first;
    final List<Answer> rest;
    switch (question.metadata['kind']) {
      case 'single':
        final [a, b, c] = n;
        first = _linear(a * b, c);
        rest = [
          _linear(a * b, -a * c),
          _linear(a * b, a + c),
          _linear(a + b, a * c),
          _linear(b, a * c),
        ];
      case 'single_x':
        final [a, b, c] = n;
        first = QuadraticExpressionAnswer(a * b, 0, c);
        rest = [
          QuadraticExpressionAnswer(a * b, c, 0),
          QuadraticExpressionAnswer(a * b, -a * c, 0),
          QuadraticExpressionAnswer(a * b, 0, a * c),
          QuadraticExpressionAnswer(a + b, a * c, 0),
        ];
      case 'two_singles':
        final [a, b, c, d, e, f] = n;
        final (x, k) = (a * b + d * e, a * c + d * f);
        first = _linear(x, a * c - d * f);
        rest = [
          _linear(x, c + (d < 0 ? -f : f)),
          _linear(x, a * c + (d < 0 ? -f : f)),
          _linear(a * b + d.abs() * e, k),
          _linear(x, -k),
          if (a * b - d * e > 0) _linear(a * b - d * e, a * c - d * f),
        ];
      default:
        final [a, b, c, d] = n;
        final (x2, x, k) = (a * c, a * d + b * c, b * d);
        QuadraticExpressionAnswer made(int x, int k) =>
            QuadraticExpressionAnswer(x2, x, k);
        if (x == 0) {
          first = made(2 * b, k);
          rest = [
            made(0, -k),
            made(-2 * b, k),
            made(2 * b, -k),
            made(0, 2 * b),
          ];
        } else {
          first = made(0, k);
          rest = [
            made(x, -k),
            made(-x, k),
            made(k, x),
            made(a * d - b * c, k),
            made(x, b + d),
            made(b + d, k),
          ];
        }
    }
    ctx.rng.shuffle(rest);
    return [first, ...rest];
  }

  /// Puts numbers in place of x on both sides: two expressions like these
  /// that agree for four values are the same.
  @override
  bool verify(Question question) {
    final n = _numbers(question);
    final answer = question.answer;
    for (final x in const [-3, 0, 1, 10]) {
      final expected = switch (question.metadata['kind']) {
        'single' => n[0] * (n[1] * x + n[2]),
        'single_x' => n[0] * x * (n[1] * x + n[2]),
        'two_singles' => n[0] * (n[1] * x + n[2]) + n[3] * (n[4] * x + n[5]),
        'double' => (n[0] * x + n[1]) * (n[2] * x + n[3]),
        _ => null,
      };
      final value = switch (answer) {
        LinearExpressionAnswer(:final coefficient, :final constant) =>
          coefficient * x + constant,
        QuadraticExpressionAnswer(:final a, :final b, :final c) =>
          a * x * x + b * x + c,
        _ => null,
      };
      if (value == null || value != expected) return false;
    }
    return true;
  }
}
