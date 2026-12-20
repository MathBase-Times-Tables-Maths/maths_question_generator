import 'package:meta/meta.dart';

import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Order of operations (spec §8, D35, D38, D40, D41).
///
/// | Difficulty | Expressions |
/// |---|---|
/// | Easy | `a ± b × c` or `a ± b ÷ c`: numbers 1–12, × and ÷ facts up to 12 × 12, answers 0–100 |
/// | Medium | three operations with one pair of brackets, such as `(a + b) × c − d`: numbers 1–20, answers 0–200 |
/// | Hard | five or six operations with nested brackets and a power, such as `((a − b) × c + d²) ÷ e`: every value within ±1,000 |
///
/// Expressions are built forwards as trees. Every division is exact by
/// construction: the dividend is the divisor's value times a chosen
/// quotient (D35). Without `allowNegatives` every intermediate result is at
/// least 0; with it, numbers below easy may be negative and results range
/// below 0 too.
///
/// The expression is stored as ASCII tokens in the `tokens` metadata, for
/// example `[2, '*', '(', 3, '+', 4, ')', '-', 5]`, with `'^'` for a power,
/// and [verify] evaluates them independently.
final class OrderOfOperationsGenerator extends QuestionGenerator {
  /// Creates an order-of-operations generator.
  const OrderOfOperationsGenerator();

  @override
  TopicKey get topic => Topic.orderOfOperations;

  /// A negative choice is offered only when the expression has a negative
  /// number in it, gives a negative result on the way, or has a negative
  /// answer.
  @override
  bool negativeAnswersPossible(Question question) {
    final answer = question.answer;
    return question.metadata['negative'] == true ||
        (answer is IntegerAnswer && answer.value < 0);
  }

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeOrderOfOperations(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final negatives = ctx.allowNegatives;
    final (maxLeaf, minResult, maxResult) = switch (ctx.difficulty) {
      Difficulty.easy => (12, negatives ? -100 : 0, 100),
      Difficulty.medium => (20, negatives ? -200 : 0, 200),
      Difficulty.hard => (20, -1000, 1000),
    };

    // In hard questions one of the first three numbers is a power.
    var leaves = 0;
    var powerAt = -1;
    _Node leaf() {
      if (leaves++ == powerAt) {
        return rng.nextBool()
            ? _Pow(rng.nextIntInRange(2, 12), 2)
            : _Pow(rng.nextIntInRange(2, 5), 3);
      }
      final n = rng.nextIntInRange(1, maxLeaf);
      return _Num(
        negatives && ctx.difficulty != Difficulty.easy && rng.nextPercent(20)
            ? -n
            : n,
      );
    }

    _Node fact() => _Num(rng.nextIntInRange(2, 12));
    _Node plusOrMinus(_Node left, _Node right) =>
        _Bin(rng.nextBool() ? _BinOp.add : _BinOp.subtract, left, right);
    // Multiplies by [bracket] or divides an exact multiple of it by it.
    _Node timesOrDivide(_Node bracket, _Node Function() other) {
      switch (rng.nextIntInRange(0, 2)) {
        case 0:
          return _Bin(_BinOp.multiply, bracket, other());
        case 1:
          return _Bin(_BinOp.multiply, other(), bracket);
        default:
          final q = rng.nextIntInRange(2, 10);
          return _Bin(_BinOp.divide, _Num(bracket.value * q), bracket);
      }
    }

    _Node plusOrMinusEitherSide(_Node node, _Node Function() other) =>
        rng.nextBool()
            ? plusOrMinus(node, other())
            : plusOrMinus(other(), node);

    final tree = ctx.retry(
      () {
        leaves = 0;
        powerAt =
            ctx.difficulty == Difficulty.hard ? rng.nextIntInRange(0, 2) : -1;
        final _Node tree;
        switch (ctx.difficulty) {
          case Difficulty.easy:
            final b = fact();
            final high = rng.nextBool()
                ? _Bin(_BinOp.multiply, b, fact())
                : _Bin(_BinOp.divide, _Num(b.value * fact().value), b);
            tree = plusOrMinus(leaf(), high);
          case Difficulty.medium:
            final inner = plusOrMinus(leaf(), leaf());
            if (inner.value == 0) return null;
            tree = plusOrMinusEitherSide(timesOrDivide(inner, leaf), leaf);
          case Difficulty.hard:
            final inner = plusOrMinus(leaf(), leaf());
            if (inner.value == 0) return null;
            final middle =
                plusOrMinusEitherSide(timesOrDivide(inner, leaf), leaf);
            if (middle.value == 0) return null;
            final outer = timesOrDivide(middle, leaf);
            tree = rng.nextBool() ? plusOrMinusEitherSide(outer, leaf) : outer;
        }
        // Easy and medium limit the results; a dividend such as the 144 in
        // 144 ÷ 12 may be larger (D40). Hard limits every value.
        final values =
            ctx.difficulty == Difficulty.hard ? tree.values : tree.results;
        if (values.any((v) => v < minResult || v > maxResult)) return null;
        if (!negatives && tree.values.any((v) => v < 0)) return null;
        return tree;
      },
      what: 'an expression with results in range',
    );

    final s = ctx.strings;
    final answer = tree.value;
    final original = Expr(tree.tokens());
    final w = StepWriter(ctx);
    var current = tree;
    while (current is! _Num) {
      final next = current.nextStep();
      final calc = next.node.calculation();
      final text = calc.plain(s);
      final explanation = switch (next.node) {
        _ when next.bracketed => s.stepInsideBrackets(text),
        _Pow() => s.stepPower(text),
        _Bin(:final op) when op.precedence == 2 => s.stepMultiplyOrDivide(text),
        _ => s.stepAddOrSubtract(text),
      };
      current = current.replace(next.node, _Num(next.node.value));
      w.add(explanation, Expr(current.tokens()));
    }
    w.so(original.equals(answer));

    return ctx.question(
      prompt: s.promptCalculate(original.plain(s)),
      latex: ctx.includeLatex ? original.latex(s) : null,
      answer: IntegerAnswer(answer),
      steps: w.steps,
      metadata: {
        'tokens': tree.asciiTokens(),
        if (tree.values.any((v) => v < 0)) 'negative': true,
      },
    );
  }

