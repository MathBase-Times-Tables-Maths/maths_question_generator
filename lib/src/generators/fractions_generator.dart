import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import '../utils/fraction.dart';
import '../utils/number_utils.dart';
import 'expression.dart';

/// Fractions (spec §8, D26, D27).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | simplify a/b with b ≤ 10, not already in simplest form (only the simplest form is accepted); or "what fraction?" from a counting story (equivalent forms accepted) |
/// | Medium | add or subtract two fractions with the same denominator (2 to 12); the result is simplified and at most 1; a subtraction result is at least 0 |
/// | Hard | add or subtract fractions with different denominators (2 to 12), multiply, divide, or add and subtract mixed numbers (whole parts 1 to 5); operands are in simplest form and answers above 1 are shown as mixed numbers |
///
/// With `allowNegatives`, about a quarter of medium and hard subtractions
/// have a negative result.
final class FractionsGenerator extends QuestionGenerator {
  /// Creates a fractions generator.
  const FractionsGenerator();

  /// The number of counting stories for "what fraction?" questions (see
  /// [MathsStrings.promptIdentifyFraction]).
  static const int storyCount = 5;

  @override
  TopicKey get topic => Topic.fractions;

  /// A negative choice is offered only when the answer is negative (a
  /// subtraction with `allowNegatives`).
  @override
  bool negativeAnswersPossible(Question question) =>
      question.answer is FractionAnswer &&
      (question.answer as FractionAnswer).numerator < 0;

  /// Answers are never zero, so zero is never offered as a distractor.
  @override
  bool zeroAnswersPossible(Question question) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeFractions(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    switch (ctx.difficulty) {
      case Difficulty.easy:
        return rng.nextBool() ? _simplify(ctx) : _identify(ctx);
      case Difficulty.medium:
        return _sameDenominator(ctx);
      case Difficulty.hard:
        return switch (rng.nextInt(5)) {
          0 => _addSubtract(ctx, add: true, mixed: false),
          1 => _addSubtract(ctx, add: false, mixed: false),
          2 => _multiplyDivide(ctx, multiply: true),
          3 => _multiplyDivide(ctx, multiply: false),
          _ => _addSubtract(ctx, add: rng.nextBool(), mixed: true),
        };
    }
  }

  Question _simplify(QuestionContext ctx) {
    final rng = ctx.rng;
    final (a, b) = ctx.retry(
      () {
        final b = rng.nextIntInRange(4, 10);
        final a = rng.nextIntInRange(2, b - 1);
        return gcd(a, b) == 1 ? null : (a, b);
      },
      what: 'a fraction that can be simplified',
    );
    final simplest = Fraction(a, b);
    final w = StepWriter(ctx);
    _simplifySteps(w, a, b, mixed: false);
    w.so(Expr([FractionTerm(a, b)]).equals(FractionTerm.of(simplest)));
    return ctx.question(
      prompt: ctx.strings.promptSimplifyFraction(
        ctx.strings.formatFraction(a, b),
      ),
      latex: ctx.includeLatex
          ? Expr([FractionTerm(a, b)]).latex(ctx.strings)
          : null,
      answer: FractionAnswer.of(simplest, requireSimplest: true),
      steps: w.steps,
      metadata: {
        'kind': 'simplify',
        'operands': [
          [a, b],
        ],
      },
    );
  }

  Question _identify(QuestionContext ctx) {
    final rng = ctx.rng;
    final whole = rng.nextIntInRange(2, 10);
    final part = rng.nextIntInRange(1, whole - 1);
    final story = rng.nextInt(storyCount);
    final value = Fraction(part, whole);
    final w = StepWriter(ctx);
    w.add(
      w.strings.stepPartOfWhole(
        w.n(part),
        w.n(whole),
        w.strings.formatFraction(part, whole),
      ),
    );
    if (gcd(part, whole) > 1) {
      _simplifySteps(w, part, whole, mixed: false);
      w.so(Expr([FractionTerm(part, whole)]).equals(FractionTerm.of(value)));
    }
    return ctx.question(
      prompt: ctx.strings.promptIdentifyFraction(story, part, whole),
      answer: FractionAnswer.of(value),
      steps: w.steps,
      metadata: {
        'kind': 'identify',
        'story': story,
        'operands': [
          [part, whole],
        ],
      },
    );
  }

