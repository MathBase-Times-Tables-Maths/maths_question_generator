import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Linear equations in x (spec §8, D36, D37, D42–D44).
///
/// | Difficulty | Equations |
/// |---|---|
/// | Easy | `x + a = b` or `x − a = b`, with x and a from 1 to 20 and b ≥ 1 |
/// | Medium | `ax ± b = c`, with a from 2 to 10, x from 1 to 12, b from 1 to 30 and c ≥ 1 |
/// | Hard | `ax + b = cx + d`, with a ≠ c from 2 to 10, x from 1 to 12, b from 1 to 30 and d from 1 to 100 |
///
/// With `allowNegatives`, x is from −12 to 12 (never 0), and coefficients
/// and constants may be negative (about a quarter of the time each).
///
/// Every equation is stored as `ax + b = cx + d` in the `operands`
/// metadata `[a, b, c, d]` (c = 0 below hard). Answers are shown as `x = 5`.
final class LinearEquationsGenerator extends QuestionGenerator {
  /// Creates a linear-equations generator.
  const LinearEquationsGenerator();

  /// The variable in every equation (D44).
  static const String variable = 'x';

  @override
  TopicKey get topic => Topic.linearEquations;

  /// A negative choice is offered only when the equation or its answer
  /// has a negative number in it. The minus in `x − 5` or `3x = 2x − 7` is a
  /// subtraction and does not count; a negative x coefficient, or `= −7` on
  /// its own, does.
  @override
  bool negativeAnswersPossible(Question question) {
    final [a, _, c, d] = _operands(question);
    final answer = question.answer;
    return (answer is IntegerAnswer && answer.value < 0) ||
        a < 0 ||
        c < 0 ||
        (c == 0 && d < 0);
  }

  /// x is never 0.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeLinearEquations(difficulty);

  static List<int> _operands(Question question) =>
      (question.metadata['operands']! as List<Object>).cast<int>();

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final negatives = ctx.allowNegatives;
    int solution(int max) => negatives
        ? ctx.retry(
            () {
              final x = rng.nextIntInRange(-12, 12);
              return x == 0 ? null : x;
            },
            what: 'a non-zero x',
          )
        : rng.nextIntInRange(1, max);
    int signed(int value) => negatives && rng.nextPercent(25) ? -value : value;

    final (x, a, b, c, d) = ctx.retry(
      () {
        switch (ctx.difficulty) {
          case Difficulty.easy:
            final x = solution(20);
            final k = rng.nextIntInRange(1, 20);
            final b = rng.nextBool() ? k : -k;
            final d = x + b;
            if (!negatives && d < 1) return null;
            return (x, 1, b, 0, d);
          case Difficulty.medium:
            final x = solution(12);
            final a = signed(rng.nextIntInRange(2, 10));
            final k = rng.nextIntInRange(1, 30);
            final b = rng.nextBool() ? k : -k;
            final d = a * x + b;
            if (!negatives && d < 1) return null;
            return (x, a, b, 0, d);
          case Difficulty.hard:
            final x = solution(12);
            final a = signed(rng.nextIntInRange(2, 10));
            final c = signed(rng.nextIntInRange(2, 10));
            if (a == c) return null;
            final b = signed(rng.nextIntInRange(1, 30));
            final d = (a - c) * x + b;
            if (d == 0 || d > 100 || d < (negatives ? -100 : 1)) return null;
            return (x, a, b, c, d);
        }
      },
      what: 'an equation with numbers in range',
    );

