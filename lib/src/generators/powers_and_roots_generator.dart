import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Powers and roots questions (spec §8, D90).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | Squares of 2–12, cubes of 2–5 and square roots up to √144 |
/// | Medium | Higher powers up to 10,000, cube roots up to ∛1,000, and two powers or roots added or subtracted |
/// | Hard | The index laws, a missing power, order of operations with a power and a square root, and powers of 0 and 1 |
///
/// Every answer is a positive whole number ([IntegerAnswer]). The metadata
/// keeps `kind` and the numbers: `base` and `exponent` (`power`), `number`
/// (`square_root`, `cube_root`), `terms` and `operator` (`sum`), `base`,
/// `law` and `exponents` (`index_law`), `base` and `number`
/// (`missing_power`), or `form`, `operator` and `numbers`
/// (`order_of_operations`).
final class PowersAndRootsGenerator extends QuestionGenerator {
  /// Creates a powers and roots generator.
  PowersAndRootsGenerator();

  @override
  TopicKey get topic => Topic.powersAndRoots;

  /// Answers are never negative.
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero, but 0 is the usual wrong answer to `5⁰`.
  @override
  bool zeroAnswersPossible(Question question) =>
      question.metadata['kind'] == 'power' &&
      question.metadata['exponent'] == 0;

  /// 0 is by far the most common wrong answer to `5⁰`, so it is always
  /// offered there.
  @override
  bool alwaysOffersFirstCandidate(Question question) =>
      zeroAnswersPossible(question);

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describePowersAndRoots(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    switch (ctx.difficulty) {
      case Difficulty.easy:
        // Every square, cube and square root is equally likely.
        final i = rng.nextInt(26);
        if (i < 11) return _power(ctx, i + 2, 2);
        if (i < 15) return _power(ctx, i - 9, 3);
        return _root(ctx, i - 13, 2);
      case Difficulty.medium:
        final i = rng.nextInt(5);
        if (i < 2) {
          final (base, exponent) = rng.pick(_higherPowers);
          return _power(ctx, base, exponent);
        }
        return i == 2 ? _root(ctx, rng.nextIntInRange(2, 10), 3) : _sum(ctx);
      case Difficulty.hard:
        final i = rng.nextInt(10);
        if (i < 4) return _indexLaw(ctx);
        if (i < 6) return _missingPower(ctx);
        if (i < 9) return _orderOfOperations(ctx);
        return _power(
          ctx,
          rng.nextIntInRange(2, 20),
          rng.nextInt(3) == 0 ? 1 : 0,
        );
    }
  }

  /// The medium powers: more than a square or an easy cube, up to 10,000,
  /// with at most 10 multiplications. 2⁴ is left out because swapping its
  /// numbers, 4², gives the same value.
  static final List<(int, int)> _higherPowers = [
    for (var e = 5; e <= 10; e++) (2, e),
    for (var e = 4; e <= 6; e++) (3, e),
    for (var b = 4; b <= 5; b++) ...[(b, 4), (b, 5)],
    for (var b = 6; b <= 10; b++) ...[(b, 3), (b, 4)],
  ];

  /// The powers whose exponent is asked for, up to 1,000,000. 2⁴, 3³ and
  /// 4⁴ are left out: their exponent is also the base or the square root.
  static final List<(int, int)> _missingPowers = [
    for (final e in [3, 5, 6, 7, 8, 9, 10]) (2, e),
    for (final e in [2, 4, 5, 6]) (3, e),
    for (final e in [2, 3, 5]) (4, e),
    for (final e in [2, 3, 4]) (5, e),
    for (var b = 6; b <= 9; b++) ...[(b, 2), (b, 3)],
    for (var e = 2; e <= 6; e++) (10, e),
  ];

  /// [base] to the power [exponent], at most [_maxValue] (larger values are
  /// cut to it; none of them is ever used).
  static int _pow(int base, int exponent) {
    var value = 1;
    for (var i = 0; i < exponent; i++) {
      value *= base;
      if (value > _maxValue) return _maxValue;
    }
    return value;
  }

  static const int _maxValue = 100000000;

  /// The whole [degree]th root of [number], or `null` if it has none.
  static int? _rootOf(int number, int degree) {
    for (var r = 1; r <= 1000; r++) {
      final p = _pow(r, degree);
      if (p == number) return r;
      if (p > number) break;
    }
    return null;
  }

  static Expr _repeated(int base, int times) => Expr([
        for (var i = 0; i < times; i++) ...[if (i > 0) Op.times, base],
      ]);

