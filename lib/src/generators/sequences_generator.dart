import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Sequences questions (spec §8, D94).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | The next or a missing number when 2 to 10 is added or subtracted each time |
/// | Medium | The same with steps of 11 to 25, the next number when each is multiplied by 2 to 5, and a term from the nth term rule |
/// | Hard | The nth term rule, the 20th or 50th term, and which term a number is |
///
/// Terms are positive unless `allowNegatives` is on, when about half of the
/// questions use negative numbers (sequences that multiply never do). Every
/// answer is an [IntegerAnswer], except the nth term rule, which is a
/// [LinearExpressionAnswer].
///
/// The metadata keeps `kind` and the numbers: `first` and `step` (`next`,
/// `missing`, `nth_term`, `term_at`), `gap` (the index of the missing
/// number), `first` and `ratio` (`next_multiply`), `position` (`term_at`,
/// `term_from_rule`), and `coefficient` and `constant` of the rule
/// (`term_from_rule`, `which_term`) with the `term` to find (`which_term`).
final class SequencesGenerator extends QuestionGenerator {
  /// Creates a sequences generator.
  SequencesGenerator();

  @override
  TopicKey get topic => Topic.sequences;

  /// How many numbers a sequence shows, besides a missing one.
  static const int _shown = 4;

  /// Only when a term, or the start of the rule, is negative. A position in
  /// a sequence never is.
  @override
  bool negativeAnswersPossible(Question question) {
    final m = question.metadata;
    switch (m['kind']) {
      case 'which_term':
        return false;
      case 'nth_term':
        final (first, step) = _progression(m);
        return first < 0 || _term(first, step, _shown) < 0;
      default:
        final answer = question.answer;
        return (m['first'] as int? ?? 0) < 0 ||
            (answer is IntegerAnswer && answer.value < 0) ||
            (m['kind'] == 'missing' && _lastOfFive(m) < 0);
    }
  }

  /// Zero is only believable among negative numbers.
  @override
  bool zeroAnswersPossible(Question question) =>
      negativeAnswersPossible(question);

  /// The engine's own nearby values could be numbers the sequence shows.
  @override
  bool get suppliesNearbyValues => true;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeSequences(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    // Drawn only when allowed, so it never changes the other questions.
    final negative = ctx.allowNegatives && rng.nextBool();
    switch (ctx.difficulty) {
      case Difficulty.easy:
        final (first, step) = _steps(ctx, negative, 2, 10, 20);
        return rng.nextBool()
            ? _next(ctx, first, step)
            : _missing(ctx, first, step);
      case Difficulty.medium:
        final i = rng.nextInt(10);
        if (i < 4) {
          final (first, step) = _steps(ctx, negative, 11, 25, 50);
          return i < 2 ? _next(ctx, first, step) : _missing(ctx, first, step);
        }
        if (i >= 7) return _termFromRule(ctx, negative);
        return rng.nextBool() ? _nextMultiply(ctx) : _nextDivide(ctx);
      case Difficulty.hard:
        final i = rng.nextInt(10);
        if (i < 4) return _nthTerm(ctx, negative);
        return i < 7 ? _termAt(ctx, negative) : _whichTerm(ctx, negative);
    }
  }

  /// The first number and the step of five numbers in a row that go up or
  /// down by [min] to [max]. The lowest is from 1 to [lowest], or below zero
  /// when [negative].
  static (int first, int step) _steps(
    QuestionContext ctx,
    bool negative,
    int min,
    int max,
    int lowest,
  ) {
    final rng = ctx.rng;
    final step = rng.nextIntInRange(min, max);
    final low = negative
        ? -rng.nextIntInRange(1, 2 * lowest)
        : rng.nextIntInRange(1, lowest);
    return rng.nextBool() ? (low, step) : (low + _shown * step, -step);
  }

  static int _term(int first, int step, int position) =>
      first + (position - 1) * step;

  static int _lastOfFive(Map<String, Object> m) {
    final (first, step) = _progression(m);
    return _term(first, step, _shown + 1);
  }

  static int _power(int base, int exponent) {
    var value = 1;
    for (var i = 0; i < exponent; i++) {
      value *= base;
    }
    return value;
  }

  static (int first, int step) _progression(Map<String, Object> m) =>
      (m['first']! as int, m['step']! as int);

  static (int coefficient, int constant) _rule(Map<String, Object> m) =>
      (m['coefficient']! as int, m['constant']! as int);

