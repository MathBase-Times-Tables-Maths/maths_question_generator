import 'package:meta/meta.dart';

import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Circle questions (spec §8, D87).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | The diameter from the radius, or the radius from the diameter |
/// | Medium | The circumference from the radius or diameter |
/// | Hard | The area from the radius or diameter, the radius or diameter from the circumference, and the area or perimeter of a semicircle |
///
/// Lengths are whole centimetres or, in about a quarter of questions, whole
/// metres. Easy answers are [IntegerAnswer]s; the others use the
/// calculator's π and are [DecimalAnswer]s rounded to 1 decimal place, with
/// the unit `cm`, `m`, `cm²` or `m²`. π is a fixed 16-digit integer and all
/// rounding is done with [BigInt]s, so no `double` ever influences an
/// answer. The metadata keeps `kind`, `asks`, `given` (`radius`,
/// `diameter` or `circumference`), `value` (the given length) and `unit`.
final class CirclesGenerator extends QuestionGenerator {
  /// Creates a circles generator.
  CirclesGenerator();

  @override
  TopicKey get topic => Topic.circles;

  /// Answers are never negative.
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  /// The same circle and question is a repeat, whatever the unit.
  @override
  String dedupeKey(Question question) => [
        question.metadata['kind'],
        question.metadata['asks'],
        question.metadata['given'],
        question.metadata['value'],
      ].join('|');

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeCircles(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final unit = ctx.rng.nextInt(4) == 0 ? 'm' : 'cm';
    return switch (ctx.difficulty) {
      Difficulty.easy => _radiusDiameter(ctx, unit),
      Difficulty.medium => _circumference(ctx, unit),
      Difficulty.hard => switch (ctx.rng.nextInt(3)) {
          0 => _area(ctx, unit),
          1 => _fromCircumference(ctx, unit),
          _ => _semicircle(ctx, unit, area: ctx.rng.nextBool()),
        },
    };
  }

  /// π × 10¹⁵, to the nearest integer.
  static final BigInt _pi = BigInt.parse('3141592653589793');

  static final BigInt _e15 = BigInt.from(10).pow(15);

  /// [num] / [den] × π^[piPower] (a negative power divides by π), in units
  /// of 10⁻¹⁵.
  @visibleForTesting
  static BigInt exact(int num, int den, {int piPower = 1}) {
    var top = BigInt.from(num) * _e15;
    var bottom = BigInt.from(den);
    for (var i = 0; i < piPower; i++) {
      top *= _pi;
      bottom *= _e15;
    }
    for (var i = 0; i > piPower; i--) {
      top *= _e15;
      bottom *= _pi;
    }
    return top ~/ bottom;
  }

  /// [value] (in units of 10⁻¹⁵) rounded to 1 decimal place, in tenths.
  @visibleForTesting
  static int roundTenths(BigInt value) =>
      ((value + BigInt.from(5) * BigInt.from(10).pow(13)) ~/
              BigInt.from(10).pow(14))
          .toInt();

  /// [value] cut off (not rounded) after 1 decimal place, in tenths.
  @visibleForTesting
  static int cutTenths(BigInt value) =>
      (value ~/ BigInt.from(10).pow(14)).toInt();

  /// [value] rounded to the nearest whole number, in tenths.
  @visibleForTesting
  static int wholeTenths(BigInt value) =>
      ((value + BigInt.from(5) * BigInt.from(10).pow(14)) ~/ _e15).toInt() * 10;

  /// [value] cut off after 3 decimal places and followed by "…", for the
  /// worked steps.
  static DecimalTerm _long(BigInt value) => DecimalTerm(
        (value ~/ BigInt.from(10).pow(12)).toInt(),
        3,
        continues: true,
      );

  static String _squared(String unit) => '$unit²';

  static String _len(MathsStrings s, int value, String unit) =>
      s.withUnit(s.formatInteger(value), unit);

  static String _answerUnit(String unit, String asks) =>
      asks == 'area' ? _squared(unit) : unit;

  static DecimalAnswer _tenths(int tenths, String unit, String asks) =>
      DecimalAnswer(tenths, 1, unit: _answerUnit(unit, asks));