  Question _sameDenominator(QuestionContext ctx) {
    final rng = ctx.rng;
    final add = rng.nextBool();
    final int d;
    final int a;
    final int b;
    if (add) {
      d = rng.nextIntInRange(2, 12);
      a = rng.nextIntInRange(1, d - 1);
      b = rng.nextIntInRange(1, d - a);
    } else {
      d = rng.nextIntInRange(3, 12);
      if (ctx.allowNegatives && rng.nextPercent(25)) {
        a = rng.nextIntInRange(1, d - 2);
        b = rng.nextIntInRange(a + 1, d - 1);
      } else {
        a = rng.nextIntInRange(2, d - 1);
        b = rng.nextIntInRange(1, a - 1);
      }
    }
    return _combine(
      ctx,
      left: Fraction(a, d),
      right: Fraction(b, d),
      leftTerm: FractionTerm(a, d),
      rightTerm: FractionTerm(b, d),
      op: add ? Op.plus : Op.minus,
      metadata: {
        'kind': add ? 'add' : 'subtract',
        'operands': [
          [a, d],
          [b, d],
        ],
      },
      raw: [(a, d), (b, d)],
      mixedOperands: false,
    );
  }

  Question _addSubtract(
    QuestionContext ctx, {
    required bool add,
    required bool mixed,
  }) {
    final rng = ctx.rng;
    (int, int) properFraction({int? notDenominator}) {
      final d = ctx.retry(
        () {
          final d = rng.nextIntInRange(2, 12);
          return d == notDenominator ? null : d;
        },
        what: 'a different denominator',
      );
      return (_simplestNumerator(ctx, d), d);
    }

    final (pair1, pair2) = ctx.retry(
      () {
        var p1 = properFraction();
        var p2 = properFraction(notDenominator: mixed ? null : p1.$2);
        if (mixed) {
          p1 = (p1.$1 + rng.nextIntInRange(1, 5) * p1.$2, p1.$2);
          p2 = (p2.$1 + rng.nextIntInRange(1, 5) * p2.$2, p2.$2);
        }
        final f1 = Fraction(p1.$1, p1.$2);
        final f2 = Fraction(p2.$1, p2.$2);
        if (add) return (p1, p2);
        if (f1 == f2) return null;
        final negative = ctx.allowNegatives && rng.nextPercent(25);
        return (f1 > f2) != negative ? (p1, p2) : (p2, p1);
      },
      what: 'two different fractions',
    );
    final (n1, d1) = pair1;
    final (n2, d2) = pair2;
    return _combine(
      ctx,
      left: Fraction(n1, d1),
      right: Fraction(n2, d2),
      leftTerm: FractionTerm(n1, d1, mixed: mixed),
      rightTerm: FractionTerm(n2, d2, mixed: mixed),
      op: add ? Op.plus : Op.minus,
      metadata: {
        'kind': add ? 'add' : 'subtract',
        'operands': [
          [n1, d1],
          [n2, d2],
        ],
        if (mixed) 'mixed': true,
      },
      raw: [pair1, pair2],
      mixedOperands: mixed,
    );
  }