  /// Mistake-based distractors (spec §9, D38): working left to right
  /// (respecting brackets), ignoring the brackets, working out a power as
  /// a multiplication, sign error, digit swap, place-value error and off by
  /// one. A mistake that leads to an inexact division is skipped.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final tokens = _tokens(question);
    final answer = (question.answer as IntegerAnswer).value;
    return integerCandidates([
      evaluateTokens(tokens, leftToRight: true),
      if (tokens.contains('('))
        evaluateTokens(tokens.where((t) => t != '(' && t != ')').toList()),
      if (tokens.contains('^')) evaluateTokens(tokens, powerAsTimes: true),
      evaluateTokens(tokens, lettersInOrder: true),
      stoppedOneStepEarly(tokens),
      signError(answer),
      digitSwap(answer),
      placeValueError(answer),
      offByOne(answer, ctx.rng),
    ]);
  }

  @override
  bool verify(Question question) {
    final answer = question.answer;
    return answer is IntegerAnswer &&
        answer.unit == null &&
        answer.variable == null &&
        evaluateTokens(_tokens(question)) == answer.value;
  }

  /// Stopped one step early (D86): the value just before the last
  /// operation, so 6 + 33 ÷ 3 → 11 and 9 × (9 + 1) + 16 → 90. The last
  /// operation is the rightmost + or − outside brackets or, when there is
  /// none, the rightmost × or ÷; the value is that of its right-hand side,
  /// or of its left-hand side when the right is a single number. Returns
  /// `null` when both sides are single numbers or the tokens are malformed.
  @visibleForTesting
  static int? stoppedOneStepEarly(List<Object> tokens) {
    int? split;
    for (final ops in const [
      ['+', '-'],
      ['*', '/'],
    ]) {
      var depth = 0;
      for (var i = 0; i < tokens.length; i++) {
        final t = tokens[i];
        if (t == '(') depth++;
        if (t == ')') depth--;
        if (depth == 0 && ops.contains(t)) split = i;
      }
      if (split != null) break;
    }
    if (split == null) return null;
    final left = tokens.sublist(0, split);
    final right = tokens.sublist(split + 1);
    if (right.length > 1) return evaluateTokens(right);
    if (left.length > 1) return evaluateTokens(left);
    return null;
  }

  static List<Object> _tokens(Question question) =>
      (question.metadata['tokens']! as List<Object>);

  /// Evaluates ASCII expression [tokens] (whole numbers, `+ - * / ^ ( )`)
  /// with the usual order of operations, or `null` if they are malformed
  /// or a division is not exact.
  ///
  /// With [leftToRight], `+ − × ÷` are worked out from left to right with
  /// no precedence (brackets and powers still come first). With
  /// [powerAsTimes], `b ^ e` is worked out as `b × e`. With
  /// [lettersInOrder], the letters of PEMDAS are taken strictly in order
  /// (D86): multiplication before division and addition before subtraction,
  /// instead of each pair from left to right, so 12 ÷ 2 × 3 → 12 ÷ 6 = 2
  /// and 10 − 2 + 3 → 10 − 5 = 5.
  static int? evaluateTokens(
    List<Object> tokens, {
    bool leftToRight = false,
    bool powerAsTimes = false,
    bool lettersInOrder = false,
  }) {
    final parser = _Parser(tokens, leftToRight, powerAsTimes, lettersInOrder);
    try {
      final value = parser.expression();
      return parser.atEnd ? value : null;
    } on _Invalid {
      return null;
    }
  }
}