  /// Rounds [value] to 1 decimal place in a step and closes with the
  /// answer.
  static void _roundAndClose(
    StepWriter w,
    BigInt value,
    String unit,
    String asks,
  ) {
    final s = w.strings;
    final tenths = roundTenths(value);
    w.add(
      s.stepRoundToOneDecimalPlace(),
      Expr([_long(value), Op.approx, DecimalTerm(tenths, 1)]),
    );
    final shown =
        s.withUnit(s.formatDecimal(tenths, 1), _answerUnit(unit, asks));
    w.add(switch (asks) {
      'area' => s.stepAreaIs(shown),
      'perimeter' => s.stepPerimeterIs(shown),
      'circumference' => s.stepCircumferenceIs(shown),
      'radius' => s.stepRadiusIs(shown),
      _ => s.stepDiameterIs(shown),
    });
  }

  static Question _build(
    QuestionContext ctx,
    StepWriter w, {
    required String prompt,
    required Answer answer,
    required String unit,
    required String kind,
    required String asks,
    required String given,
    required int value,
  }) =>
      ctx.question(
        prompt: prompt,
        answer: answer,
        steps: w.steps,
        metadata: {
          'kind': kind,
          'asks': asks,
          'given': given,
          'value': value,
          'unit': unit,
        },
      );

  /// The diameter from a radius of 2–20, or the radius from an even
  /// diameter of 4–40.
  Question _radiusDiameter(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final givenRadius = rng.nextBool();
    final value =
        givenRadius ? rng.nextIntInRange(2, 20) : 2 * rng.nextIntInRange(2, 20);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final int answer;
    if (givenRadius) {
      answer = 2 * value;
      w.add(
        s.stepDiameterFromRadius(),
        Expr([value, Op.times, 2]).equals(answer),
      );
      w.add(s.stepDiameterIs(_len(s, answer, unit)));
    } else {
      answer = value ~/ 2;
      w.add(
        s.stepRadiusFromDiameter(),
        Expr([value, Op.divide, 2]).equals(answer),
      );
      w.add(s.stepRadiusIs(_len(s, answer, unit)));
    }
    return _build(
      ctx,
      w,
      prompt: s.promptRadiusOrDiameter(
        _len(s, value, unit),
        givenRadius: givenRadius,
      ),
      answer: IntegerAnswer(answer, unit: unit),
      unit: unit,
      kind: 'radius_diameter',
      asks: givenRadius ? 'diameter' : 'radius',
      given: givenRadius ? 'radius' : 'diameter',
      value: value,
    );
  }

  /// Writes the step from a given radius to the diameter, or from a given
  /// diameter to the radius, and returns the diameter.
  static int _diameter(StepWriter w, int value, {required bool givenRadius}) {
    if (!givenRadius) return value;
    w.add(
      w.strings.stepDiameterFromRadius(),
      Expr([value, Op.times, 2]).equals(2 * value),
    );
    return 2 * value;
  }

  /// The circumference from a radius of 2–20 or a diameter of 2–40.
  Question _circumference(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final givenRadius = rng.nextBool();
    final value =
        givenRadius ? rng.nextIntInRange(2, 20) : rng.nextIntInRange(2, 40);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(s.stepCircumferenceFormula());
    final d = _diameter(w, value, givenRadius: givenRadius);
    final c = exact(d, 1);
    w.add(s.stepTimesPi(), Expr([Op.pi, Op.times, d]).equals(_long(c)));
    _roundAndClose(w, c, unit, 'circumference');
    return _build(
      ctx,
      w,
      prompt: s.promptCircumference(
        _len(s, value, unit),
        givenRadius: givenRadius,
      ),
      answer: _tenths(roundTenths(c), unit, 'circumference'),
      unit: unit,
      kind: 'circumference',
      asks: 'circumference',
      given: givenRadius ? 'radius' : 'diameter',
      value: value,
    );
  }