  static List<String> _list(StepWriter w, int first, int step) => [
        for (var i = 1; i <= _shown; i++) w.n(_term(first, step, i)),
      ];

  static Question _question(
    QuestionContext ctx,
    StepWriter w,
    String prompt,
    Answer answer,
    Map<String, Object> metadata,
  ) =>
      ctx.question(
        prompt: prompt,
        answer: answer,
        steps: w.steps,
        metadata: metadata,
      );

  /// `add`, `subtract`: how a sequence with this [step] goes on.
  static String _change(int step) => step > 0 ? 'add' : 'subtract';

  /// Shows the step from the numbers [a] and [b], one after the other.
  static void _addDifference(StepWriter w, int a, int b) => w.add(
        w.strings.stepSequenceChange(_change(b - a), w.n((b - a).abs())),
        Expr(b > a ? [b, Op.minus, a] : [a, Op.minus, b]).equals((b - a).abs()),
      );

  static void _addNext(StepWriter w, int from, int step) => w.add(
        w.strings.stepNextTerm(_change(step), w.n(from), w.n(step.abs())),
        Expr([from, step > 0 ? Op.plus : Op.minus, step.abs()])
            .equals(from + step),
      );

  Question _next(QuestionContext ctx, int first, int step) {
    final w = StepWriter(ctx);
    final last = _term(first, step, _shown);
    _addDifference(w, first, first + step);
    _addNext(w, last, step);
    w.add(w.strings.stepTermIs(w.n(last + step)));
    return _question(
      ctx,
      w,
      w.strings.promptNextTerm(_list(w, first, step)),
      IntegerAnswer(last + step),
      {'kind': 'next', 'first': first, 'step': step},
    );
  }

  /// One of the three middle numbers of five is missing.
  Question _missing(QuestionContext ctx, int first, int step) {
    final w = StepWriter(ctx);
    final gap = ctx.rng.nextIntInRange(1, 3);
    final answer = _term(first, step, gap + 1);
    // Two numbers next to each other, neither of them missing.
    final from = gap == 1 ? 3 : 1;
    _addDifference(w, _term(first, step, from), _term(first, step, from + 1));
    _addNext(w, answer - step, step);
    w.add(w.strings.stepTermIs(w.n(answer)));
    return _question(
      ctx,
      w,
      w.strings.promptMissingTerm([
        for (var i = 0; i <= _shown; i++)
          i == gap ? Op.missing.plain : w.n(_term(first, step, i + 1)),
      ]),
      IntegerAnswer(answer),
      {'kind': 'missing', 'first': first, 'step': step, 'gap': gap},
    );
  }

  Question _nextMultiply(QuestionContext ctx) {
    final w = StepWriter(ctx);
    final (first, ratio) = ctx.retry(
      () {
        final first = ctx.rng.nextIntInRange(1, 20);
        final ratio = ctx.rng.nextIntInRange(2, 5);
        return first * _power(ratio, _shown - 1) <= 999 ? (first, ratio) : null;
      },
      what: 'a sequence that multiplies',
    );
    final last = first * _power(ratio, _shown - 1);
    w
      ..add(
        w.strings.stepSequenceChange('multiply', w.n(ratio)),
        Expr([first * ratio, Op.divide, first]).equals(ratio),
      )
      ..add(
        w.strings.stepNextTerm('multiply', w.n(last), w.n(ratio)),
        Expr([last, Op.times, ratio]).equals(last * ratio),
      )
      ..add(w.strings.stepTermIs(w.n(last * ratio)));
    return _question(
      ctx,
      w,
      w.strings.promptNextTerm([
        for (var i = 0; i < _shown; i++) w.n(first * _power(ratio, i)),
      ]),
      IntegerAnswer(last * ratio),
      {'kind': 'next_multiply', 'first': first, 'ratio': ratio},
    );
  }

  /// `96, 48, 24, 12, …`: each number is the one before divided by 2 to 5.
  Question _nextDivide(QuestionContext ctx) {
    final w = StepWriter(ctx);
    final (answer, ratio) = ctx.retry(
      () {
        final answer = ctx.rng.nextIntInRange(1, 40);
        final ratio = ctx.rng.nextIntInRange(2, 5);
        return answer * _power(ratio, _shown) <= 999 ? (answer, ratio) : null;
      },
      what: 'a sequence that divides',
    );
    // The numbers shown, the first (and biggest) one first.
    final terms = [
      for (var i = _shown; i > 0; i--) answer * _power(ratio, i),
    ];
    w
      ..add(
        w.strings.stepSequenceChange('divide', w.n(ratio)),
        Expr([terms[0], Op.divide, terms[1]]).equals(ratio),
      )
      ..add(
        w.strings.stepNextTerm('divide', w.n(terms.last), w.n(ratio)),
        Expr([terms.last, Op.divide, ratio]).equals(answer),
      )
      ..add(w.strings.stepTermIs(w.n(answer)));
    return _question(
      ctx,
      w,
      w.strings.promptNextTerm([for (final t in terms) w.n(t)]),
      IntegerAnswer(answer),
      {'kind': 'next_divide', 'first': terms.first, 'ratio': ratio},
    );
  }

