import 'package:meta/meta.dart';

import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/seeded_random.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Angles questions (spec §8, D83).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | The missing angle on a straight line, around a point or in a right angle (multiples of 5°) |
/// | Medium | The third angle of a triangle, an isosceles triangle, the fourth angle of a quadrilateral, two crossing lines |
/// | Hard | Alternate, corresponding and co-interior angles with parallel lines; each exterior or interior angle of a regular polygon; the sum of a polygon's interior angles |
///
/// Questions are in words, with no diagrams. Answers are whole numbers of
/// degrees: [IntegerAnswer]s with the unit `°` (D84).
final class AnglesGenerator extends QuestionGenerator {
  /// Creates an angles generator.
  AnglesGenerator();

  /// The number of sides of the regular polygons asked about: those whose
  /// exterior angle is a whole number of degrees.
  static const List<int> regularPolygonSides = [3, 4, 5, 6, 8, 9, 10, 12];

  /// The number of sides of the polygons whose interior angle sum is
  /// asked.
  static const List<int> polygonSumSides = [3, 4, 5, 6, 7, 8, 9, 10, 12];

  static const String _unit = '°';

  @override
  TopicKey get topic => Topic.angles;

  /// Answers are never negative.
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  /// The same angles in another order are the same question.
  @override
  String dedupeKey(Question question) => [
        question.metadata['kind'],
        question.metadata['detail'],
        (_angles(question)..sort()).join(','),
        question.metadata['sides'],
      ].join('|');

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeAngles(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    return switch (ctx.difficulty) {
      Difficulty.easy => switch (rng.nextInt(3)) {
          0 => _missing(ctx, 'line'),
          1 => _missing(ctx, 'point'),
          _ => _missing(ctx, 'right'),
        },
      Difficulty.medium => switch (rng.nextInt(4)) {
          0 => _triangle(ctx),
          1 => _quadrilateral(ctx),
          2 => _isosceles(ctx, apex: rng.nextBool()),
          _ => _crossing(ctx, opposite: rng.nextBool()),
        },
      Difficulty.hard => switch (rng.nextInt(3)) {
          0 => _parallel(ctx),
          1 => _regularPolygon(ctx, exterior: rng.nextBool()),
          _ => _polygonSum(ctx),
        },
    };
  }

  static String _deg(MathsStrings s, int value) =>
      s.withUnit(s.formatInteger(value), _unit);

  static int _sum(List<int> values) => values.fold(0, (a, b) => a + b);

  static Expr _addition(List<int> values) => Expr([
        for (var i = 0; i < values.length; i++) ...[
          if (i > 0) Op.plus,
          values[i],
        ],
      ]).equals(_sum(values));

  static Question _build(
    QuestionContext ctx,
    StepWriter w, {
    required String prompt,
    required int value,
    required String kind,
    required String detail,
    required List<int> angles,
    int? sides,
    bool each = false,
    bool sum = false,
  }) {
    final s = ctx.strings;
    final shown = _deg(s, value);
    w.add(
      sum
          ? s.stepAnglesAddUpTo(shown)
          : each
              ? s.stepEachAngleIs(shown)
              : s.stepAngleIs(shown),
    );
    return ctx.question(
      prompt: prompt,
      answer: IntegerAnswer(value, unit: _unit),
      steps: w.steps,
      metadata: {
        'kind': kind,
        'detail': detail,
        'angles': angles,
        if (sides != null) 'sides': sides,
      },
    );
  }

  /// The largest known angle: 170° on a line, 85° in a right angle and
  /// 200° around a point.
  static int _largest(String place) => switch (place) {
        'right' => 85,
        'point' => 200,
        _ => 170,
      };

  static int _total(String place) => switch (place) {
        'right' => 90,
        'point' || 'quadrilateral' => 360,
        _ => 180,
      };