  static Question _question(
    QuestionContext ctx,
    StepWriter w, {
    required int answer,
    required Map<String, Object> metadata,
    Expr? expression,
    String? prompt,
    int? powerBase,
  }) =>
      ctx.question(
        prompt:
            prompt ?? ctx.strings.promptCalculate(expression!.plain(w.strings)),
        latex: ctx.includeLatex ? expression?.latex(w.strings) : null,
        answer: IntegerAnswer(answer, powerBase: powerBase),
        steps: w.steps,
        metadata: metadata,
      );

  Question _power(QuestionContext ctx, int base, int exponent) {
    final s = ctx.strings;
    final value = _pow(base, exponent);
    final expression = Expr([PowerTerm(base, exponent)]);
    final w = StepWriter(ctx);
    if (exponent < 2) {
      // The pattern: each power is the one above it ÷ the base.
      final shown = s.formatInteger(base);
      w.add(
        s.stepPowerDown(shown),
        Expr([
          PowerTerm(base, 1),
          Op.equals,
          PowerTerm(base, 2),
          Op.divide,
          base,
          Op.equals,
          base * base,
          Op.divide,
          base,
        ]).equals(base),
      );
      if (exponent == 0) {
        w
          ..add(
            s.stepPowerDownAgain(shown),
            Expr([PowerTerm(base, 0), Op.equals, base, Op.divide, base])
                .equals(1),
          )
          ..add(s.stepPowerOfZero());
      } else {
        w.add(s.stepPowerOfOne());
      }
    } else {
      w.add(
        s.stepPowerMeans(s.formatInteger(base), exponent),
        _repeated(base, exponent).equals(value),
      );
    }
    w.so(expression.equals(value));
    return _question(
      ctx,
      w,
      expression: expression,
      answer: value,
      metadata: {'kind': 'power', 'base': base, 'exponent': exponent},
    );
  }

  Question _root(QuestionContext ctx, int root, int degree) {
    final s = ctx.strings;
    final number = _pow(root, degree);
    final expression = Expr([RootTerm(number, degree)]);
    final w = StepWriter(ctx)
      ..add(
        s.stepRootMeans(s.formatInteger(number), degree),
        _repeated(root, degree).equals(number),
      )
      ..so(expression.equals(root));
    return _question(
      ctx,
      w,
      expression: expression,
      answer: root,
      metadata: {
        'kind': degree == 2 ? 'square_root' : 'cube_root',
        'number': number,
      },
    );
  }

  /// Two different powers or roots, at least one of them a power, added or
  /// subtracted.
  Question _sum(QuestionContext ctx) {
    final rng = ctx.rng;
    _Term power() => rng.nextInt(3) == 0
        ? _Term(rng.nextIntInRange(2, 5), 3)
        : _Term(rng.nextIntInRange(2, 12), 2);
    _Term root() => _Term(_pow(rng.nextIntInRange(2, 12), 2), -2);
    final (a, b, plus) = ctx.retry(
      () {
        final a = power();
        final b = rng.nextBool() ? power() : root();
        final plus = rng.nextBool();
        final swap = plus && rng.nextBool();
        final answer = plus ? a.value + b.value : a.value - b.value;
        if (answer < 1 || a.value == b.value) return null;
        // No mistake may give the right answer.
        return _sumMistakes(a, b, plus: plus).contains(answer)
            ? null
            : (swap ? b : a, swap ? a : b, plus);
      },
      what: 'a sum of powers and roots',
    );
    final op = plus ? Op.plus : Op.minus;
    final answer = plus ? a.value + b.value : a.value - b.value;
    final expression = Expr([a.token, op, b.token]);
    final w = StepWriter(ctx)
      ..add(
        ctx.strings.stepPowersAndRootsFirst(),
        Expr([...expression.tokens, Op.equals, a.value, op, b.value]),
      )
      ..so(expression.equals(answer));
    return _question(
      ctx,
      w,
      expression: expression,
      answer: answer,
      metadata: {
        'kind': 'sum',
        'operator': plus ? '+' : '-',
        'terms': [a.toMetadata(), b.toMetadata()],
      },
    );
  }

  /// Powers multiplied as if by their exponent, roots halved, the other
  /// operation, and two squares combined before squaring.
  static List<int> _sumMistakes(_Term a, _Term b, {required bool plus}) {
    int join(int x, int y) => plus ? x + y : x - y;
    final (wrongA, wrongB) = (a.mistake, b.mistake);
    return [
      if (wrongA != null && wrongB != null) join(wrongA, wrongB),
      if (wrongA != null) join(wrongA, b.value),
      if (wrongB != null) join(a.value, wrongB),
      if (a.exponent > 0 && a.exponent == b.exponent)
        _pow(join(a.number, b.number).abs(), a.exponent),
      plus ? (a.value - b.value).abs() : a.value + b.value,
    ];
  }

