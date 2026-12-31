import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import '../utils/fraction.dart';
import '../utils/number_utils.dart';
import 'algebra.dart';
import 'expression.dart';

/// Quadratic equations questions (spec §8, D101).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | `x² = 49`, `x² + 5 = 41` and `(x − 2)(x + 5) = 0` |
/// | Medium | Factorising to solve `x² + 5x + 6 = 0` or `x² − 4x = 0` |
/// | Hard | A number in front of x², an equation to rearrange first, and the quadratic formula, to 2 decimal places |
///
/// Every answer is a [SolutionsAnswer] with every solution. Solutions are
/// often negative, whatever `allowNegatives` says.
///
/// The metadata keeps `kind` (`square`, `brackets`, `no_constant`,
/// `factorise`, `rearrange` or `formula`) and the numbers `a`, `b` and `c`
/// of `ax² + bx + c = 0`.
final class QuadraticEquationsGenerator extends QuestionGenerator {
  /// Creates a quadratic equations generator.
  const QuadraticEquationsGenerator();

  @override
  TopicKey get topic => Topic.quadraticEquations;

  @override
  bool get alwaysUsesNegatives => true;

  /// Zero alone is never the solution.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeQuadraticEquations(difficulty);

  /// How many decimal places the formula's answers are rounded to.
  static const int _places = 2;

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    switch (ctx.difficulty) {
      case Difficulty.easy:
        return rng.nextBool() ? _square(ctx) : _brackets(ctx);
      case Difficulty.medium:
        if (rng.nextInt(4) == 0) return _noConstant(ctx);
        return _factorise(ctx, _factors(ctx, 1), rearrange: false);
      case Difficulty.hard:
        final i = rng.nextInt(10);
        if (i < 4) return _formula(ctx);
        return i < 7
            ? _factorise(ctx, _factors(ctx, 1), rearrange: true)
            : _factorise(
                ctx,
                _factors(ctx, rng.pick(const [2, 3, 5])),
                rearrange: false,
              );
    }
  }

  /// Two brackets for a quadratic with an x part.
  static Factors _factors(QuestionContext ctx, int p) => ctx.retry(
        () {
          final q = signedUpTo(ctx, p == 1 ? 10 : 7);
          final s = signedUpTo(ctx, p == 1 ? 10 : 7);
          return isFinished(p, q) && p * s + q != 0 ? (p: p, q: q, s: s) : null;
        },
        what: 'a quadratic that factorises',
      );

  static Question _question(
    QuestionContext ctx,
    StepWriter w,
    String kind,
    Expr equation,
    (int, int, int) numbers,
    SolutionsAnswer answer,
  ) {
    final s = ctx.strings;
    final (a, b, c) = numbers;
    final rounded = answer.decimalPlaces != null;
    w.add(s.stepSolutionsAre(answer.displayWith(s), rounded: rounded));
    final shown = equation.plain(s);
    return ctx.question(
      prompt:
          rounded ? s.promptSolveRounded(shown, _places) : s.promptSolve(shown),
      latex: ctx.includeLatex ? equation.latex(s) : null,
      answer: answer,
      steps: w.steps,
      metadata: {'kind': kind, 'a': a, 'b': b, 'c': c},
    );
  }

  static SolutionsAnswer _whole(List<int> values) =>
      SolutionsAnswer([for (final v in values) Fraction.whole(v)]);

  /// `x² = 49`, or half the time `x² + 5 = 54` or `x² − 5 = 44`.
  Question _square(QuestionContext ctx) {
    final rng = ctx.rng;
    final w = StepWriter(ctx);
    final s = w.strings;
    final root = rng.nextIntInRange(2, 12);
    final (added, total) = rng.nextInt(4) == 0
        ? (0, root * root)
        : ctx.retry(
            () {
              final added = signedUpTo(ctx, 20);
              final total = root * root + added;
              return total > 0 ? (added, total) : null;
            },
            what: 'a number to add',
          );
    final square = VarTerm(1, algebraVariable, true);
    if (added != 0) {
      w.add(
        added > 0
            ? s.stepSubtractFromBothSides(w.n(added))
            : s.stepAddToBothSides(w.n(-added)),
        Expr([square]).equals(root * root),
      );
    }
    w.add(
      s.stepSquareRootBothSides(),
      Expr([RootTerm(root * root, 2)]).equals(root),
    );
    return _question(
      ctx,
      w,
      'square',
      Expr([
        ...sumTokens([(1, 2), (added, 0)]),
        Op.equals,
        total
      ]),
      (1, 0, -root * root),
      _whole([root, -root]),
    );
  }

  /// Writes the steps from brackets that multiply to make 0 to a solution
  /// from each, and returns the solutions.
  static List<Fraction> _solveBrackets(
      StepWriter w, List<(int, int)> brackets) {
    final s = w.strings;
    w.add(s.stepProductIsZero());
    final solutions = <Fraction>[];
    for (final (a, b) in brackets) {
      final solution = Fraction(-b, a);
      if (solutions.contains(solution)) continue;
      solutions.add(solution);
      w.add(
        s.stepPartIsZero(
          Expr([
            ...sumTokens([(a, 1), (b, 0)]),
            Op.equals,
            0
          ]).plain(s),
          SolutionsAnswer([solution]).displayWith(s),
        ),
      );
    }
    return solutions;
  }

  /// `(x − 2)(x + 5) = 0`.
  Question _brackets(QuestionContext ctx) {
    final w = StepWriter(ctx);
    final (q, s) = ctx.retry(
      () {
        final q = signedUpTo(ctx, 10);
        final s = signedUpTo(ctx, 10);
        return q == s ? null : (q, s);
      },
      what: 'two brackets',
    );
    final brackets = [(1, q), (1, s)];
    return _question(
      ctx,
      w,
      'brackets',
      Expr([ProductTerm(brackets)]).equals(0),
      (1, q + s, q * s),
      SolutionsAnswer(_solveBrackets(w, brackets)),
    );
  }

  /// `x² − 4x = 0` or `3x² + 12x = 0`.
  Question _noConstant(QuestionContext ctx) {
    final w = StepWriter(ctx);
    final s = w.strings;
    final k = ctx.rng.nextIntInRange(1, 5);
    final q = signedUpTo(ctx, 12);
    addCommonFactorSteps(w, k, k * q, factor: k, withVariable: true);
    final product = ProductTerm([(1, q)], factor: k, timesVariable: true);
    w.add(
      s.stepWriteBrackets(Expr([product]).equals(0).plain(s)),
      Expr([product]).equals(0),
    );
    final other = _solveBrackets(w, [(1, q)]).single;
    w.add(
      s.stepVariableIsZero(algebraVariable, _whole([0]).displayWith(s)),
    );
    return _question(
      ctx,
      w,
      'no_constant',
      Expr([...quadraticTokens(k, k * q, 0), Op.equals, 0]),
      (k, k * q, 0),
      SolutionsAnswer([Fraction.zero, other]),
    );
  }

  /// A quadratic to factorise, first moved to one side when [rearrange].
  Question _factorise(
    QuestionContext ctx,
    Factors f, {
    required bool rearrange,
  }) {
    final w = StepWriter(ctx);
    final s = w.strings;
    final (a, b, c) = expandFactors(f);
    final standard = Expr([...quadraticTokens(a, b, c), Op.equals, 0]);
    final Expr equation;
    if (!rearrange) {
      equation = standard;
    } else {
      equation = ctx.rng.nextBool()
          ? Expr([...quadraticTokens(a, b, 0), Op.equals, -c])
          : Expr([
              ...quadraticTokens(a, 0, 0),
              Op.equals,
              // 21 − 4x, not −4x + 21.
              ...sumTokens(
                b > 0 && c < 0 ? [(-c, 0), (-b, 1)] : [(-b, 1), (-c, 0)],
              ),
            ]);
      w.add(s.stepMakeOneSideZero(), standard);
    }
    addQuadraticFactorSteps(w, f);
    final product = Expr([ProductTerm(bracketsOf(f))]).equals(0);
    w.add(s.stepWriteBrackets(product.plain(s)), product);
    return _question(
      ctx,
      w,
      rearrange ? 'rearrange' : 'factorise',
      equation,
      (a, b, c),
      SolutionsAnswer(_solveBrackets(w, bracketsOf(f))),
    );
  }

  /// The largest whole number whose square is at most [n].
  static int _wholeRoot(int n) {
    if (n < 2) return n;
    var x = n;
    var next = (x + 1) ~/ 2;
    while (next < x) {
      x = next;
      next = (x + n ~/ x) ~/ 2;
    }
    return x;
  }

  static const int _million = 1000000;

  /// `(start ± √d) ÷ over` × 10^[places], rounded to a whole number (or cut
  /// off when [cut]), using [root], √d × 1,000,000 cut to a whole number.
  static int _value(
    int start,
    int root,
    int over, {
    required bool plus,
    required int scale,
    bool cut = false,
  }) {
    final top = start * _million + (plus ? root : -root);
    final bottom = over * (_million ~/ scale);
    final size =
        cut ? top.abs() ~/ bottom : (2 * top.abs() + bottom) ~/ (2 * bottom);
    return top < 0 ? -size : size;
  }

  /// Both values of `(start ± √d) ÷ over` rounded to 2 decimal places, or
  /// `null` when they are the same or one is 0, or √d is not needed to more
  /// places to be sure of the rounding.
  static SolutionsAnswer? _roots(int start, int d, int over) {
    final root = _wholeRoot(d * _million * _million);
    final values = <int>{};
    for (final plus in const [true, false]) {
      final value = _value(start, root, over, plus: plus, scale: 100);
      if (value == 0 ||
          value != _value(start, root + 1, over, plus: plus, scale: 100)) {
        return null;
      }
      values.add(value);
    }
    return values.length < 2
        ? null
        : SolutionsAnswer(
            [for (final v in values) Fraction(v, 100)],
            decimalPlaces: _places,
          );
  }

  static bool _isSquare(int n) {
    final root = _wholeRoot(n);
    return root * root == n;
  }

  Question _formula(QuestionContext ctx) {
    final rng = ctx.rng;
    final w = StepWriter(ctx);
    final s = w.strings;
    final (a, b, c, d, answer) = ctx.retry(
      () {
        final a = rng.nextIntInRange(1, 4);
        final b = signedUpTo(ctx, 9);
        final c = signedUpTo(ctx, 9);
        final d = b * b - 4 * a * c;
        if (d <= 0 || _isSquare(d) || gcd(gcd(a, b), c) != 1) return null;
        final answer = _roots(-b, d, 2 * a);
        return answer == null ? null : (a, b, c, d, answer);
      },
      what: 'an equation for the formula',
    );
    final root = _wholeRoot(d * _million * _million);
    w
      ..add(s.stepQuadraticFormula(w.n(a), w.n(b), w.n(c)))
      ..add(
        s.stepDiscriminant(),
        Expr([PowerTerm(b, 2), Op.minus, 4, Op.times, a, Op.times, c])
            .equals(d),
      );
    for (final plus in const [false, true]) {
      w.add(
        s.stepFormulaRoot(plus ? 'plus' : 'minus'),
        Expr([
          Op.open,
          -b,
          if (plus) Op.plus else Op.minus,
          RootTerm(d, 2),
          Op.close,
          Op.divide,
          2 * a,
        ]).equals(
          DecimalTerm(
            _value(-b, root, 2 * a, plus: plus, scale: 1000, cut: true),
            3,
            continues: true,
          ),
        ),
      );
    }
    return _question(
      ctx,
      w,
      'formula',
      Expr([...quadraticTokens(a, b, c), Op.equals, 0]),
      (a, b, c),
      answer,
    );
  }

  static (int, int, int) _numbers(Question question) {
    final m = question.metadata;
    return (m['a']! as int, m['b']! as int, m['c']! as int);
  }

  /// Mistake-based distractors (spec §9, D101), the most instructive first,
  /// then the others in a seeded order.
  ///
  /// - `x² = 49`: only the positive root; then halving, and the number
  ///   itself.
  /// - Brackets and factorising: the numbers in the brackets without
  ///   changing their signs; then one sign wrong, only one solution, and
  ///   with a number in front of x, not dividing by it or dividing the wrong
  ///   way up.
  /// - `x² − 4x = 0`: 0 forgotten; then the wrong sign.
  /// - The formula: b instead of −b; then only the root divided by 2a,
  ///   dividing by a, and the sign of 4ac wrong.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final correct = question.answer as SolutionsAnswer;
    final (a, b, c) = _numbers(question);
    final values = correct.values;
    SolutionsAnswer made(List<Fraction> v) =>
        SolutionsAnswer(v.toSet().toList());
    final SolutionsAnswer first;
    final List<SolutionsAnswer?> rest;
    switch (question.metadata['kind']) {
      case 'square':
        final root = values.last;
        first = made([root]);
        rest = [
          made([Fraction(-c, 2)]),
          made([Fraction(-c, 2), Fraction(c, 2)]),
          made([Fraction.whole(-c), Fraction.whole(c)]),
          made([-root]),
          made([Fraction.zero, root]),
        ];
      case 'no_constant':
        final other = values.firstWhere((v) => v != Fraction.zero);
        first = made([other]);
        rest = [
          made([Fraction.zero, -other]),
          made([other, -other]),
          made([-other]),
          if (a > 1) made([Fraction.zero, other * Fraction.whole(a)]),
          made([Fraction.one, other]),
        ];
      case 'formula':
        SolutionsAnswer flip(SolutionsAnswer s) => SolutionsAnswer(
              [for (final v in s.values) -v],
              decimalPlaces: _places,
            );
        final d = b * b - 4 * a * c;
        first = flip(correct);
        rest = [
          _roots(-2 * a * b, d, 2 * a),
          _roots(-b, d, a),
          if (a > 1) _roots(-b, d, 2),
          if (b * b + 4 * a * c case final wrong when wrong > 0)
            _roots(-b, wrong, 2 * a),
          _roots(-b, d, 1),
        ];
      default:
        final [x, ...others] = values;
        final y = others.firstOrNull ?? x;
        first = made([-x, -y]);
        rest = [
          made([-x, y]),
          made([x, -y]),
          if (x != y) ...[
            made([x]),
            made([y]),
          ],
          if (a > 1) ...[
            made([for (final v in values) Fraction.whole(v.numerator)]),
            made([
              for (final v in values) v.isWhole ? v : Fraction.one / v,
            ]),
          ],
          if (a == 1 && b != c) made([Fraction.whole(b), Fraction.whole(c)]),
        ];
    }
    ctx.rng.shuffle(rest);
    return [
      for (final s in [first, ...rest])
        if (s != null && s != correct) s,
    ];
  }

  /// Puts each solution back into the equation. A rounded one must have the
  /// true solution within half of its last place.
  @override
  bool verify(Question question) {
    final answer = question.answer;
    if (answer is! SolutionsAnswer) return false;
    final (a, b, c) = _numbers(question);
    Fraction at(Fraction x) =>
        Fraction.whole(a) * x * x + Fraction.whole(b) * x + Fraction.whole(c);
    final d = b * b - 4 * a * c;
    if (d < 0 || answer.values.length != (d == 0 ? 1 : 2)) return false;
    final half = Fraction(1, 200);
    return answer.values.every(
      (x) => answer.decimalPlaces == null
          ? at(x) == Fraction.zero
          : (at(x - half) * at(x + half)).isNegative,
    );
  }
}