final class _Invalid implements Exception {
  const _Invalid();
}

final class _Parser {
  _Parser(
      this.tokens, this.leftToRight, this.powerAsTimes, this.lettersInOrder);

  final List<Object> tokens;
  final bool leftToRight;
  final bool powerAsTimes;
  final bool lettersInOrder;
  int _i = 0;

  bool get atEnd => _i == tokens.length;

  Object? get _peek => atEnd ? null : tokens[_i];

  Object _take() => atEnd ? throw const _Invalid() : tokens[_i++];

  int expression() {
    if (leftToRight) {
      var value = factor();
      while (const ['+', '-', '*', '/'].contains(_peek)) {
        value = _apply(value, _take(), factor());
      }
      return value;
    }
    if (lettersInOrder) {
      // Addition before subtraction: a − b + c is a − (b + c).
      var value = _sum();
      while (_peek == '-') {
        _take();
        value -= _sum();
      }
      return value;
    }
    var value = term();
    while (_peek == '+' || _peek == '-') {
      value = _apply(value, _take(), term());
    }
    return value;
  }

  int _sum() {
    var value = term();
    while (_peek == '+') {
      _take();
      value += term();
    }
    return value;
  }

  int term() {
    if (lettersInOrder) {
      // Multiplication before division: a ÷ b × c is a ÷ (b × c).
      var value = _product();
      while (_peek == '/') {
        value = _apply(value, _take(), _product());
      }
      return value;
    }
    var value = factor();
    while (_peek == '*' || _peek == '/') {
      value = _apply(value, _take(), factor());
    }
    return value;
  }

  int _product() {
    var value = factor();
    while (_peek == '*') {
      _take();
      value *= factor();
    }
    return value;
  }

  int factor() {
    final base = atom();
    if (_peek != '^') return base;
    _take();
    final exponent = _take();
    if (exponent is! int || exponent < 2 || exponent > 3) {
      throw const _Invalid();
    }
    if (powerAsTimes) return base * exponent;
    var value = 1;
    for (var k = 0; k < exponent; k++) {
      value *= base;
    }
    return value;
  }

  int atom() {
    final t = _take();
    if (t is int) return t;
    if (t != '(') throw const _Invalid();
    final value = expression();
    if (_take() != ')') throw const _Invalid();
    return value;
  }

  static int _apply(int a, Object op, int b) => switch (op) {
        '+' => a + b,
        '-' => a - b,
        '*' => a * b,
        '/' when b != 0 && a % b == 0 => a ~/ b,
        _ => throw const _Invalid(),
      };
}

enum _BinOp {
  add(Op.plus, '+', 1),
  subtract(Op.minus, '-', 1),
  multiply(Op.times, '*', 2),
  divide(Op.divide, '/', 2);

  const _BinOp(this.op, this.ascii, this.precedence);

  final Op op;
  final String ascii;
  final int precedence;

  int apply(int a, int b) => switch (this) {
        add => a + b,
        subtract => a - b,
        multiply => a * b,
        divide when b != 0 && a % b == 0 => a ~/ b,
        divide => throw StateError('$a ÷ $b is not exact'),
      };
}

/// The next operation to work out, and how many brackets it is inside.
typedef _Step = ({
  _Node node,
  int bracketDepth,
  int precedence,
  bool bracketed,
});

/// A node of an expression tree. Nodes are compared by identity.
sealed class _Node {
  /// The value; every division in the tree is exact.
  int get value;

  /// How tightly the node binds: a number or power binds tightest.
  int get precedence => 3;

  /// Every value in the tree, the numbers and each operation's result.
  List<int> get values;

  /// The answer and each operation's result inside the tree, but not the
  /// numbers written in it.
  List<int> get results;

  /// This tree with [target] replaced by [replacement].
  _Node replace(_Node target, _Node replacement);

  /// The tokens for an [Expr], with the brackets the tree needs.
  List<Object> tokens();