  /// `2³ × 2⁴ = 2 to the power of what?`, the same with ÷, or `(2³)⁴`. The
  /// exponents are never ones for which the wrong rule gives the answer.
  Question _indexLaw(QuestionContext ctx) {
    final rng = ctx.rng;
    final s = ctx.strings;
    final base = rng.nextIntInRange(2, 10);
    final law = rng.pick(const ['multiply', 'divide', 'power']);
    final (m, n) = ctx.retry(
      () {
        final (m, n) = switch (law) {
          'multiply' => (rng.nextIntInRange(2, 9), rng.nextIntInRange(2, 9)),
          'divide' => (rng.nextIntInRange(4, 12), rng.nextIntInRange(2, 9)),
          _ => (rng.nextIntInRange(2, 6), rng.nextIntInRange(2, 5)),
        };
        final answer = _lawAnswer(law, m, n);
        return answer >= 2 && !_lawMistakes(law, m, n).contains(answer)
            ? (m, n)
            : null;
      },
      what: 'an index law',
    );
    final answer = _lawAnswer(law, m, n);
    final shown = s.formatInteger(base);
    final expression = Expr(
      law == 'power'
          ? [PowerTerm(base, m, outer: n)]
          : [
              PowerTerm(base, m),
              law == 'multiply' ? Op.times : Op.divide,
              PowerTerm(base, n),
            ],
    );
    final w = StepWriter(ctx)
      ..add(s.stepIndexLawReason(law, shown, m, n))
      ..add(
        s.stepIndexLaw(law),
        Expr([
          m,
          switch (law) {
            'multiply' => Op.plus,
            'divide' => Op.minus,
            _ => Op.times,
          },
          n,
        ]).equals(answer),
      )
      ..add(
        s.stepPowerIs(s.formatInteger(answer)),
        Expr([...expression.tokens, Op.equals, PowerTerm(base, answer)]),
      );
    return _question(
      ctx,
      w,
      prompt: s.promptIndexLaw(expression.plain(s), shown),
      answer: answer,
      powerBase: base,
      metadata: {
        'kind': 'index_law',
        'base': base,
        'law': law,
        'exponents': [m, n],
      },
    );
  }

  static int _lawAnswer(String law, int m, int n) => switch (law) {
        'multiply' => m + n,
        'divide' => m - n,
        _ => m * n,
      };

  /// The powers combined with the wrong operation.
  static List<int> _lawMistakes(String law, int m, int n) => switch (law) {
        'multiply' => [m * n, (m - n).abs()],
        'divide' => [if (m % n == 0) m ~/ n, m + n],
        _ => [m + n, _pow(m, n), (m - n).abs()],
      };

  Question _missingPower(QuestionContext ctx) {
    final s = ctx.strings;
    final (base, exponent) = ctx.rng.pick(_missingPowers);
    final number = _pow(base, exponent);
    final w = StepWriter(ctx)
      ..add(
        s.stepMultiplyUntil(s.formatInteger(base), s.formatInteger(number)),
        _repeated(base, exponent).equals(number),
      )
      ..add(s.stepPowerIs(s.formatInteger(exponent)));
    return _question(
      ctx,
      w,
      prompt:
          s.promptMissingPower(s.formatInteger(base), s.formatInteger(number)),
      answer: exponent,
      powerBase: base,
      metadata: {'kind': 'missing_power', 'base': base, 'number': number},
    );
  }

  /// `k × bᵉ ± √s`, `k + √s × bᵉ` or `√s × k + bᵉ`, with an answer from 1
  /// to 1,000.
  Question _orderOfOperations(QuestionContext ctx) {
    final rng = ctx.rng;
    final o = ctx.retry(
      () {
        final cube = rng.nextInt(3) == 0;
        final o = _Order(
          rng.pick(_Order.forms),
          plus: rng.nextBool(),
          k: rng.nextIntInRange(2, 10),
          base: cube ? rng.nextIntInRange(2, 5) : rng.nextIntInRange(2, 10),
          exponent: cube ? 3 : 2,
          root: rng.nextIntInRange(2, 12),
        );
        if (!o.plus && o.form != 'multiply_power') return null;
        if (o.answer < 1 || o.answer > 1000) return null;
        return o.mistakes.contains(o.answer) ? null : o;
      },
      what: 'an order of operations question',
    );
    final s = ctx.strings;
    final expression = Expr(o.tokens);
    final w = StepWriter(ctx)
      ..add(
        s.stepPowersAndRootsFirst(),
        Expr([...o.tokens, Op.equals, ...o.worked]),
      )
      ..add(
        s.stepThenMultiply(),
        Expr([...o.worked, Op.equals, ...o.multiplied]),
      )
      ..so(expression.equals(o.answer));
    return _question(
      ctx,
      w,
      expression: expression,
      answer: o.answer,
      metadata: {
        'kind': 'order_of_operations',
        'form': o.form,
        'operator': o.plus ? '+' : '-',
        'numbers': [o.k, o.base, o.exponent, o.root * o.root],
      },
    );
  }

