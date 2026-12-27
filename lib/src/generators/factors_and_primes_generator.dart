import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import '../utils/number_utils.dart';
import 'expression.dart';

/// Factors and primes questions (spec §8, D92).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | The highest common factor (HCF) of two numbers up to 30, the lowest common multiple (LCM) of two up to 10, and the next prime number |
/// | Medium | The HCF of two numbers up to 100, the LCM of two up to 20, and how many factors a number has |
/// | Hard | The HCF or LCM of three numbers, or of two given as prime factors, a missing power in a number's prime factors, and stories |
///
/// Every answer is a positive whole number ([IntegerAnswer]). The metadata
/// keeps `kind` and the numbers: `numbers` (`hcf`, `lcm`), `number`
/// (`next_prime`, `factor_count`), `find`, `primes`, `a` and `b` (the powers
/// in each number; `prime_factors`), `number`, `base` and `other`
/// (`missing_power`), or `story` and `numbers` (`story`).
final class FactorsAndPrimesGenerator extends QuestionGenerator {
  /// Creates a factors and primes generator.
  FactorsAndPrimesGenerator();

  @override
  TopicKey get topic => Topic.factorsAndPrimes;

  /// Answers are never negative.
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeFactorsAndPrimes(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    switch (ctx.difficulty) {
      case Difficulty.easy:
        return switch (rng.nextInt(3)) {
          0 => _common(ctx, 'hcf', rng.pick(_easyHcf)),
          1 => _common(
              ctx,
              'lcm',
              // Pairs that share a factor are where multiplying goes wrong,
              // so they come up more often than their number.
              rng.pick(rng.nextInt(3) == 0 ? _easyLcmSharing : _easyLcm),
            ),
          _ => _nextPrime(ctx, rng.nextIntInRange(4, 50)),
        };
      case Difficulty.medium:
        return switch (rng.nextInt(3)) {
          0 => _common(ctx, 'hcf', _hcfPair(ctx)),
          1 => _common(ctx, 'lcm', _lcmPair(ctx, 4, 20)),
          _ => _factorCount(ctx, rng.pick(_countable)),
        };
      case Difficulty.hard:
        final i = rng.nextInt(10);
        if (i < 3) return _three(ctx);
        if (i < 6) return _primeFactors(ctx);
        return i < 8 ? _missingPower(ctx) : _story(ctx);
    }
  }

  /// Pairs from [min] to [max], smaller first, neither dividing the other.
  static List<List<int>> _pairs(int min, int max, bool Function(int) hcf) => [
        for (var a = min; a < max; a++)
          for (var b = a + 1; b <= max; b++)
            if (b % a != 0 && hcf(gcd(a, b))) [a, b],
      ];

  static final List<List<int>> _easyHcf = _pairs(4, 30, (h) => h > 1);
  static final List<List<int>> _easyLcm = _pairs(2, 10, (h) => true);
  static final List<List<int>> _easyLcmSharing = _pairs(2, 10, (h) => h > 1);

  /// The numbers up to 100 whose factors are counted: at least 5 factors.
  static final List<int> _countable = [
    for (var n = 12; n <= 100; n++)
      if (_factors(n).length >= 5) n,
  ];

  static List<int> _factors(int n) => [
        for (var d = 1; d <= n; d++)
          if (n % d == 0) d,
      ];

  static int _hcfOf(List<int> numbers) => numbers.reduce(gcd);

  static int _lcmOf(List<int> numbers) => numbers.reduce(lcm);

  static int _pow(int base, int exponent) {
    var value = 1;
    for (var i = 0; i < exponent; i++) {
      value *= base;
    }
    return value;
  }

  static int _primeAfter(int n) {
    var p = n + 1;
    while (!isPrime(p)) {
      p++;
    }
    return p;
  }

  /// Two numbers up to 100 with a highest common factor from 4 to 24.
  static List<int> _hcfPair(QuestionContext ctx) => ctx.retry(
        () {
          final h = ctx.rng.nextIntInRange(4, 24);
          final a = ctx.rng.nextIntInRange(2, 9);
          final b = ctx.rng.nextIntInRange(3, 10);
          return a < b && gcd(a, b) == 1 && h * b <= 100
              ? [h * a, h * b]
              : null;
        },
        what: 'two numbers with a common factor',
      );