  static String _shownRule(StepWriter w, int a, int b) =>
      w.strings.formatLinearExpression(a, b, 'n');

  /// `[a] + [b]` with the signs a learner would write: `23 − [a]` when only
  /// [a] is negative. [term] makes the token for the first part.
  static List<Object> _sum(int a, int b, List<Object> Function(int a) term) =>
      a < 0 && b > 0
          ? [b, Op.minus, ...term(-a)]
          : [
              ...term(a),
              if (b != 0) ...[b > 0 ? Op.plus : Op.minus, b.abs()],
            ];

  /// A rule whose first number is positive, or one that uses negative
  /// numbers. Its constant is never 0.
  static (int coefficient, int constant) _pickRule(
    QuestionContext ctx,
    bool negative,
  ) =>
      ctx.retry(
        () {
          final down = negative && ctx.rng.nextBool();
          final a = ctx.rng.nextIntInRange(2, 9);
          final b = ctx.rng.nextIntInRange(negative ? -40 : -8, 20);
          if (b == 0 || !negative && a + b < 1) return null;
          return (down ? -a : a, b);
        },
        what: 'an nth term rule',
      );

  Question _termFromRule(QuestionContext ctx, bool negative) {
    final w = StepWriter(ctx);
    final s = w.strings;
    final (a, b, position) = ctx.retry(
      () {
        final (a, b) = _pickRule(ctx, negative);
        final position = ctx.rng.nextIntInRange(5, 30);
        return negative == a * position + b < 0 ? (a, b, position) : null;
      },
      what: 'a term from its rule',
    );
    final answer = a * position + b;
    w
      ..add(
        s.stepReplaceN(w.n(position)),
        Expr(_sum(a, b, (a) => [a, Op.times, position])),
      )
      ..add(
        s.stepMultiplyBeforeAdding(),
        Expr(_sum(a * position, b, (p) => [p])).equals(answer),
      )
      ..add(s.stepTermAtIs(s.formatOrdinal(position), w.n(answer)));
    return _question(
      ctx,
      w,
      s.promptTermFromRule(_shownRule(w, a, b), s.formatOrdinal(position)),
      IntegerAnswer(answer),
      {
        'kind': 'term_from_rule',
        'coefficient': a,
        'constant': b,
        'position': position,
      },
    );
  }

  /// `What is the nth term of this sequence? 5, 8, 11, 14, …`, going down
  /// one time in four.
  Question _nthTerm(QuestionContext ctx, bool negative) {
    final w = StepWriter(ctx);
    final s = w.strings;
    final rng = ctx.rng;
    final down = rng.nextInt(4) == 0;
    final size = rng.nextIntInRange(2, 9);
    final low =
        negative ? -rng.nextIntInRange(1, 30) : rng.nextIntInRange(1, 20);
    final step = down ? -size : size;
    final first = down ? low + (_shown - 1) * size : low;
    final constant = first - step;
    final answer = LinearExpressionAnswer(step, constant);
    final term = s.formatTerm(size, 'n');
    _addDifference(w, first, first + step);
    w.add(s.stepRuleStart(_change(step), term));
    if (down) {
      // One place back, so no negative number is needed: 19 + 5, not
      // 19 − (−5).
      w.add(
        s.stepRuleBeforeFirst(w.n(first), w.n(size)),
        Expr([first, Op.plus, size]).equals(constant),
      );
    } else {
      w.add(
        s.stepRuleConstant(term, w.n(size), w.n(first)),
        Expr([first, Op.minus, size]).equals(constant),
      );
    }
    w.add(s.stepNthTermIs(answer.displayWith(s)));
    return _question(
      ctx,
      w,
      s.promptNthTerm(_list(w, first, step)),
      answer,
      {'kind': 'nth_term', 'first': first, 'step': step},
    );
  }

