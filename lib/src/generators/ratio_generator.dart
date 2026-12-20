import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import '../utils/number_utils.dart';
import 'expression.dart';
import 'options.dart';
import 'word_problem_data.dart';

/// Ratio questions (spec §8, D79).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | Simplify a two-part ratio with parts up to 60 (12:18 = 2:3), or scale a "for every" ratio (3 red for every 2 blue; 12 red → 8 blue) |
/// | Medium | Share whole pounds in a two-part ratio, or find a share or the total from one share |
/// | Hard | Share in a three-part ratio, share from a difference, or write a ratio as a fraction (3:5 → 3/8) |
///
/// Simplified ratios are [RatioAnswer]s (D80), money is a [MoneyAnswer] in
/// the [RatioOptions.currency], counts are [IntegerAnswer]s and fractions
/// [FractionAnswer]s. Answers are always positive.
final class RatioGenerator extends QuestionGenerator {
  /// Creates a ratio generator with [options].
  RatioGenerator({RatioOptions? options})
      : options = options ?? RatioOptions.defaults;

  /// The options in use.
  final RatioOptions options;

  /// The number of "for every" and "ratio to fraction" stories
  /// (`MathsStrings.promptForEvery`).
  static const int storyCount = 5;

  @override
  TopicKey get topic => Topic.ratio;

  @override
  String get variant => options.variant;

  /// The same question with other names is a repeat (§7.6), so the key is
  /// the kind and the numbers, without the names.
  @override
  String dedupeKey(Question question) => [
        for (final key in const [
          'kind',
          'parts',
          'value',
          'known',
          'asked',
          'story'
        ])
          '${question.metadata[key]}',
      ].join('|');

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
      strings.describeRatio(difficulty);

  @override
  Question generate(QuestionContext ctx) => switch (ctx.difficulty) {
        Difficulty.easy => ctx.rng.nextBool() ? _simplify(ctx) : _scale(ctx),
        Difficulty.medium =>
          ctx.rng.nextBool() ? _share(ctx, 2) : _fromPart(ctx),
        Difficulty.hard => switch (ctx.rng.nextInt(3)) {
            0 => _share(ctx, 3),
            1 => _difference(ctx),
            _ => _fraction(ctx),
          },
      };

  /// Two different parts from 1 (or [min]) to [max] with no common factor.
  static (int, int) _coprimePair(QuestionContext ctx,
          {int min = 1, int max = 9}) =>
      ctx.retry(
        () {
          final a = ctx.rng.nextIntInRange(min, max);
          final b = ctx.rng.nextIntInRange(min, max);
          return a != b && gcd(a, b) == 1 ? (a, b) : null;
        },
        what: 'a ratio in its simplest form',
      );

  /// [count] different names for sharing stories.
  static List<String> _names(QuestionContext ctx, int count) {
    final picked = <String>[];
    while (picked.length < count) {
      final name = ctx.rng.pick(builtInWordNames);
      if (!picked.contains(name)) picked.add(name);
    }
    return picked;
  }

  MoneyTerm _m(int minor) => MoneyTerm(minor, options.currency);

  String _money(MathsStrings s, int minor) =>
      s.formatMoney(minor, options.currency);

  MoneyAnswer _moneyAnswer(int minor) =>
      MoneyAnswer(minor, currency: options.currency);