  /// Two numbers from [min] to [max] with a lowest common multiple up to
  /// 200, sharing a factor three times in four.
  static List<int> _lcmPair(QuestionContext ctx, int min, int max) {
    final sharing = ctx.rng.nextInt(4) > 0;
    return ctx.retry(
      () {
        final a = ctx.rng.nextIntInRange(min, max);
        final b = ctx.rng.nextIntInRange(min, max);
        return a < b &&
                b % a != 0 &&
                lcm(a, b) <= 200 &&
                (gcd(a, b) > 1) == sharing
            ? [a, b]
            : null;
      },
      what: 'two numbers with a small common multiple',
    );
  }

  static Question _question(
    QuestionContext ctx,
    StepWriter w,
    String prompt,
    int answer,
    Map<String, Object> metadata, {
    int? powerBase,
    String? unit,
  }) =>
      ctx.question(
        prompt: prompt,
        answer: IntegerAnswer(answer, powerBase: powerBase, unit: unit),
        steps: w.steps,
        metadata: metadata,
      );

  Question _common(QuestionContext ctx, String kind, List<int> numbers) {
    final w = StepWriter(ctx);
    final shown = [for (final n in numbers) w.n(n)];
    return _question(
      ctx,
      w,
      kind == 'hcf'
          ? ctx.strings.promptHighestCommonFactor(shown)
          : ctx.strings.promptLowestCommonMultiple(shown),
      _commonSteps(w, kind, numbers),
      {'kind': kind, 'numbers': numbers},
    );
  }

  /// Writes the steps for the HCF or LCM ([kind]) of [numbers], smallest
  /// first, and returns it.
  static int _commonSteps(StepWriter w, String kind, List<int> numbers) {
    final s = w.strings;
    if (kind == 'hcf') {
      final answer = _hcfOf(numbers);
      for (final n in numbers) {
        w.add(s.stepFactorsOf(w.n(n), [for (final f in _factors(n)) w.n(f)]));
      }
      w
        ..add(s.stepCommonFactors([for (final f in _factors(answer)) w.n(f)]))
        ..add(s.stepHcfIs(w.n(answer)));
      return answer;
    }
    final answer = _lcmOf(numbers);
    final largest = numbers.last;
    final others = numbers.sublist(0, numbers.length - 1);
    w
      ..add(
        s.stepMultiplesOf(
          w.n(largest),
          [for (var m = largest; m <= answer; m += largest) w.n(m)],
        ),
      )
      ..add(
        s.stepFirstCommonMultiple(
          w.n(answer),
          [for (final n in others) w.n(n)],
        ),
      )
      ..add(s.stepLcmIs(w.n(answer)));
    return answer;
  }

  Question _nextPrime(QuestionContext ctx, int number) {
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final answer = _primeAfter(number);
    for (var n = number + 1; n < answer; n++) {
      final d = _factors(n)[1];
      w.add(
        s.stepNotPrime(w.n(n), w.n(d)),
        Expr([n, Op.divide, d]).equals(n ~/ d),
      );
    }
    w.add(s.stepIsPrime(w.n(answer)));
    return _question(ctx, w, s.promptNextPrime(w.n(number)), answer, {
      'kind': 'next_prime',
      'number': number,
    });
  }

  Question _factorCount(QuestionContext ctx, int number) {
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final factors = _factors(number);
    final answer = factors.length;
    final pairs = answer ~/ 2;
    w.add(
      s.stepFactorPairs(w.n(number), [
        for (final f in factors.take((answer + 1) ~/ 2))
          Expr([f, Op.times, number ~/ f]).plain(s),
      ]),
    );
    if (answer.isOdd) w.add(s.stepSquareFactorOnce(w.n(factors[pairs])));
    w.add(
      s.stepFactorCount(w.n(number), w.n(answer)),
      Expr([
        pairs,
        Op.times,
        2,
        if (answer.isOdd) ...[Op.plus, 1],
      ]).equals(answer),
    );
    return _question(ctx, w, s.promptFactorCount(w.n(number)), answer, {
      'kind': 'factor_count',
      'number': number,
    });
  }