  /// The area from a radius of 2–15 or an even diameter of 4–30.
  Question _area(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final givenRadius = rng.nextBool();
    final value =
        givenRadius ? rng.nextIntInRange(2, 15) : 2 * rng.nextIntInRange(2, 15);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(s.stepCircleAreaFormula());
    final r = givenRadius ? value : value ~/ 2;
    if (!givenRadius) {
      w.add(
        s.stepRadiusFromDiameter(),
        Expr([value, Op.divide, 2]).equals(r),
      );
    }
    w.add(s.stepSquareRadius(), Expr([r, Op.times, r]).equals(r * r));
    final a = exact(r * r, 1);
    w.add(s.stepTimesPi(), Expr([Op.pi, Op.times, r * r]).equals(_long(a)));
    _roundAndClose(w, a, unit, 'area');
    return _build(
      ctx,
      w,
      prompt: s.promptCircleArea(
        _len(s, value, unit),
        givenRadius: givenRadius,
      ),
      answer: _tenths(roundTenths(a), unit, 'area'),
      unit: unit,
      kind: 'area',
      asks: 'area',
      given: givenRadius ? 'radius' : 'diameter',
      value: value,
    );
  }

  /// The diameter or radius from a whole-number circumference of 10–100.
  Question _fromCircumference(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final c = rng.nextIntInRange(10, 100);
    final askRadius = rng.nextBool();
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final d = exact(c, 1, piPower: -1);
    w.add(
      s.stepDiameterFromCircumference(),
      Expr([c, Op.divide, Op.pi]).equals(_long(d)),
    );
    var result = d;
    if (askRadius) {
      result = exact(c, 2, piPower: -1);
      w.add(
        s.stepRadiusFromDiameter(),
        Expr([_long(d), Op.divide, 2]).equals(_long(result)),
      );
    }
    final asks = askRadius ? 'radius' : 'diameter';
    _roundAndClose(w, result, unit, asks);
    return _build(
      ctx,
      w,
      prompt: s.promptFromCircumference(
        _len(s, c, unit),
        askRadius: askRadius,
      ),
      answer: _tenths(roundTenths(result), unit, asks),
      unit: unit,
      kind: 'from_circumference',
      asks: asks,
      given: 'circumference',
      value: c,
    );
  }

  /// The area or perimeter of a semicircle with an even diameter of 4–20.
  Question _semicircle(QuestionContext ctx, String unit, {required bool area}) {
    final d = 2 * ctx.rng.nextIntInRange(2, 10);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final BigInt value;
    if (area) {
      final r = d ~/ 2;
      w.add(s.stepCircleAreaFormula());
      w.add(s.stepRadiusFromDiameter(), Expr([d, Op.divide, 2]).equals(r));
      w.add(s.stepSquareRadius(), Expr([r, Op.times, r]).equals(r * r));
      final whole = exact(r * r, 1);
      w.add(
        s.stepTimesPi(),
        Expr([Op.pi, Op.times, r * r]).equals(_long(whole)),
      );
      value = exact(r * r, 2);
      w.add(
        s.stepSemicircleHalf(),
        Expr([_long(whole), Op.divide, 2]).equals(_long(value)),
      );
    } else {
      final curved = exact(d, 2);
      w.add(
        s.stepCurvedEdge(),
        Expr([Op.pi, Op.times, d, Op.divide, 2]).equals(_long(curved)),
      );
      value = exact(d, 2) + BigInt.from(d) * _e15;
      w.add(
        s.stepAddStraightEdge(),
        Expr([_long(curved), Op.plus, d]).equals(_long(value)),
      );
    }
    final asks = area ? 'area' : 'perimeter';
    _roundAndClose(w, value, unit, asks);
    return _build(
      ctx,
      w,
      prompt: s.promptSemicircle(_len(s, d, unit), area: area),
      answer: _tenths(roundTenths(value), unit, asks),
      unit: unit,
      kind: 'semicircle',
      asks: asks,
      given: 'diameter',
      value: d,
    );
  }

  /// The exact answer to [question], in units of 10⁻¹⁵, or `null` for
  /// the radius and diameter questions, whose answers are whole.
  static BigInt? _exactAnswer(Question question) {
    final value = question.metadata['value']! as int;
    final radius = question.metadata['given'] == 'radius';
    final d = radius ? 2 * value : value;
    return switch ((question.metadata['kind'], question.metadata['asks'])) {
      ('circumference', _) => exact(d, 1),
      ('area', _) => exact(d * d, 4),
      ('from_circumference', 'radius') => exact(value, 2, piPower: -1),
      ('from_circumference', _) => exact(value, 1, piPower: -1),
      ('semicircle', 'area') => exact(d * d, 8),
      ('semicircle', _) => exact(d, 2) + BigInt.from(d) * _e15,
      _ => null,
    };
  }