  Question _termAt(QuestionContext ctx, bool negative) {
    final w = StepWriter(ctx);
    final s = w.strings;
    final rng = ctx.rng;
    final position = rng.pick(const [20, 50]);
    final size = rng.nextIntInRange(2, 9);
    // Without negative numbers the sequence goes up.
    final down = negative && rng.nextBool();
    final step = down ? -size : size;
    final first = negative && !down
        ? -rng.nextIntInRange(1, 30)
        : rng.nextIntInRange(1, 20);
    final change = (position - 1) * size;
    final answer = _term(first, step, position);
    final ordinal = s.formatOrdinal(position);
    _addDifference(w, first, first + step);
    w
      ..add(
        s.stepRepeatStep(
          _change(step),
          w.n(size),
          w.n(position - 1),
          ordinal,
        ),
        Expr([position - 1, Op.times, size]).equals(change),
      )
      ..add(
        s.stepFromFirstTerm(_change(step), w.n(change), w.n(first)),
        Expr([first, down ? Op.minus : Op.plus, change]).equals(answer),
      )
      ..add(s.stepTermAtIs(ordinal, w.n(answer)));
    return _question(
      ctx,
      w,
      s.promptTermAt(_list(w, first, step), ordinal),
      IntegerAnswer(answer),
      {'kind': 'term_at', 'first': first, 'step': step, 'position': position},
    );
  }

  /// `The nth term of a sequence is 4n − 1. Which term is 79?`
  Question _whichTerm(QuestionContext ctx, bool negative) {
    final w = StepWriter(ctx);
    final s = w.strings;
    final (a, b, position) = ctx.retry(
      () {
        final (a, b) = _pickRule(ctx, negative);
        final position = ctx.rng.nextIntInRange(8, 40);
        return negative == a * position + b < 0 ? (a, b, position) : null;
      },
      what: 'a term to find',
    );
    final term = a * position + b;
    final rule = _sum(a, b, (a) => [VarTerm(a, 'n')]);
    w
      ..add(s.stepRuleEqualsTerm(w.n(term)), Expr(rule).equals(term))
      ..add(
        b > 0
            ? s.stepSubtractFromBothSides(w.n(b))
            : s.stepAddToBothSides(w.n(-b)),
        Expr([VarTerm(a, 'n')]).equals(term - b),
      )
      ..add(
        s.stepDivideBothSides(w.n(a)),
        Expr([VarTerm(1, 'n')]).equals(position),
      )
      ..add(s.stepWhichTermIs(w.n(term), s.formatOrdinal(position)));
    return _question(
      ctx,
      w,
      s.promptWhichTerm(_shownRule(w, a, b), w.n(term)),
      IntegerAnswer(position),
      {'kind': 'which_term', 'coefficient': a, 'constant': b, 'term': term},
    );
  }