  /// Three numbers for which using only the first two gives a wrong answer.
  Question _three(QuestionContext ctx) {
    final rng = ctx.rng;
    final hcf = rng.nextBool();
    final numbers = ctx.retry(
      () {
        final h = hcf ? rng.nextIntInRange(2, 15) : 1;
        final n = [
          for (var i = 0; i < 3; i++)
            h * (hcf ? rng.nextIntInRange(2, 12) : rng.nextIntInRange(2, 15)),
        ]..sort();
        final [a, b, c] = n;
        if (a == b || b == c || c > 100) return null;
        if (hcf) {
          return _hcfOf(n) > 1 && _hcfOf(n) < a && gcd(a, b) != _hcfOf(n)
              ? n
              : null;
        }
        final m = _lcmOf(n);
        return m > c && m <= 360 && m ~/ c <= 12 && lcm(a, b) != m ? n : null;
      },
      what: 'three numbers',
    );
    return _common(ctx, hcf ? 'hcf' : 'lcm', numbers);
  }

  /// [primes] to the [powers], without the primes to the power 0.
  static Expr _product(List<int> primes, List<int> powers) {
    final tokens = <Object>[];
    for (var i = 0; i < primes.length; i++) {
      if (powers[i] == 0) continue;
      if (tokens.isNotEmpty) tokens.add(Op.times);
      tokens.add(powers[i] == 1 ? primes[i] : PowerTerm(primes[i], powers[i]));
    }
    return Expr(tokens);
  }

  static int _value(List<int> primes, List<int> powers) {
    var value = 1;
    for (var i = 0; i < primes.length; i++) {
      value *= _pow(primes[i], powers[i]);
    }
    return value;
  }

  static List<int> _choose(
    List<int> a,
    List<int> b,
    bool Function(int x, int y) first,
  ) =>
      [
        for (var i = 0; i < a.length; i++) first(a[i], b[i]) ? a[i] : b[i],
      ];

  static List<int> _lower(List<int> a, List<int> b) =>
      _choose(a, b, (x, y) => x < y);

  static List<int> _higher(List<int> a, List<int> b) =>
      _choose(a, b, (x, y) => x > y);

  /// `A = 2³ × 3 and B = 2² × 3²`: each has the higher power of one prime,
  /// and half the time one has a prime the other has not.
  Question _primeFactors(QuestionContext ctx) {
    final rng = ctx.rng;
    final s = ctx.strings;
    final hcf = rng.nextBool();
    final (primes, a, b) = ctx.retry(
      () {
        final primes = rng.pick(const [
          [2, 3],
          [2, 3],
          [2, 5],
          [3, 5],
          [2, 7],
          [2, 3, 5],
          [2, 3, 5],
          [2, 3, 7],
          [2, 5, 7],
        ]);
        int power(int p) => rng.nextIntInRange(1, p == 2 ? 4 : 2);
        final a = [power(primes[0]), power(primes[1])];
        final b = [power(primes[0]), power(primes[1])];
        if ((a[0] - b[0]) * (a[1] - b[1]) >= 0) return null;
        if (primes.length == 3) {
          final inA = rng.nextBool();
          a.add(inA ? 1 : 0);
          b.add(inA ? 0 : 1);
        }
        return _value(primes, a) <= 500 &&
                _value(primes, b) <= 500 &&
                _value(primes, _higher(a, b)) <= 1000
            ? (primes, a, b)
            : null;
      },
      what: 'two numbers as prime factors',
    );
    final powers = hcf ? _lower(a, b) : _higher(a, b);
    final answer = _value(primes, powers);
    final w = StepWriter(ctx)
      ..add(
        hcf ? s.stepLowerPowers() : s.stepHigherPowers(),
        _product(primes, powers).equals(answer),
      );
    w.add(hcf ? s.stepHcfIs(w.n(answer)) : s.stepLcmIs(w.n(answer)));
    final (shownA, shownB) =
        (_product(primes, a).plain(s), _product(primes, b).plain(s));
    return _question(
      ctx,
      w,
      hcf
          ? s.promptPrimeFactorsHcf(shownA, shownB)
          : s.promptPrimeFactorsLcm(shownA, shownB),
      answer,
      {
        'kind': 'prime_factors',
        'find': hcf ? 'hcf' : 'lcm',
        'primes': primes,
        'a': a,
        'b': b,
      },
    );
  }