  /// Adds the steps "angles at [place] add up to the total; add the known
  /// angles; take them away".
  static void _takeAway(StepWriter w, String place, List<int> known) {
    final s = w.strings;
    final total = _total(place);
    final answer = total - _sum(known);
    if (known.length == 1) {
      w.add(
        s.stepAngleFact(place, _deg(s, total)),
        Expr([total, Op.minus, known.single]).equals(answer),
      );
      return;
    }
    w.add(s.stepAngleFact(place, _deg(s, total)));
    w.add(s.stepAddKnownAngles(), _addition(known));
    w.add(
      s.stepTakeFromTotal(_deg(s, total)),
      Expr([total, Op.minus, _sum(known)]).equals(answer),
    );
  }

  /// The missing angle on a straight line (one or two known), around a
  /// point (two or three known) or in a right angle; multiples of 5°, every
  /// angle at least 10° (5° in a right angle).
  Question _missing(QuestionContext ctx, String place) {
    final rng = ctx.rng;
    final total = _total(place);
    final count = switch (place) {
      'right' => 1,
      'line' => rng.nextBool() ? 1 : 2,
      _ => rng.nextBool() ? 2 : 3,
    };
    final least = place == 'right' ? 5 : 10;
    final known = ctx.retry(
      () {
        final k = [
          for (var i = 0; i < count; i++)
            5 * rng.nextIntInRange(least ~/ 5, _largest(place) ~/ 5),
        ];
        final rest = total - _sum(k);
        return rest >= least && rest != 180 && !k.contains(180) ? k : null;
      },
      what: 'angles that leave a missing angle',
    );
    final s = ctx.strings;
    final w = StepWriter(ctx);
    _takeAway(w, place, known);
    return _build(
      ctx,
      w,
      prompt: s.promptMissingAngle(
        place,
        [for (final k in known) _deg(s, k)],
      ),
      value: total - _sum(known),
      kind: 'missing',
      detail: place,
      angles: known,
    );
  }

  /// Two angles of a triangle, each at least 10°, leaving at least 10°.
  Question _triangle(QuestionContext ctx) {
    final rng = ctx.rng;
    final known = ctx.retry(
      () {
        final a = rng.nextIntInRange(10, 150);
        final b = rng.nextIntInRange(10, 150);
        return 180 - a - b >= 10 ? [a, b] : null;
      },
      what: 'two angles of a triangle',
    );
    final s = ctx.strings;
    final w = StepWriter(ctx);
    _takeAway(w, 'triangle', known);
    return _build(
      ctx,
      w,
      prompt: s.promptTriangleThirdAngle(_deg(s, known[0]), _deg(s, known[1])),
      value: 180 - _sum(known),
      kind: 'triangle',
      detail: '',
      angles: known,
    );
  }

  /// Three angles of a quadrilateral, 40°–170°, leaving 20°–170°.
  Question _quadrilateral(QuestionContext ctx) {
    final rng = ctx.rng;
    final known = ctx.retry(
      () {
        final k = [for (var i = 0; i < 3; i++) rng.nextIntInRange(40, 170)];
        final rest = 360 - _sum(k);
        return rest >= 20 && rest <= 170 ? k : null;
      },
      what: 'three angles of a quadrilateral',
    );
    final s = ctx.strings;
    final w = StepWriter(ctx);
    _takeAway(w, 'quadrilateral', known);
    return _build(
      ctx,
      w,
      prompt: s.promptQuadrilateralFourthAngle(
        [for (final k in known) _deg(s, k)],
      ),
      value: 360 - _sum(known),
      kind: 'quadrilateral',
      detail: '',
      angles: known,
    );
  }

  /// An isosceles triangle with the angle between the equal sides given
  /// (even, 20°–160°, so the other two are whole) or the two equal angles
  /// given (20°–85°).
  Question _isosceles(QuestionContext ctx, {required bool apex}) {
    final rng = ctx.rng;
    final given =
        apex ? 2 * rng.nextIntInRange(10, 80) : rng.nextIntInRange(20, 85);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final int value;
    if (apex) {
      final rest = 180 - given;
      value = rest ~/ 2;
      w.add(
        s.stepIsoscelesEqualAngles(),
        Expr([180, Op.minus, given]).equals(rest),
      );
      w.add(s.stepShareBetweenTwo(), Expr([rest, Op.divide, 2]).equals(value));
    } else {
      value = 180 - 2 * given;
      w.add(s.stepTwoEqualAngles(), _addition([given, given]));
      w.add(
        s.stepTakeFromTotal(_deg(s, 180)),
        Expr([180, Op.minus, 2 * given]).equals(value),
      );
    }
    return _build(
      ctx,
      w,
      prompt: s.promptIsoscelesAngle(_deg(s, given), apex: apex),
      value: value,
      kind: 'isosceles',
      detail: apex ? 'apex' : 'base',
      angles: [given],
      each: apex,
    );
  }