  /// The tokens for the `tokens` metadata.
  List<Object> asciiTokens();

  /// The calculation for this single operation, such as `3 × 4 = 12`.
  Expr calculation() => throw StateError('a number is not an operation');

  /// Adds the ready operations (whose inputs are numbers) to [out], left to
  /// right; [depth] counts the brackets around this node, and [bracketed]
  /// tells whether this node itself is in brackets.
  void _ready(int depth, List<_Step> out, {required bool bracketed});

  /// The operation to work out next (D41): the deepest in brackets, then
  /// powers, then × and ÷, then + and −; leftmost first within a level.
  _Step nextStep() {
    final ready = <_Step>[];
    _ready(0, ready, bracketed: false);
    var best = ready.first;
    for (final step in ready.skip(1)) {
      if (step.bracketDepth > best.bracketDepth ||
          (step.bracketDepth == best.bracketDepth &&
              step.precedence > best.precedence)) {
        best = step;
      }
    }
    return best;
  }
}

final class _Num extends _Node {
  _Num(this.value);

  @override
  final int value;

  @override
  List<int> get values => [value];

  @override
  List<int> get results => const [];

  @override
  _Node replace(_Node target, _Node replacement) =>
      identical(this, target) ? replacement : this;

  @override
  List<Object> tokens() => [value];

  @override
  List<Object> asciiTokens() => [value];

  @override
  void _ready(int depth, List<_Step> out, {required bool bracketed}) {}
}

final class _Pow extends _Node {
  _Pow(this.base, this.exponent);

  final int base;
  final int exponent;

  @override
  int get value {
    var v = 1;
    for (var k = 0; k < exponent; k++) {
      v *= base;
    }
    return v;
  }

  @override
  List<int> get values => [base, value];

  @override
  List<int> get results => [value];

  @override
  _Node replace(_Node target, _Node replacement) =>
      identical(this, target) ? replacement : this;

  @override
  List<Object> tokens() => [PowerTerm(base, exponent)];

  @override
  List<Object> asciiTokens() => [base, '^', exponent];

  @override
  Expr calculation() => Expr([PowerTerm(base, exponent), Op.equals, value]);

  @override
  void _ready(int depth, List<_Step> out, {required bool bracketed}) =>
      out.add((
        node: this,
        bracketDepth: depth,
        precedence: 3,
        bracketed: bracketed,
      ));
}

final class _Bin extends _Node {
  _Bin(this.op, this.left, this.right)
      : value = op.apply(left.value, right.value);

  final _BinOp op;
  final _Node left;
  final _Node right;

  @override
  final int value;

  @override
  int get precedence => op.precedence;

  /// A left child binding less tightly, or a right child binding no more
  /// tightly, goes in brackets.
  bool get _bracketLeft => left.precedence < precedence;
  bool get _bracketRight => right.precedence <= precedence;

  @override
  List<int> get values => [...left.values, ...right.values, value];

  @override
  List<int> get results => [...left.results, ...right.results, value];

  @override
  _Node replace(_Node target, _Node replacement) {
    if (identical(this, target)) return replacement;
    final l = left.replace(target, replacement);
    final r = right.replace(target, replacement);
    return identical(l, left) && identical(r, right) ? this : _Bin(op, l, r);
  }

  static List<Object> _wrap(List<Object> tokens, Object open, Object close,
          {required bool when}) =>
      when ? [open, ...tokens, close] : tokens;

  @override
  List<Object> tokens() => [
        ..._wrap(left.tokens(), Op.open, Op.close, when: _bracketLeft),
        op.op,
        ..._wrap(right.tokens(), Op.open, Op.close, when: _bracketRight),
      ];

  @override
  List<Object> asciiTokens() => [
        ..._wrap(left.asciiTokens(), '(', ')', when: _bracketLeft),
        op.ascii,
        ..._wrap(right.asciiTokens(), '(', ')', when: _bracketRight),
      ];

  @override
  Expr calculation() =>
      Expr([left.value, op.op, right.value, Op.equals, value]);

  @override
  void _ready(int depth, List<_Step> out, {required bool bracketed}) {
    if (left is _Num && right is _Num) {
      out.add((
        node: this,
        bracketDepth: depth,
        precedence: precedence,
        bracketed: bracketed,
      ));
      return;
    }
    left._ready(
      _bracketLeft ? depth + 1 : depth,
      out,
      bracketed: _bracketLeft,
    );
    right._ready(
      _bracketRight ? depth + 1 : depth,
      out,
      bracketed: _bracketRight,
    );
  }
}