  /// `72 = 3² × 2 to the power of what?`
  Question _missingPower(QuestionContext ctx) {
    final rng = ctx.rng;
    final s = ctx.strings;
    final (base, power, other, otherPower) = ctx.retry(
      () {
        final base = rng.pick(const [2, 2, 2, 3, 3, 5]);
        final other = rng.pick(const [2, 3, 5, 7]);
        final power = rng.nextIntInRange(2, base == 2 ? 6 : 4);
        final otherPower = rng.nextIntInRange(1, 3);
        return base != other &&
                power != otherPower &&
                _pow(base, power) * _pow(other, otherPower) <= 1000
            ? (base, power, other, otherPower)
            : null;
      },
      what: 'a missing power',
    );
    final rest = _pow(base, power);
    final known = _pow(other, otherPower);
    final number = rest * known;
    final shown = _product([other], [otherPower]).plain(s);
    final w = StepWriter(ctx);
    w
      ..add(
        s.stepDivideByKnownFactor(w.n(number), shown),
        Expr([number, Op.divide, known]).equals(rest),
      )
      ..add(
        s.stepMultiplyUntil(w.n(base), w.n(rest)),
        Expr([
          for (var i = 0; i < power; i++) ...[if (i > 0) Op.times, base],
        ]).equals(rest),
      )
      ..add(s.stepPowerIs(w.n(power)));
    return _question(
      ctx,
      w,
      s.promptMissingFactorPower(w.n(number), shown, w.n(base)),
      power,
      {
        'kind': 'missing_power',
        'number': number,
        'base': base,
        'other': [other, otherPower],
      },
      powerBase: base,
    );
  }

  /// The stories answered by the LCM; the others need the HCF.
  static const List<String> _lcmStories = ['buses', 'lights'];

  /// The unit of a story's answer; bags are only counted.
  static String? _storyUnit(Object? story) => switch (story) {
        'buses' => 'min',
        'lights' => 's',
        'ribbons' => 'cm',
        _ => null,
      };

  static String _storyKind(Object? story) =>
      _lcmStories.contains(story) ? 'lcm' : 'hcf';

  Question _story(QuestionContext ctx) {
    final s = ctx.strings;
    final story = ctx.rng.pick(const [..._lcmStories, 'bags', 'ribbons']);
    final kind = _storyKind(story);
    final numbers = kind == 'hcf'
        ? _hcfPair(ctx)
        : _lcmPair(ctx, 6, story == 'buses' ? 30 : 20);
    final w = StepWriter(ctx);
    final (a, b) = (w.n(numbers[0]), w.n(numbers[1]));
    w.add(s.stepFactorStory(story, a, b));
    final answer = _commonSteps(w, kind, numbers);
    final unit = _storyUnit(story);
    w.add(
      s.stepFactorStoryAnswer(
        story,
        IntegerAnswer(answer, unit: unit).displayWith(s),
      ),
    );
    return _question(
      ctx,
      w,
      s.promptFactorStory(story, a, b),
      answer,
      {'kind': 'story', 'story': story, 'numbers': numbers},
      unit: unit,
    );
  }

  static List<int> _ints(Object? metadata) => (metadata! as List).cast<int>();