  /// Two crossing lines with one angle of 20°–160° (not 90°).
  Question _crossing(QuestionContext ctx, {required bool opposite}) {
    final a = _notRight(ctx);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    if (opposite) {
      w.add(s.stepVerticallyOpposite());
    } else {
      _takeAway(w, 'line', [a]);
    }
    return _build(
      ctx,
      w,
      prompt: s.promptCrossingLines(_deg(s, a), opposite: opposite),
      value: opposite ? a : 180 - a,
      kind: 'crossing',
      detail: opposite ? 'opposite' : 'adjacent',
      angles: [a],
    );
  }

  static int _notRight(QuestionContext ctx) => ctx.retry(
        () {
          final a = ctx.rng.nextIntInRange(20, 160);
          return a == 90 ? null : a;
        },
        what: 'an angle that is not a right angle',
      );

  /// A line across two parallel lines with one angle of 20°–160° (not
  /// 90°); asks for its alternate, corresponding or co-interior angle.
  Question _parallel(QuestionContext ctx) {
    final a = _notRight(ctx);
    final relation =
        ctx.rng.pick(const ['alternate', 'corresponding', 'co_interior']);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final coInterior = relation == 'co_interior';
    w.add(
      s.stepParallelRule(relation),
      coInterior ? Expr([180, Op.minus, a]).equals(180 - a) : null,
    );
    return _build(
      ctx,
      w,
      prompt: s.promptParallelLines(_deg(s, a), relation),
      value: coInterior ? 180 - a : a,
      kind: 'parallel',
      detail: relation,
      angles: [a],
    );
  }

  /// Each exterior or interior angle of a regular polygon.
  Question _regularPolygon(QuestionContext ctx, {required bool exterior}) {
    final n = ctx.rng.pick(regularPolygonSides);
    final e = 360 ~/ n;
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(s.stepExteriorAnglesSum(), Expr([360, Op.divide, n]).equals(e));
    if (!exterior) {
      w.add(
        s.stepInteriorFromExterior(),
        Expr([180, Op.minus, e]).equals(180 - e),
      );
    }
    return _build(
      ctx,
      w,
      prompt: s.promptPolygonAngle(s.regularPolygon(n), exterior: exterior),
      value: exterior ? e : 180 - e,
      kind: 'polygon',
      detail: exterior ? 'exterior' : 'interior',
      angles: const [],
      sides: n,
    );
  }

  /// The sum of the interior angles of a polygon.
  Question _polygonSum(QuestionContext ctx) {
    final n = ctx.rng.pick(polygonSumSides);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final sum = (n - 2) * 180;
    w.add(
      s.stepPolygonTriangles(n, n - 2),
      Expr([n - 2, Op.times, 180]).equals(sum),
    );
    return _build(
      ctx,
      w,
      prompt: s.promptPolygonAngleSum(s.polygon(n)),
      value: sum,
      kind: 'polygon',
      detail: 'sum',
      angles: const [],
      sides: n,
      sum: true,
    );
  }

  /// The answer for a polygon question, or `null` when a regular
  /// polygon's angle would not be whole.
  static int? _polygonAnswer(String detail, int sides) {
    if (detail == 'sum') return (sides - 2) * 180;
    if (sides < 3 || 360 % sides != 0) return null;
    return detail == 'exterior' ? 360 ~/ sides : 180 - 360 ~/ sides;
  }

  static List<int> _angles(Question q) =>
      [for (final v in q.metadata['angles']! as List<Object>) v as int];