    final s = ctx.strings;
    final equation = Expr([
      ..._side(a, b),
      Op.equals,
      ...(c == 0 ? [d] : _side(c, d)),
    ]);
    final w = StepWriter(ctx);
    // Collect the x terms on the side with the larger coefficient.
    var coefficient = a;
    var constant = d - b;
    if (c != 0) {
      final keepLeft = a > c;
      final moved = keepLeft ? c : a;
      final text = s.formatTerm(moved.abs(), variable);
      w.add(
        moved > 0
            ? s.stepSubtractFromBothSides(text)
            : s.stepAddToBothSides(text),
        keepLeft
            ? Expr([..._side(a - c, b), Op.equals, d])
            : Expr([b, Op.equals, ..._side(c - a, d)]),
      );
      coefficient = keepLeft ? a - c : c - a;
      constant = keepLeft ? d - b : b - d;
      final known = keepLeft ? b : d;
      final other = keepLeft ? d : b;
      w.add(
        known > 0
            ? s.stepSubtractFromBothSides(w.n(known))
            : s.stepAddToBothSides(w.n(-known)),
        Expr([
          VarTerm(coefficient, variable),
          Op.equals,
          other,
          if (known > 0) Op.minus else Op.plus,
          known.abs(),
          Op.equals,
          constant,
        ]),
      );
    } else {
      w.add(
        b > 0
            ? s.stepSubtractFromBothSides(w.n(b))
            : s.stepAddToBothSides(w.n(-b)),
        Expr([
          VarTerm(a, variable),
          Op.equals,
          d,
          if (b > 0) Op.minus else Op.plus,
          b.abs(),
          Op.equals,
          a * x,
        ]),
      );
    }
    if (coefficient != 1) {
      w.add(
        s.stepDivideBothSides(w.n(coefficient)),
        Expr([
          VarTerm(1, variable),
          Op.equals,
          constant,
          Op.divide,
          coefficient,
          Op.equals,
          x,
        ]),
      );
    }
    final answer = IntegerAnswer(x, variable: variable);
    final check = Expr([
      ..._substituted(a, x, b),
      Op.equals,
      a * x + b,
      if (c != 0) ...[Op.equals, ..._substituted(c, x, d)],
    ]);
    w.add(s.stepCheck(answer.displayWith(s), check.plain(s)), check);

    return ctx.question(
      prompt: s.promptSolve(equation.plain(s)),
      latex: ctx.includeLatex ? equation.latex(s) : null,
      answer: answer,
      steps: w.steps,
      metadata: {
        'operands': [a, b, c, d],
      },
    );
  }

  /// `ax + b` (or `ax − |b|`), as tokens.
  static List<Object> _side(int a, int b) => [
        VarTerm(a, variable),
        if (b > 0) Op.plus else Op.minus,
        b.abs(),
      ];

  /// `a × x + b` with x substituted, as tokens (`x + b` when a is 1).
  static List<Object> _substituted(int a, int x, int b) => [
        if (a != 1) ...[a, Op.times],
        x,
        if (b > 0) Op.plus else Op.minus,
        b.abs(),
      ];

  /// Mistake-based distractors (spec §9, D38): forgot to divide, moved a
  /// number without changing its sign (the wrong inverse operation), added
  /// the x terms instead of subtracting them, sign error, digit swap and off
  /// by one. The wrong inverse operation is either moving a number without
  /// changing its sign or multiplying instead of dividing. Divisions that do
  /// not come out whole are skipped.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final [a, b, c, d] = _operands(question);
    final x = (question.answer as IntegerAnswer).value;
    // The side the x terms are collected on, as in the steps.
    final keepLeft = c == 0 || a > c;
    final coefficient = keepLeft ? a - c : c - a;
    final constant = keepLeft ? d - b : b - d;
    int? divide(int n, int by) => by != 0 && n % by == 0 ? n ~/ by : null;
    return integerCandidates(
      [
        if (coefficient != 1) constant,
        divide(d + b, coefficient),
        if (coefficient != 1) constant * coefficient,
        if (c != 0) divide(constant, a + c),
        signError(x),
        digitSwap(x),
        offByOne(x, ctx.rng),
      ],
      variable: variable,
    );
  }

  @override
  bool verify(Question question) {
    final [a, b, c, d] = _operands(question);
    final answer = question.answer;
    return answer is IntegerAnswer &&
        answer.variable == variable &&
        a != c &&
        answer.value != 0 &&
        (a - c) * answer.value + b == d;
  }
}