  /// Mistake-based distractors (spec §9, D87), the most instructive first.
  ///
  /// - Radius and diameter: doubled instead of halved or halved instead of
  ///   doubled, then the given length unchanged.
  /// - Circumference: the radius used as the diameter (given the radius,
  ///   π × r) or the diameter as the radius (given the diameter, 2 × π ×
  ///   d); then the area formula (π × r²), cut off instead of rounded,
  ///   rounded to a whole number, π taken as 3.
  /// - Area: the diameter used as the radius (π × d²), or, given the
  ///   radius, the radius halved as if it were a diameter; then 2 × π × r,
  ///   (π × r)², cut off, rounded to a whole number, π taken as 3.
  /// - From the circumference: the radius given for the diameter or the
  ///   diameter for the radius; then multiplied by π instead of dividing,
  ///   cut off, rounded to a whole number, π taken as 3.
  /// - Semicircle area: not halved; then the diameter used as the radius
  ///   (halved), cut off, rounded to a whole number, π taken as 3.
  /// - Semicircle perimeter: the straight edge left out; then the whole
  ///   circumference + the diameter, the whole circumference, cut off,
  ///   rounded to a whole number, π taken as 3.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final kind = question.metadata['kind']! as String;
    final asks = question.metadata['asks']! as String;
    final unit = question.metadata['unit']! as String;
    final value = question.metadata['value']! as int;
    final radius = question.metadata['given'] == 'radius';
    if (kind == 'radius_diameter') {
      final wrong =
          radius ? [if (value.isEven) value ~/ 2, value] : [2 * value, value];
      return [
        for (final v in wrong)
          if (v > 0) IntegerAnswer(v, unit: unit),
      ];
    }
    final answer = _exactAnswer(question)!;
    final d = radius ? 2 * value : value;
    final r2 = d * d; // 4 × r², so r² = r2 / 4.
    final BigInt? first;
    final List<BigInt> others;
    final int threeTimesNum;
    final int threeTimesDen;
    switch ((kind, asks)) {
      case ('circumference', _):
        first = radius ? exact(value, 1) : exact(2 * d, 1);
        others = [exact(r2, 4)];
        (threeTimesNum, threeTimesDen) = (3 * d, 1);
      case ('area', _):
        first = radius ? exact(r2, 16) : exact(r2, 1);
        others = [exact(d, 1), exact(r2, 4, piPower: 2)];
        (threeTimesNum, threeTimesDen) = (3 * r2, 4);
      case ('from_circumference', _):
        first = asks == 'radius'
            ? exact(value, 1, piPower: -1)
            : exact(value, 2, piPower: -1);
        others = [exact(value, 1)];
        (threeTimesNum, threeTimesDen) =
            asks == 'radius' ? (value, 6) : (value, 3);
      case ('semicircle', 'area'):
        first = exact(r2, 4);
        others = [exact(r2, 2)];
        (threeTimesNum, threeTimesDen) = (3 * r2, 8);
      default: // semicircle perimeter
        first = exact(d, 2);
        others = [
          exact(d, 1) + BigInt.from(d) * _e15,
          exact(d, 1),
        ];
        (threeTimesNum, threeTimesDen) = (3 * d + 2 * d, 2);
    }
    final tenths = <int>[
      roundTenths(first),
      for (final v in others) roundTenths(v),
      cutTenths(answer),
      wholeTenths(answer),
      // π taken as 3: exact, so rounding to tenths is enough.
      (20 * threeTimesNum + threeTimesDen) ~/ (2 * threeTimesDen),
    ];
    return [
      for (final t in tenths)
        if (t > 0) _tenths(t, unit, asks),
    ];
  }

  @override
  bool verify(Question question) {
    final unit = question.metadata['unit']! as String;
    final asks = question.metadata['asks']! as String;
    final value = question.metadata['value']! as int;
    if (question.metadata['kind'] == 'radius_diameter') {
      final expected = asks == 'diameter' ? 2 * value : value ~/ 2;
      return value > 0 &&
          (asks == 'diameter' || value.isEven) &&
          question.answer == IntegerAnswer(expected, unit: unit);
    }
    final exactValue = _exactAnswer(question);
    return exactValue != null &&
        exactValue > BigInt.zero &&
        question.answer == _tenths(roundTenths(exactValue), unit, asks);
  }
}