  /// The mistakes for [question] (spec §9, D83), the most instructive
  /// first. Values that are not positive are left out later.
  ///
  /// - Missing angles: the wrong total (360° for 180°, 180° for 360°, 180°
  ///   or 360° for a right angle, 90° for a line); only one of the known
  ///   angles taken away.
  /// - Triangles: 360° for the total; only one of the known angles taken
  ///   away; 90° for the total. Quadrilaterals: only two of the three
  ///   known angles taken away (180° for the total is left out: it is
  ///   almost always negative).
  /// - Isosceles, the angle between the equal sides given: not halved;
  ///   the given angle taken as one of the equal pair (so the answer is the
  ///   given angle, or 180° − 2 × it); 360° shared instead of 180°.
  ///   The equal angles given: only one taken away; the answer taken as
  ///   equal to them; worked as if the given angle were between the equal
  ///   sides; 360° instead of 180°.
  /// - Crossing and parallel lines: equal and supplementary swapped
  ///   (a ↔ 180° − a); 360° − a, and 360° − 2a for an equal angle.
  /// - Regular polygons: the exterior for the interior angle and the
  ///   other way round; the interior angle sum; 360° − the exterior angle.
  /// - Interior angle sums: n × 180°, (n − 1) × 180°, one interior angle
  ///   of the regular polygon instead of the sum, the exterior angle sum
  ///   360°, (n − 2) × 360°.
  @visibleForTesting
  List<int> mistakes(Question question) {
    final known = _angles(question);
    final detail = question.metadata['detail']! as String;
    final answer = (question.answer as IntegerAnswer).value;
    switch (question.metadata['kind']) {
      case 'missing':
        final s = _sum(known);
        return switch (detail) {
          'right' => [180 - s, 360 - s],
          'point' => [180 - s, for (final k in known) 360 - k],
          _ => [
              360 - s,
              90 - s,
              if (known.length > 1) ...[for (final k in known) 180 - k],
            ],
        };
      case 'triangle':
        final s = _sum(known);
        return [360 - s, for (final k in known) 180 - k, 90 - s];
      case 'quadrilateral':
        final [a, b, c] = known;
        return [360 - a - b, 360 - b - c, 360 - a - c];
      case 'isosceles':
        final g = known.single;
        return detail == 'apex'
            ? [180 - g, g, 180 - 2 * g, if (g.isEven) (360 - g) ~/ 2]
            : [180 - g, g, if (g.isEven) (180 - g) ~/ 2, 360 - 2 * g];
      case 'crossing' || 'parallel':
        final a = known.single;
        return [
          if (answer == a) 180 - a else a,
          360 - a,
          if (answer == a) 360 - 2 * a,
        ];
      default: // polygon
        final n = question.metadata['sides']! as int;
        final e = 360 ~/ n;
        return switch (detail) {
          'exterior' => [180 - e, (n - 2) * 180, 360 - e],
          'interior' => [e, (n - 2) * 180, 360 - e],
          _ => [
              n * 180,
              (n - 1) * 180,
              if (360 % n == 0) 180 - 360 ~/ n,
              360,
              (n - 2) * 360,
            ],
        };
    }
  }