  static _Term _termOf(Object? metadata) {
    final m = metadata! as List;
    return _Term(m[1] as int, m[0] == 'power' ? m[2] as int : -2);
  }

  static _Order _orderOf(Map<String, Object> m) {
    final n = (m['numbers']! as List).cast<int>();
    return _Order(
      m['form']! as String,
      plus: m['operator'] == '+',
      k: n[0],
      base: n[1],
      exponent: n[2],
      root: _rootOf(n[3], 2) ?? 0,
    );
  }

  /// Mistake-based distractors (spec §9, D90), the most instructive first,
  /// then the others in a seeded order.
  ///
  /// - Powers: the base × the exponent; then one multiplication too many or
  ///   too few, the base and exponent swapped, one more or one fewer of the
  ///   base added, and the next base up or down to the same power.
  /// - Powers of 0: 0, then the base; of 1: 1, then the base + 1.
  /// - Roots: halved (or divided by 3 for a cube root); then the other
  ///   root, stopped after one division (cube roots), doubled or tripled,
  ///   and 1 or 2 out.
  /// - Sums: the powers multiplied by their exponents and the roots halved,
  ///   both or one of them; two squares or cubes combined first; the other
  ///   operation.
  /// - Index laws: the powers combined with the wrong operation.
  /// - Missing power: the number ÷ the base; then 1 out, the base and the
  ///   square root.
  /// - Order of operations: multiplied before the power, or worked left to
  ///   right; then the power as multiplication, the root halved.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final m = question.metadata;
    final IntegerAnswer(value: answer, :powerBase) =
        question.answer as IntegerAnswer;
    final first = <int>[];
    final rest = <int>[];
    switch (m['kind']) {
      case 'power':
        final base = m['base']! as int;
        final exponent = m['exponent']! as int;
        if (exponent < 2) {
          first.addAll(exponent == 0 ? [0, base] : [1, base + 1]);
          break;
        }
        first.add(base * exponent);
        rest.addAll([
          _pow(base, exponent + 1),
          _pow(base, exponent - 1),
          _pow(exponent, base),
          answer + base,
          answer - base,
          _pow(base + 1, exponent),
          _pow(base - 1, exponent),
        ]);
      case 'square_root' || 'cube_root':
        final number = m['number']! as int;
        final degree = m['kind'] == 'square_root' ? 2 : 3;
        if (number % degree == 0) first.add(number ~/ degree);
        if (_rootOf(number, 5 - degree) case final other?) first.add(other);
        rest.addAll([
          if (degree == 3) number ~/ answer,
          answer * degree,
          answer + 1,
          answer - 1,
          answer + 2,
          answer - 2,
        ]);
      case 'sum':
        final [a, b] = m['terms']! as List;
        final mistakes =
            _sumMistakes(_termOf(a), _termOf(b), plus: m['operator'] == '+');
        first.add(mistakes.first);
        rest.addAll(mistakes.skip(1));
      case 'index_law':
        final [a as int, b as int] = m['exponents']! as List;
        final mistakes = _lawMistakes(m['law']! as String, a, b);
        first.add(mistakes.first);
        rest.addAll([...mistakes.skip(1), answer + 1, answer - 1]);
      case 'missing_power':
        final base = m['base']! as int;
        final number = m['number']! as int;
        first.add(number ~/ base);
        rest.addAll([
          answer + 1,
          answer - 1,
          base,
          if (_rootOf(number, 2) case final root?) root,
        ]);
      default:
        final mistakes = _orderOf(m).mistakes;
        first.add(mistakes.first);
        rest.addAll(mistakes.skip(1));
    }
    ctx.rng.shuffle(rest);
    return [
      for (final v in [...first, ...rest])
        // Values far too large to be believed are left out.
        if (v >= 0 && v < _maxValue && v <= 12 * answer + 40)
          IntegerAnswer(v, powerBase: powerBase),
    ];
  }

  @override
  bool verify(Question question) {
    final m = question.metadata;
    final int? expected;
    switch (m['kind']) {
      case 'power':
        expected = _pow(m['base']! as int, m['exponent']! as int);
      case 'square_root':
        expected = _rootOf(m['number']! as int, 2);
      case 'cube_root':
        expected = _rootOf(m['number']! as int, 3);
      case 'sum':
        final [first, second] = m['terms']! as List;
        final (a, b) = (_termOf(first).value, _termOf(second).value);
        expected = m['operator'] == '+' ? a + b : a - b;
      case 'index_law':
        final [a as int, b as int] = m['exponents']! as List;
        expected = _lawAnswer(m['law']! as String, a, b);
      case 'missing_power':
        final base = m['base']! as int;
        final number = m['number']! as int;
        var e = 0;
        while (_pow(base, e) < number) {
          e++;
        }
        expected = _pow(base, e) == number ? e : null;
      case 'order_of_operations':
        expected = _orderOf(m).answer;
      default:
        expected = null;
    }
    return expected != null &&
        expected > 0 &&
        question.answer ==
            IntegerAnswer(
              expected,
              powerBase:
                  const ['index_law', 'missing_power'].contains(m['kind'])
                      ? m['base']! as int
                      : null,
            );
  }
}