  /// Adds or subtracts two fractions given as raw (numerator, denominator)
  /// pairs [raw], writing the steps.
  Question _combine(
    QuestionContext ctx, {
    required Fraction left,
    required Fraction right,
    required FractionTerm leftTerm,
    required FractionTerm rightTerm,
    required Op op,
    required Map<String, Object> metadata,
    required List<(int, int)> raw,
    required bool mixedOperands,
  }) {
    final add = op == Op.plus;
    final hard = ctx.difficulty == Difficulty.hard;
    final result = add ? left + right : left - right;
    final w = StepWriter(ctx);
    if (mixedOperands) {
      for (final (n, d) in raw) {
        w.add(
          w.strings.stepMixedToImproper(
            w.strings.formatFraction(n, d, mixed: true),
          ),
          Expr([FractionTerm(n, d, mixed: true)]).equals(FractionTerm(n, d)),
        );
      }
    }
    final [(n1, d1), (n2, d2)] = raw;
    final lcd = lcm(d1, d2);
    if (d1 != d2) {
      w.add(w.strings.stepCommonDenominator(w.n(d1), w.n(d2), w.n(lcd)));
      for (final (n, d) in raw) {
        if (d == lcd) continue;
        w.add(
          w.strings.stepEquivalentFraction(
            w.strings.formatFraction(n, d),
            w.n(lcd),
            w.n(lcd ~/ d),
          ),
          Expr([FractionTerm(n, d)]).equals(FractionTerm(n * lcd ~/ d, lcd)),
        );
      }
    }
    final a = n1 * lcd ~/ d1;
    final b = n2 * lcd ~/ d2;
    final top = add ? a + b : a - b;
    w.add(
      w.strings.stepSameDenominator(add: add),
      Expr([FractionTerm(a, lcd), op, FractionTerm(b, lcd)])
          .equals(FractionTerm(top, lcd)),
    );
    _simplifySteps(w, top, lcd, mixed: hard);
    w.so(Expr([leftTerm, op, rightTerm])
        .equals(FractionTerm.of(result, mixed: hard)));

    final question = Expr([leftTerm, op, rightTerm]);
    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: FractionAnswer.of(result, preferMixed: hard),
      steps: w.steps,
      metadata: metadata,
    );
  }

  Question _multiplyDivide(QuestionContext ctx, {required bool multiply}) {
    final rng = ctx.rng;
    final b = rng.nextIntInRange(2, 12);
    final a = _simplestNumerator(ctx, b);
    final d = rng.nextIntInRange(2, 12);
    final c = _simplestNumerator(ctx, d);
    final left = FractionTerm(a, b);
    final right = FractionTerm(c, d);
    final result = multiply
        ? Fraction(a, b) * Fraction(c, d)
        : Fraction(a, b) / Fraction(c, d);
    final w = StepWriter(ctx);
    final (n, m) = multiply ? (c, d) : (d, c);
    if (!multiply) {
      w.add(
        w.strings.stepDivideByFraction(
          w.strings.formatFraction(c, d),
          w.strings.formatFraction(d, c),
        ),
        Expr([
          left,
          Op.divide,
          right,
          Op.equals,
          left,
          Op.times,
          FractionTerm(d, c),
        ]),
      );
    }
    w.add(
      w.strings.stepMultiplyFractions(),
      Expr([left, Op.times, FractionTerm(n, m)])
          .equals(FractionTerm(a * n, b * m)),
    );
    _simplifySteps(w, a * n, b * m, mixed: true);
    final question = Expr([left, multiply ? Op.times : Op.divide, right]);
    w.so(question.equals(FractionTerm.of(result, mixed: true)));
    return ctx.question(
      prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
      latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
      answer: FractionAnswer.of(result, preferMixed: true),
      steps: w.steps,
      metadata: {
        'kind': multiply ? 'multiply' : 'divide',
        'operands': [
          [a, b],
          [c, d],
        ],
      },
    );
  }

  /// A numerator from 1 to [d] − 1 that makes a fraction in simplest form,
  /// so hard questions start from simplified fractions.
  static int _simplestNumerator(QuestionContext ctx, int d) => ctx.retry(
        () {
          final n = ctx.rng.nextIntInRange(1, d - 1);
          return gcd(n, d) == 1 ? n : null;
        },
        what: 'a fraction in simplest form',
      );

  /// Simplifies [n]/[d] if it is not in simplest form, then writes an
  /// improper result as a mixed number when [mixed] is true.
  void _simplifySteps(StepWriter w, int n, int d, {required bool mixed}) {
    final h = gcd(n, d);
    if (h > 1) {
      w.add(w.strings.stepHighestCommonFactor(w.n(n.abs()), w.n(d), w.n(h)));
      w.add(
        w.strings.stepDivideByHcf(w.n(h)),
        Expr([FractionTerm(n, d)]).equals(FractionTerm(n ~/ h, d ~/ h)),
      );
    }
    final simplest = Fraction(n, d);
    if (mixed && simplest.isImproper) {
      w.add(
        w.strings.stepImproperToMixed(
          w.strings.formatFraction(simplest.numerator, simplest.denominator),
        ),
        Expr([FractionTerm.of(simplest)])
            .equals(FractionTerm.of(simplest, mixed: true)),
      );
    }
  }

  /// Mistake-based distractors (spec §9, D32), most instructive first:
  ///
  /// - simplify: partially simplified, simplified the top only or the
  ///   bottom only;
  /// - "what fraction?": part over the rest (3 of 8 → 3/5);
  /// - + and −: added (or subtracted) the denominators too, did not convert
  ///   the numerators (1/2 + 1/3 → 2/6), multiplied the denominators without
  ///   scaling the numerators, dropped the whole parts of mixed numbers,
  ///   the wrong operation;
  /// - ×: numerators only (shown as-is);
  /// - ÷: not inverted (flipping the first fraction instead of the second
  ///   gives the answer upside down, which comes later);
  /// - then, for every kind: the answer upside down (3/4 → 4/3), a result
  ///   simplified on the top only or the bottom only, and a sign error for
  ///   a negative answer.
  ///
  /// Wrong values are simplified like the answer, except the forms that are
  /// the mistake itself (partially simplified, numerators only, top or
  /// bottom only). Zero is never offered.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final answer = question.answer as FractionAnswer;
    final kind = question.metadata['kind']! as String;
    final operands = [
      for (final pair in question.metadata['operands']! as List<Object>)
        (pair as List<Object>).cast<int>(),
    ];
    FractionAnswer raw(int n, int d) => FractionAnswer(
          n,
          d,
          requireSimplest: answer.requireSimplest,
          preferMixed: answer.preferMixed,
        );
    FractionAnswer simplified(Fraction f) => raw(f.numerator, f.denominator);
    final candidates = <FractionAnswer>[];

    /// Simplifying [n]/[d] on the top only or the bottom only.
    void halfSimplified(int n, int d) {
      final h = gcd(n, d);
      if (h > 1) {
        candidates
          ..add(raw(n ~/ h, d))
          ..add(raw(n, d ~/ h));
      }
    }

    // The unsimplified result, for the top-only and bottom-only mistakes.
    var (rawTop, rawBottom) = (answer.numerator, answer.denominator);
    switch (kind) {
      case 'simplify':
        final [n, d] = operands.single;
        final h = gcd(n, d);
        for (var f = h - 1; f > 1; f--) {
          if (h % f == 0) candidates.add(raw(n ~/ f, d ~/ f));
        }
        (rawTop, rawBottom) = (n, d);
      case 'identify':
        final [part, whole] = operands.single;
        candidates.add(simplified(Fraction(part, whole - part)));
        (rawTop, rawBottom) = (part, whole);
      case 'add' || 'subtract':
        final [n1, d1] = operands[0];
        final [n2, d2] = operands[1];
        final add = kind == 'add';
        final mixed = question.metadata['mixed'] == true;
        // Whole parts and fraction parts handled separately, with the
        // numerators and denominators both added (or subtracted).
        final (w1, f1) = mixed ? (n1 ~/ d1, n1 % d1) : (0, n1);
        final (w2, f2) = mixed ? (n2 ~/ d2, n2 % d2) : (0, n2);
        final whole = add ? w1 + w2 : w1 - w2;
        final top = add ? f1 + f2 : f1 - f2;
        final bottom = add ? d1 + d2 : d1 - d2;
        if (bottom > 0) {
          candidates.add(simplified(Fraction(whole * bottom + top, bottom)));
        }
        final lcd = lcm(d1, d2);
        if (d1 != d2) {
          // The numerators kept as they were over a common denominator.
          candidates
            ..add(simplified(Fraction(whole * lcd + top, lcd)))
            ..add(simplified(Fraction(whole * d1 * d2 + top, d1 * d2)));
        }
        final parts = add
            ? Fraction(f1, d1) + Fraction(f2, d2)
            : Fraction(f1, d1) - Fraction(f2, d2);
        if (mixed) candidates.add(simplified(parts));
        final left = Fraction(n1, d1);
        final right = Fraction(n2, d2);
        candidates.add(simplified(add ? left - right : left + right));
        final a = n1 * lcd ~/ d1;
        final b = n2 * lcd ~/ d2;
        (rawTop, rawBottom) = (add ? a + b : a - b, lcd);
      case 'multiply':
        final [a, b] = operands[0];
        final [c, d] = operands[1];
        candidates.add(raw(a * c, d));
        if (b != d) candidates.add(raw(a * c, b));
        (rawTop, rawBottom) = (a * c, b * d);
      case 'divide':
        final [a, b] = operands[0];
        final [c, d] = operands[1];
        candidates.add(simplified(Fraction(a * c, b * d)));
        (rawTop, rawBottom) = (a * d, b * c);
    }
    if (answer.numerator != 0) {
      final upsideDown = Fraction(answer.denominator, answer.numerator);
      if (upsideDown != answer.value) candidates.add(simplified(upsideDown));
    }
    halfSimplified(rawTop, rawBottom);
    if (answer.numerator < 0) {
      candidates.add(raw(-answer.numerator, answer.denominator));
    }
    // Zero is never a plausible fraction answer.
    return [
      for (final c in candidates)
        if (c.numerator != 0) c,
    ];
  }

  @override
  bool verify(Question question) {
    final answer = question.answer;
    if (answer is! FractionAnswer) return false;
    final kind = question.metadata['kind']! as String;
    final fractions = [
      for (final pair in question.metadata['operands']! as List<Object>)
        Fraction((pair as List<Object>)[0] as int, pair[1] as int),
    ];
    final expected = switch (kind) {
      'simplify' || 'identify' => fractions.single,
      'add' => fractions[0] + fractions[1],
      'subtract' => fractions[0] - fractions[1],
      'multiply' => fractions[0] * fractions[1],
      'divide' => fractions[0] / fractions[1],
      _ => null,
    };
    // A correct answer is always stored in simplest form.
    return expected != null &&
        answer.numerator == expected.numerator &&
        answer.denominator == expected.denominator &&
        answer.requireSimplest == (kind == 'simplify');
  }
}