  /// The [mistakes] for [question], ordered by [arrange]. Nearby angles
  /// are 10° steps (180° for interior angle sums, which are always
  /// multiples of 180°), below the largest the answer could be: 90° for a
  /// part of a right angle or a base angle of an isosceles triangle, 180°
  /// for other angles at a line, in a triangle or of a polygon, 360°
  /// around a point or in a quadrilateral.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final detail = question.metadata['detail']! as String;
    final answer = (question.answer as IntegerAnswer).value;
    final sum = detail == 'sum';
    final limit = switch (question.metadata['kind']) {
      'missing' => _total(detail),
      'quadrilateral' => 360,
      'isosceles' => detail == 'apex' ? 90 : 180,
      _ => sum ? null : 180,
    };
    return [
      for (final v in arrange(
        mistakes(question),
        answer,
        ctx.rng,
        step: sum ? 180 : 10,
        limit: limit,
      ))
        IntegerAnswer(v, unit: _unit),
    ];
  }

  /// Orders [mistakes] (the most instructive first) and nearby angles so
  /// that the answer's place among the sorted choices is spread evenly
  /// (D83). Angle mistakes mostly land above the answer (360° for 180°),
  /// so on their own they would make the answer the smallest choice.
  ///
  /// A seeded share of the choices, 0, 1/3, 2/3 or all of them, goes below
  /// the answer, whatever the number of choices (weighted towards fewer): the slots follow a
  /// repeating pattern of three from a seeded starting point, each slot
  /// taking the next mistake on its
  /// side, or a nearby angle when that side has no mistakes left. Nearby
  /// angles are a multiple of [step] away (so they keep the answer's last
  /// digit), odd multiples on one side and even ones on the other (so no
  /// two are mirror images around the answer), positive and below [limit]
  /// when given. Everything left over follows, then every step and half
  /// step either side, so the pipeline always has enough. Values that are not positive, or equal to [answer], are left
  /// out.
  @visibleForTesting
  static List<int> arrange(
    List<int> mistakes,
    int answer,
    SeededRandom rng, {
    int step = 10,
    int? limit,
  }) {
    final usable = [
      for (final v in mistakes)
        if (v > 0 && v != answer) v,
    ];
    final first = usable.isEmpty ? null : usable.first;
    final rest = usable.skip(1).toList();
    rng.shuffle(rest);
    final ordered = [if (first != null) first, ...rest];
    final oddBelow = rng.nextBool();
    final below = [
      ...ordered.where((v) => v < answer),
      for (var k = 1; k <= 11; k++)
        if (k.isOdd == oddBelow && answer - step * k > 0) answer - step * k,
    ];
    final above = [
      ...ordered.where((v) => v > answer),
      for (var k = 1; k <= 12; k++)
        if (k.isOdd != oddBelow && (limit == null || answer + step * k < limit))
          answer + step * k,
    ];
    // Thirds of the choices below the answer: 0 (25% of the time), 1/3
    // (30%), 2/3 (25%) or all (20%). Slightly weighted towards fewer,
    // because most mistakes land above the answer and every choice below
    // it beyond the mistakes there has to be a nearby angle, while keeping
    // the first choice below the answer close to half the time.
    final draw = rng.nextInt(20);
    final share = draw < 5
        ? 0
        : draw < 11
            ? 1
            : draw < 16
                ? 2
                : 3;
    // A seeded phase, so that the first choice (all an app showing one
    // wrong answer uses) is below the answer share / 3 of the time, not
    // only when every choice is.
    final phase = rng.nextInt(3);
    final result = <int>[];
    var b = 0, a = 0;
    for (var slot = 0; slot < 12; slot++) {
      final t = slot + phase;
      final wantBelow = (t + 1) * share ~/ 3 > t * share ~/ 3;
      if (b < below.length && (wantBelow || a >= above.length)) {
        result.add(below[b++]);
      } else if (a < above.length) {
        result.add(above[a++]);
      }
    }
    // A last resort for many choices in a narrow range (a part of a right
    // angle): every step, then every half step, either side. The pipeline
    // drops any that mirror an earlier choice.
    bool fits(int v) => v > 0 && (limit == null || v < limit);
    final fallback = [
      for (final size in [step, step ~/ 2])
        for (var k = 1; k <= 18; k++) ...[
          if (fits(answer - size * k)) answer - size * k,
          if (fits(answer + size * k)) answer + size * k,
        ],
    ];
    return {
      ...result,
      ...below.skip(b),
      ...above.skip(a),
      ...fallback,
    }.where((v) => v != answer).toList();
  }

  @override
  bool verify(Question question) {
    final known = _angles(question);
    final detail = question.metadata['detail']! as String;
    final int? expected = switch (question.metadata['kind']) {
      'missing' => _total(detail) - _sum(known),
      'triangle' => 180 - _sum(known),
      'quadrilateral' => 360 - _sum(known),
      'isosceles' => detail == 'base'
          ? 180 - 2 * known.single
          : (180 - known.single).isEven
              ? (180 - known.single) ~/ 2
              : null,
      'crossing' => detail == 'opposite' ? known.single : 180 - known.single,
      'parallel' => detail == 'co_interior' ? 180 - known.single : known.single,
      'polygon' => _polygonAnswer(detail, question.metadata['sides']! as int),
      _ => null,
    };
    return expected != null &&
        expected > 0 &&
        question.answer == IntegerAnswer(expected, unit: _unit);
  }
}