/// A power, or the square root of [number] when [exponent] is −2.
final class _Term {
  _Term(this.number, this.exponent);

  final int number;
  final int exponent;

  bool get _isRoot => exponent < 0;

  int get value => _isRoot
      ? PowersAndRootsGenerator._rootOf(number, 2)!
      : PowersAndRootsGenerator._pow(number, exponent);

  /// The number halved for its square root (when whole), or multiplied by
  /// the exponent for its power.
  int? get mistake => !_isRoot
      ? number * exponent
      : number.isEven
          ? number ~/ 2
          : null;

  Object get token =>
      _isRoot ? RootTerm(number, 2) : PowerTerm(number, exponent);

  List<Object> toMetadata() =>
      _isRoot ? ['square_root', number] : ['power', number, exponent];
}

/// An order of operations question with one power and one square root.
final class _Order {
  _Order(
    this.form, {
    required this.plus,
    required this.k,
    required this.base,
    required this.exponent,
    required this.root,
  });

  static const List<String> forms = [
    'multiply_power', // k × bᵉ ± √s
    'add_product', // k + √s × bᵉ
    'multiply_root', // √s × k + bᵉ
  ];

  final String form;
  final bool plus;
  final int k;
  final int base;
  final int exponent;

  /// The square root of the number under the root sign.
  final int root;

  int _evaluate(int power, int root) => switch (form) {
        'multiply_power' => plus ? k * power + root : k * power - root,
        'add_product' => k + root * power,
        _ => root * k + power,
      };

  int get answer =>
      _evaluate(PowersAndRootsGenerator._pow(base, exponent), root);

  List<Object> _tokens(Object power, Object root) => switch (form) {
        'multiply_power' => [
            k,
            Op.times,
            power,
            plus ? Op.plus : Op.minus,
            root,
          ],
        'add_product' => [k, Op.plus, root, Op.times, power],
        _ => [root, Op.times, k, Op.plus, power],
      };

  List<Object> get tokens =>
      _tokens(PowerTerm(base, exponent), RootTerm(root * root, 2));

  /// The expression after working out the power and the root.
  List<Object> get worked =>
      _tokens(PowersAndRootsGenerator._pow(base, exponent), root);

  /// [worked] after multiplying.
  List<Object> get multiplied {
    final power = PowersAndRootsGenerator._pow(base, exponent);
    return switch (form) {
      'multiply_power' => [k * power, plus ? Op.plus : Op.minus, root],
      'add_product' => [k, Op.plus, root * power],
      _ => [root * k, Op.plus, power],
    };
  }

  List<int> get mistakes {
    int pow(int b) => PowersAndRootsGenerator._pow(b, exponent);
    final power = pow(base);
    return [
      // Multiplied before the power, or worked left to right.
      ...switch (form) {
        'multiply_power' => [
            plus ? pow(k * base) + root : pow(k * base) - root
          ],
        'add_product' => [(k + root) * power, k + pow(root * base)],
        _ => [root * (k + power), pow(root * k + base)],
      },
      _evaluate(base * exponent, root),
      if (root.isEven) _evaluate(power, root * root ~/ 2),
      if (root.isEven) _evaluate(base * exponent, root * root ~/ 2),
    ];
  }
}