  static Expr _sum(List<int> parts) => Expr([
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) Op.plus,
          parts[i],
        ],
      ]).equals(_total(parts));

  static int _total(List<int> parts) => parts.fold(0, (a, b) => a + b);

  /// Simplify a:b, where a and b share a factor of 2–10 and are at most 60.
  Question _simplify(QuestionContext ctx) {
    final rng = ctx.rng;
    final (a, b, hcf) = ctx.retry(
      () {
        final x = rng.nextIntInRange(1, 12);
        final y = rng.nextIntInRange(1, 12);
        final h = rng.nextIntInRange(2, 10);
        return x != y && gcd(x, y) == 1 && x * h <= 60 && y * h <= 60
            ? (x * h, y * h, h)
            : null;
      },
      what: 'a ratio to simplify',
    );
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final simplest = [a ~/ hcf, b ~/ hcf];
    w.add(s.stepHighestCommonFactor(w.n(a), w.n(b), w.n(hcf)));
    w.add(s.stepDivideRatioByHcf(w.n(hcf)));
    w.so(Expr([
      RatioTerm([a, b]),
      Op.equals,
      RatioTerm(simplest),
    ]));
    return ctx.question(
      prompt: s.promptSimplifyRatio(s.formatRatio([a, b])),
      answer: RatioAnswer(simplest),
      steps: w.steps,
      metadata: {
        'kind': 'simplify',
        'parts': [a, b],
      },
    );
  }

  /// "a of these for every b of those": scale up by 2–10.
  Question _scale(QuestionContext ctx) {
    final rng = ctx.rng;
    final (a, b) = _coprimePair(ctx, min: 2);
    final factor = rng.nextIntInRange(2, 10);
    final story = rng.nextInt(storyCount);
    final knowFirst = rng.nextBool();
    final (knownPart, otherPart) = knowFirst ? (a, b) : (b, a);
    final known = knownPart * factor;
    final result = otherPart * factor;
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(s.stepScaleFactor(),
        Expr([known, Op.divide, knownPart]).equals(factor));
    w.add(
      s.stepScaleOtherPart(),
      Expr([otherPart, Op.times, factor]).equals(result),
    );
    w.add(s.stepThereAre(story, w.n(result), first: !knowFirst));
    return ctx.question(
      prompt: s.promptForEvery(
        story,
        w.n(a),
        w.n(b),
        w.n(known),
        knowFirst: knowFirst,
      ),
      answer: IntegerAnswer(result),
      steps: w.steps,
      metadata: {
        'kind': 'scale',
        'parts': [a, b],
        'known': knowFirst ? 0 : 1,
        'value': known,
        'story': story,
      },
    );
  }

  /// Share whole pounds in a ratio of [count] parts; asks for one share.
  Question _share(QuestionContext ctx, int count) {
    final rng = ctx.rng;
    final parts = count == 2
        ? [..._pairList(_coprimePair(ctx))]
        : ctx.retry(
            () {
              final p = [
                for (var i = 0; i < 3; i++) rng.nextIntInRange(1, 9),
              ];
              // Three different parts, as two-part ratios have two.
              final distinct = p.toSet().length == 3;
              return distinct && gcd(gcd(p[0], p[1]), p[2]) == 1 ? p : null;
            },
            what: 'a three-part ratio in its simplest form',
          );
    final one = rng.nextIntInRange(1, 20) * 100;
    final asked = rng.nextInt(count);
    final names = _names(ctx, count);
    final n = _total(parts);
    final total = n * one;
    final result = parts[asked] * one;
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(s.stepAddRatioParts(), _sum(parts));
    w.add(s.stepOnePart(), Expr([_m(total), Op.divide, n]).equals(_m(one)));
    _closeWithShare(w, names[asked], parts[asked], one);
    return ctx.question(
      prompt: s.promptShareTotal(
        names,
        s.formatRatio(parts),
        _money(s, total),
        names[asked],
      ),
      answer: _moneyAnswer(result),
      steps: w.steps,
      metadata: {
        'kind': 'share',
        'parts': parts,
        'value': total,
        'asked': asked,
        'names': names,
      },
    );
  }

  static List<int> _pairList((int, int) pair) => [pair.$1, pair.$2];

  void _closeWithShare(StepWriter w, String name, int parts, int one) {
    final s = w.strings;
    w.add(
      s.stepPartsOf(name, parts),
      Expr([parts, Op.times, _m(one)]).equals(_m(parts * one)),
    );
    w.add(s.stepGets(name, _money(s, parts * one)));
  }

  /// From one person's share, find the other's or the total.
  Question _fromPart(QuestionContext ctx) {
    final rng = ctx.rng;
    final parts = _pairList(_coprimePair(ctx));
    final one = rng.nextIntInRange(1, 20) * 100;
    final knownIndex = rng.nextInt(2);
    final askTotal = rng.nextBool();
    final names = _names(ctx, 2);
    final known = parts[knownIndex] * one;
    final other = 1 - knownIndex;
    final n = _total(parts);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(
      s.stepOnePartFrom(
        names[knownIndex],
        parts[knownIndex],
        _money(s, known),
      ),
      Expr([_m(known), Op.divide, parts[knownIndex]]).equals(_m(one)),
    );
    final int result;
    if (askTotal) {
      result = n * one;
      w.add(s.stepAddRatioParts(), _sum(parts));
      w.add(
          s.stepTotalParts(), Expr([n, Op.times, _m(one)]).equals(_m(result)));
      w.add(s.stepSharedAltogether(_money(s, result)));
    } else {
      result = parts[other] * one;
      _closeWithShare(w, names[other], parts[other], one);
    }
    return ctx.question(
      prompt: s.promptShareFromPart(
        names,
        s.formatRatio(parts),
        names[knownIndex],
        _money(s, known),
        askTotal ? null : names[other],
      ),
      answer: _moneyAnswer(result),
      steps: w.steps,
      metadata: {
        'kind': 'from_part',
        'parts': parts,
        'known': knownIndex,
        'value': known,
        'asked': askTotal ? -1 : other,
        'names': names,
      },
    );
  }

  /// From the difference between two shares, find one share.
  Question _difference(QuestionContext ctx) {
    final rng = ctx.rng;
    final parts = _pairList(_coprimePair(ctx));
    final one = rng.nextIntInRange(1, 20) * 100;
    final asked = rng.nextInt(2);
    final names = _names(ctx, 2);
    final more = parts[0] > parts[1] ? 0 : 1;
    final less = 1 - more;
    final gap = parts[more] - parts[less];
    final difference = gap * one;
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(
      s.stepDifferenceInParts(names[more], names[less]),
      Expr([parts[more], Op.minus, parts[less]]).equals(gap),
    );
    w.add(
      s.stepOnePartFromDifference(gap, _money(s, difference)),
      Expr([_m(difference), Op.divide, gap]).equals(_m(one)),
    );
    _closeWithShare(w, names[asked], parts[asked], one);
    return ctx.question(
      prompt: s.promptShareDifference(
        names,
        s.formatRatio(parts),
        names[more],
        names[less],
        _money(s, difference),
        names[asked],
      ),
      answer: _moneyAnswer(parts[asked] * one),
      steps: w.steps,
      metadata: {
        'kind': 'difference',
        'parts': parts,
        'value': difference,
        'asked': asked,
        'names': names,
      },
    );
  }

  /// The fraction of the whole that one part of a two-part ratio is.
  Question _fraction(QuestionContext ctx) {
    final rng = ctx.rng;
    final parts = _pairList(_coprimePair(ctx));
    final story = rng.nextInt(storyCount);
    final asked = rng.nextInt(2);
    final n = _total(parts);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(s.stepAddRatioParts(), _sum(parts));
    w.add(
      s.stepRatioFraction(
        story,
        w.n(parts[asked]),
        w.n(n),
        s.formatFraction(parts[asked], n),
        first: asked == 0,
      ),
    );
    return ctx.question(
      prompt: s.promptRatioToFraction(
        story,
        s.formatRatio(parts),
        first: asked == 0,
      ),
      // gcd(a, a + b) = gcd(a, b) = 1, so this is already simplest.
      answer: FractionAnswer(parts[asked], n),
      steps: w.steps,
      metadata: {
        'kind': 'fraction',
        'parts': parts,
        'asked': asked,
        'story': story,
      },
    );
  }

  static List<int> _parts(Question q) =>
      [for (final p in q.metadata['parts']! as List<Object>) p as int];

  static int _int(Question q, String key) => q.metadata[key]! as int;

  /// Mistake-based distractors (spec §9, D79), best first.
  ///
  /// - Simplifying: the ratio the wrong way round (2:3 → 3:2), only partly
  ///   simplified (12:18 → 6:9 or 4:6), not simplified at all.
  /// - "For every": added instead of scaling (3 red for every 2 blue, 12
  ///   red → 2 + 9 = 11 blue), the ratio used the wrong way round (→ 18),
  ///   stopped at the scale factor (→ 4).
  /// - Sharing: divided by one part instead of the total number of parts
  ///   (£40 in 3:5 → £40 ÷ 5 × 3 = £24), another person's share, shared
  ///   equally, stopped at one part; from one share, the known share or
  ///   the total multiplied instead of divided, and added the difference
  ///   in parts as pounds; from a difference, the difference itself, or
  ///   the difference taken as one part.
  /// - Ratio to fraction: part over part (3:5 → 3/5, only when less than
  ///   1), the other part's fraction (5/8), then nearby fractions of the
  ///   whole; every choice is between 0 and 1.
  ///
  /// Money questions then add nearby whole-pound amounts.
  /// Its candidates end with its own nearby values (D86).
  @override
  bool get suppliesNearbyValues => true;

  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final parts = _parts(question);
    final kind = question.metadata['kind']! as String;
    final answer = question.answer;
    switch (kind) {
      case 'simplify':
        final [a, b] = parts;
        final hcf = gcd(a, b);
        final [x, y] = (answer as RatioAnswer).parts;
        return [
          RatioAnswer([y, x]),
          for (var f = hcf - 1; f > 1; f--)
            if (hcf % f == 0) RatioAnswer([a ~/ f, b ~/ f]),
          RatioAnswer([a, b]),
        ];
      case 'scale':
        final knowFirst = _int(question, 'known') == 0;
        final known = _int(question, 'value');
        final (knownPart, otherPart) =
            knowFirst ? (parts[0], parts[1]) : (parts[1], parts[0]);
        return [
          IntegerAnswer(otherPart + known - knownPart),
          if (known * knownPart % otherPart == 0)
            IntegerAnswer(known * knownPart ~/ otherPart),
          IntegerAnswer(known ~/ knownPart),
        ];
      case 'fraction':
        final asked = _int(question, 'asked');
        final mine = parts[asked];
        final theirs = parts[1 - asked];
        final n = mine + theirs;
        // Every choice is a fraction of the whole, so between 0 and 1: part
        // over part is left out when it would be 1 or more, which would
        // give the answer away.
        return [
          if (mine < theirs) FractionAnswer(mine, theirs),
          FractionAnswer(theirs, n),
          // Nearby fractions: other numbers of parts out of n, nearest
          // first, then the part out of a total one to six too big.
          for (var d = 1; d < n; d++) ...[
            if (mine + d < n) FractionAnswer(mine + d, n),
            if (mine - d > 0) FractionAnswer(mine - d, n),
          ],
          for (var k = 1; k <= 6; k++) FractionAnswer(mine, n + k),
        ];
    }
    final result = (answer as MoneyAnswer).minorUnits;
    final n = _total(parts);
    final value = _int(question, 'value');
    final asked = _int(question, 'asked');
    final candidates = <int>[];
    switch (kind) {
      case 'share':
        final one = value ~/ n;
        final own = parts[asked];
        for (var j = 0; j < parts.length; j++) {
          if (j != asked && value * own % parts[j] == 0) {
            candidates.add(value * own ~/ parts[j]);
          }
        }
        for (var j = 0; j < parts.length; j++) {
          if (j != asked) candidates.add(parts[j] * one);
        }
        if (value % parts.length == 0) candidates.add(value ~/ parts.length);
        candidates.add(one);
      case 'from_part':
        final knownIndex = _int(question, 'known');
        final one = value ~/ parts[knownIndex];
        if (asked == -1) {
          candidates.addAll([
            parts[1 - knownIndex] * one,
            value * n,
            value + n * 100,
            one,
          ]);
        } else {
          candidates.addAll([
            value,
            value + (parts[asked] - parts[knownIndex]) * 100,
            if (value * parts[knownIndex] % parts[asked] == 0)
              value * parts[knownIndex] ~/ parts[asked],
            one,
          ]);
        }
      default: // difference
        final gap = (parts[0] - parts[1]).abs();
        final one = value ~/ gap;
        candidates.addAll([
          parts[1 - asked] * one,
          value,
          value * parts[asked],
          one,
        ]);
    }
    final nearby = [
      for (final d in [100, 200, 500]) ...[result + d, result - d]
    ];
    ctx.rng.shuffle(nearby);
    return [
      for (final c in [...candidates, ...nearby])
        if (c > 0) _moneyAnswer(c),
    ];
  }

  @override
  bool verify(Question question) {
    final parts = _parts(question);
    final answer = question.answer;
    switch (question.metadata['kind']) {
      case 'simplify':
        final h = gcd(parts[0], parts[1]);
        return answer is RatioAnswer &&
            h > 1 &&
            answer == RatioAnswer([parts[0] ~/ h, parts[1] ~/ h]);
      case 'scale':
        final known = _int(question, 'value');
        final k = _int(question, 'known');
        final factor = known ~/ parts[k];
        return answer is IntegerAnswer &&
            known % parts[k] == 0 &&
            answer.value == parts[1 - k] * factor;
      case 'fraction':
        final a = parts[_int(question, 'asked')];
        return answer is FractionAnswer &&
            answer.numerator == a &&
            answer.denominator == _total(parts);
    }
    if (answer is! MoneyAnswer || answer.currency != options.currency) {
      return false;
    }
    final value = _int(question, 'value');
    final asked = _int(question, 'asked');
    final int? expected = switch (question.metadata['kind']) {
      'share' when value % _total(parts) == 0 =>
        value ~/ _total(parts) * parts[asked],
      'from_part' => () {
          final k = _int(question, 'known');
          if (value % parts[k] != 0) return null;
          final one = value ~/ parts[k];
          return asked == -1 ? _total(parts) * one : parts[asked] * one;
        }(),
      'difference' => () {
          final gap = (parts[0] - parts[1]).abs();
          return gap > 0 && value % gap == 0
              ? value ~/ gap * parts[asked]
              : null;
        }(),
      _ => null,
    };
    return expected != null && answer.minorUnits == expected;
  }
}