  /// Mistake-based distractors (spec §9, D94), the most instructive first,
  /// then the others in a seeded order.
  ///
  /// - Next number: one step too many; then the step itself and 1 out.
  /// - Missing number: 1 out; then the step itself.
  /// - Next number when multiplying: the last difference added again; then
  ///   the multiplier itself or added, multiplied once too often, and
  ///   multiplied by 1 more or less.
  /// - Next number when dividing: the divisor subtracted; then the divisor
  ///   itself, divided once too often, and divided by 1 more or less.
  /// - Term from its rule: `3n` read as 3 + n; then as the digits side by
  ///   side, the constant left out or on the wrong side, and one term out.
  /// - nth term: the first number as the constant; then the two parts
  ///   swapped, `n` without its number, the constant left out or with the
  ///   wrong sign, and the wrong direction.
  /// - 20th or 50th term: one step too many, and the first number left out;
  ///   then one step too few, and the first number × the position.
  /// - Which term: the constant added instead of subtracted, and the
  ///   division left out; then the constant ignored, and one term out.
  ///
  /// A number that the sequence already shows is never offered: a learner
  /// would rule it out at once.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final m = question.metadata;
    final correct = question.answer;
    if (correct is LinearExpressionAnswer) return _ruleCandidates(m, ctx);
    final answer = (correct as IntegerAnswer).value;
    final first = <int>[];
    final rest = <int>[];
    var shown = const <int>[];
    switch (m['kind']) {
      case 'next' || 'missing':
        final (start, step) = _progression(m);
        shown = [
          for (var i = 1; i <= _shown + 1; i++) _term(start, step, i),
        ];
        // One step from a missing number is always shown.
        first.add(m['kind'] == 'next' ? answer + step : answer + 1);
        rest.addAll([answer + 1, answer - 1, step.abs()]);
      case 'next_multiply':
        final ratio = m['ratio']! as int;
        final last = answer ~/ ratio;
        shown = [
          for (var i = 0; i < _shown; i++)
            (m['first']! as int) * _power(ratio, i),
        ];
        first.add(2 * last - last ~/ ratio);
        rest.addAll([
          last + ratio,
          ratio,
          answer * ratio,
          answer + last,
          if (ratio > 2) answer - last,
        ]);
      case 'next_divide':
        final ratio = m['ratio']! as int;
        final last = answer * ratio;
        shown = [
          for (var i = 1; i <= _shown; i++) answer * _power(ratio, i),
        ];
        first.add(last - ratio);
        rest.addAll([
          ratio,
          if (answer % ratio == 0) answer ~/ ratio,
          if (last % (ratio + 1) == 0) last ~/ (ratio + 1),
          if (ratio > 2 && last % (ratio - 1) == 0) last ~/ (ratio - 1),
          answer + 1,
          answer - 1,
        ]);
      case 'term_from_rule':
        final (a, b) = _rule(m);
        final position = m['position']! as int;
        first.add(a + position + b);
        rest.addAll([
          if (a > 0) a * (position < 10 ? 10 : 100) + position + b,
          a * position,
          a * position - b,
          a * (position + b),
          answer + a,
          answer - a,
        ]);
      case 'term_at':
        final (start, step) = _progression(m);
        final position = m['position']! as int;
        first.addAll([answer + step, step * position]);
        rest.addAll([
          answer - step,
          answer - start,
          start * position,
        ]);
      default:
        final (a, b) = _rule(m);
        final term = m['term']! as int;
        first.addAll([(term + b) ~/ a, (term - b).abs()]);
        rest.addAll([
          answer + 1,
          answer - 1,
          term ~/ a,
        ]);
    }
    ctx.rng.shuffle(rest);
    // Near misses, in case there are too few mistakes: enough of them for
    // the most distractors, even when some are shown.
    final near = [
      for (var d = 1; d <= 20; d++) ...[answer + d, answer - d],
    ];
    return [
      for (final v in [...first, ...rest, ...near])
        if (v != answer && !shown.contains(v)) IntegerAnswer(v),
    ];
  }

  static List<Answer> _ruleCandidates(
    Map<String, Object> m,
    QuestionContext ctx,
  ) {
    final (first, step) = _progression(m);
    final constant = first - step;
    final rest = [
      // The parts swapped; a rule needs an n.
      if (constant != 0) (constant, step),
      (1, step),
      (step, 0),
      (step, -constant),
      (-step, constant),
      (step, first + step),
    ];
    ctx.rng.shuffle(rest);
    return [
      for (final (a, b) in [(step, first), ...rest])
        if (a != step || b != constant) LinearExpressionAnswer(a, b),
    ];
  }

  @override
  bool verify(Question question) {
    final m = question.metadata;
    final Answer expected;
    switch (m['kind']) {
      case 'next' || 'missing':
        final (first, step) = _progression(m);
        var value = first;
        for (var i = 0; i < (m['gap'] as int? ?? _shown); i++) {
          value += step;
        }
        expected = IntegerAnswer(value);
      case 'next_multiply':
        var value = m['first']! as int;
        for (var i = 0; i < _shown; i++) {
          value *= m['ratio']! as int;
        }
        expected = IntegerAnswer(value);
      case 'next_divide':
        final ratio = m['ratio']! as int;
        var value = m['first']! as int;
        for (var i = 0; i < _shown; i++) {
          if (value % ratio != 0) return false;
          value ~/= ratio;
        }
        expected = IntegerAnswer(value);
      case 'term_from_rule':
        final (a, b) = _rule(m);
        expected = IntegerAnswer(b + a * (m['position']! as int));
      case 'nth_term':
        final answer = question.answer;
        if (answer is! LinearExpressionAnswer) return false;
        final (first, step) = _progression(m);
        for (var i = 1; i <= _shown; i++) {
          if (answer.coefficient * i + answer.constant !=
              first + (i - 1) * step) {
            return false;
          }
        }
        return true;
      case 'term_at':
        final (first, step) = _progression(m);
        final position = m['position']! as int;
        expected = IntegerAnswer(step * position + first - step);
      case 'which_term':
        final (a, b) = _rule(m);
        final left = (m['term']! as int) - b;
        if (left % a != 0) return false;
        expected = IntegerAnswer(left ~/ a);
      default:
        return false;
    }
    return question.answer == expected;
  }
}
