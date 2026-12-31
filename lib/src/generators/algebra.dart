/// What the algebra topics share: writing polynomials in x, and the steps
/// for factorising them (spec D97–D101).
library;

import '../core/question_context.dart';
import '../utils/number_utils.dart';
import 'expression.dart';

/// The letter in every algebra question.
const String algebraVariable = 'x';

/// [terms] added together as [Expr] tokens: each is a number and how many
/// times x is multiplied (0, 1 or 2), so `(2, 2), (−3, 1), (0, 0)` is
/// `2x² − 3x`. Terms that are 0 are left out; nothing left is `0`.
List<Object> sumTokens(List<(int value, int power)> terms) {
  final tokens = <Object>[];
  for (final (value, power) in terms) {
    if (value == 0) continue;
    final first = tokens.isEmpty;
    final shown = first ? value : value.abs();
    if (!first) tokens.add(value < 0 ? Op.minus : Op.plus);
    tokens.add(
      power == 0 ? shown : VarTerm(shown, algebraVariable, power == 2),
    );
  }
  return tokens.isEmpty ? [0] : tokens;
}

/// `ax² + bx + c` as [Expr] tokens.
List<Object> quadraticTokens(int a, int b, int c) =>
    sumTokens([(a, 2), (b, 1), (c, 0)]);

/// The factors `(px + q)(x + s)` of a quadratic with no common factor.
typedef Factors = ({int p, int q, int s});

/// Expands [f] into the numbers of x², x and 1.
(int a, int b, int c) expandFactors(Factors f) =>
    (f.p, f.p * f.s + f.q, f.q * f.s);

/// [f] as the brackets of a product.
List<(int, int)> bracketsOf(Factors f) => [(f.p, f.q), (1, f.s)];

/// Writes the steps that turn `ax² + bx` or `ax + b` into a product: [a]
/// and [b] share the number [factor], and x when [withVariable].
void addCommonFactorSteps(
  StepWriter w,
  int a,
  int b, {
  required int factor,
  required bool withVariable,
}) {
  final s = w.strings;
  if (factor > 1) {
    w.add(s.stepCommonNumber(w.n(factor), w.n(a), w.n(b.abs())));
  }
  if (withVariable) w.add(s.stepCommonVariable(algebraVariable));
  final outside = withVariable ? VarTerm(factor) : factor;
  final power = withVariable ? 1 : 0;
  w
    ..add(
      s.stepDivideParts(Expr([outside]).plain(s)),
      Expr([
        ...sumTokens([(a, power + 1)]),
        Op.divide,
        outside,
      ]).equals(VarTerm(a ~/ factor)),
    )
    ..add(
      s.stepDivideSecondPart(),
      Expr([
        ...sumTokens([(b, power)]),
        Op.divide,
        outside,
      ]).equals(b ~/ factor),
    );
}

/// Writes the steps that factorise the quadratic made by [f], except the
/// closing one.
void addQuadraticFactorSteps(StepWriter w, Factors f) {
  final s = w.strings;
  final (a, b, c) = expandFactors(f);
  if (b == 0) return addSquaresSteps(w, 1, f.q.abs());
  final (m, n) = a == 1 ? (f.q, f.s) : (f.p * f.s, f.q);
  if (a != 1) {
    w.add(s.stepMultiplyEnds(), Expr([a, Op.times, c]).equals(a * c));
  }
  w
    ..add(s.stepFindTwoNumbers(w.n(a * c), w.n(b)))
    ..add(
      m == n
          ? s.stepSameNumberTwice(w.n(m))
          : s.stepTwoNumbersAre(w.n(m), w.n(n)),
      Expr([m, Op.plus, n]).equals(b),
    );
  if (a != 1) {
    // px² + qx + psx + qs = x(px + q) + s(px + q).
    w
      ..add(
        s.stepSplitMiddle(Expr([VarTerm(b)]).plain(s)),
        Expr(sumTokens([(a, 2), (f.q, 1), (f.p * f.s, 1), (c, 0)])),
      )
      ..add(
        s.stepFactorisePairs(),
        Expr([
          ProductTerm([(f.p, f.q)], timesVariable: true),
          if (f.s < 0) Op.minus else Op.plus,
          ProductTerm([(f.p, f.q)], factor: f.s.abs()),
        ]),
      );
  }
}

/// Writes the steps that factorise a difference of two squares,
/// `(root × x)² − k²`.
void addSquaresSteps(StepWriter w, int root, int k) {
  final s = w.strings;
  w
    ..add(
      s.stepDifferenceOfSquares(Expr([VarTerm(root)]).plain(s), w.n(k)),
      Expr([k, Op.times, k]).equals(k * k),
    )
    ..add(s.stepPlusAndMinus());
}

/// Whether [a] and [b] share no factor but 1, so nothing more can be taken
/// out of `(ax + b)`.
bool isFinished(int a, int b) => gcd(a, b) == 1;

/// A whole number from 1 to [max], negative half the time.
int signedUpTo(QuestionContext ctx, int max) {
  final size = ctx.rng.nextIntInRange(1, max);
  return ctx.rng.nextBool() ? size : -size;
}

/// The pairs of whole numbers that multiply to make [product], as
/// `(small, large)` in size, with every sign that works.
List<(int, int)> factorPairs(int product) => [
      for (var i = 1; i * i <= product.abs(); i++)
        if (product % i == 0) ...[
          (i, product ~/ i),
          (-i, -(product ~/ i)),
        ],
    ];