  /// Mistake-based distractors (spec §9, D92), the most instructive first,
  /// then the others in a seeded order.
  ///
  /// - HCF: the LCM and the next highest common factor; then smaller common
  ///   factors, factors of only one of the numbers, and the HCF of only two
  ///   of three numbers.
  /// - LCM: the numbers multiplied, and the HCF; then a common multiple that
  ///   is not the lowest, multiples of only one of the numbers, and the LCM
  ///   of only two of three numbers.
  /// - Next prime: an odd number that is not prime, and the prime after the
  ///   answer; then the prime before it.
  /// - Number of factors: 1 and the number left out, and only the pairs
  ///   counted; then one of them left out, or a square's root counted twice.
  /// - Prime factors: the higher powers for the HCF or the lower for the
  ///   LCM; then the powers added, ignored, or mixed up, and a prime in only
  ///   one number used or missed.
  /// - Missing power: what is left after dividing; then that ÷ the base, the
  ///   other power, the powers added, and 1 out.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final m = question.metadata;
    final IntegerAnswer(value: answer, :powerBase, :unit) =
        question.answer as IntegerAnswer;
    final kind = m['kind'] == 'story' ? _storyKind(m['story']) : m['kind'];
    final first = <int>[];
    final rest = <int>[];
    switch (kind) {
      case 'hcf':
        final numbers = _ints(m['numbers']);
        final [_, ...smaller] = _factors(answer).reversed.toList();
        first.addAll([_lcmOf(numbers), ...smaller.take(1)]);
        rest.addAll([
          ...smaller.skip(1),
          for (final n in numbers)
            for (final f in _factors(n))
              if (f > answer && f <= 4 * answer) f,
          if (numbers.length == 3) ..._pairwise(numbers, gcd),
        ]);
      case 'lcm':
        final numbers = _ints(m['numbers']);
        first.addAll([numbers.reduce((a, b) => a * b), _hcfOf(numbers)]);
        rest.addAll([
          2 * answer,
          for (final n in numbers) ...[answer - n, answer + n],
          if (numbers.length == 3) ..._pairwise(numbers, lcm),
        ]);
      case 'next_prime':
        final number = m['number']! as int;
        final after = _primeAfter(answer);
        first.addAll([
          for (var n = number + 1; n < answer; n++)
            if (n.isOdd) n,
          after,
        ]);
        var before = answer - 1;
        while (!isPrime(before)) {
          before--;
        }
        rest.addAll([
          before,
          for (var n = answer + 2; n < answer + 12; n += 2)
            if (!isPrime(n)) n,
        ]);
      case 'factor_count':
        first.addAll([answer - 2, (answer + 1) ~/ 2]);
        rest.addAll([answer - 1, answer + 1, answer + 2]);
      case 'prime_factors':
        final primes = _ints(m['primes']);
        final (a, b) = (_ints(m['a']), _ints(m['b']));
        final hcf = m['find'] == 'hcf';
        final (lower, higher) = (_lower(a, b), _higher(a, b));
        first.add(_value(primes, hcf ? higher : lower));
        rest.addAll([
          _value(primes, a) * _value(primes, b),
          _value(primes, a),
          _value(primes, b),
          _value(primes, [for (final p in higher) p > 0 ? 1 : 0]),
          _value(primes, [for (final p in lower) p > 0 ? 1 : 0]),
          if (primes.length == 3) ...[
            _value(primes, [...lower.take(2), 1]),
            _value(primes, [...higher.take(2), 0]),
          ],
        ]);
      default:
        final base = m['base']! as int;
        final [_, otherPower] = _ints(m['other']);
        final left = _pow(base, answer);
        first.add(left);
        rest.addAll([
          left ~/ base,
          otherPower,
          answer + otherPower,
          answer + 1,
          answer - 1,
        ]);
    }
    ctx.rng.shuffle(rest);
    return [
      for (final v in [
        // The main mistakes are always kept: the LCM is often far larger
        // than the HCF.
        ...first,
        // Of the others, values too large to be believed are left out.
        ...rest.where((v) => v <= 12 * answer + 40),
      ])
        if (v > 0 && v != answer)
          IntegerAnswer(v, powerBase: powerBase, unit: unit),
    ];
  }

  static List<int> _pairwise(List<int> n, int Function(int, int) join) =>
      [join(n[0], n[1]), join(n[0], n[2]), join(n[1], n[2])];

  @override
  bool verify(Question question) {
    final m = question.metadata;
    final int expected;
    switch (m['kind']) {
      case 'hcf' || 'lcm' || 'story':
        final kind = m['kind'] == 'story' ? _storyKind(m['story']) : m['kind'];
        final numbers = _ints(m['numbers']);
        expected = kind == 'hcf' ? _hcfOf(numbers) : _lcmOf(numbers);
      case 'next_prime':
        expected = _primeAfter(m['number']! as int);
      case 'factor_count':
        expected = _factors(m['number']! as int).length;
      case 'prime_factors':
        final primes = _ints(m['primes']);
        final a = _value(primes, _ints(m['a']));
        final b = _value(primes, _ints(m['b']));
        expected = m['find'] == 'hcf' ? gcd(a, b) : lcm(a, b);
      case 'missing_power':
        final base = m['base']! as int;
        final [other, otherPower] = _ints(m['other']);
        final known = _pow(other, otherPower);
        final number = m['number']! as int;
        var power = 0;
        while (known * _pow(base, power) < number) {
          power++;
        }
        if (known * _pow(base, power) != number) return false;
        return question.answer == IntegerAnswer(power, powerBase: base);
      default:
        return false;
    }
    return question.answer ==
        IntegerAnswer(expected, unit: _storyUnit(m['story']));
  }
}
