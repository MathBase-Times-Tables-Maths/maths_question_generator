import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Area and perimeter questions (spec §8, D81).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | The area or perimeter of a rectangle or square with sides 2–12 |
/// | Medium | A rectangle's missing side from its area or perimeter, or the area of a triangle (½ × base × height) |
/// | Hard | The area or perimeter of an L-shape (a rectangle with a corner cut out), or the area of a parallelogram or trapezium |
///
/// Shapes are described in words. Lengths are whole centimetres or, in
/// about a quarter of questions, whole metres. Answers are
/// [IntegerAnswer]s with the unit `cm`, `m`, `cm²` or `m²` (D82), and the
/// metadata keeps the shape and its measurements so that a diagram can be
/// drawn from it: `sides` is `[length, width]` for rectangles, squares and
/// missing sides, `[base, height]` for triangles, `[base, slant, height]`
/// for parallelograms, `[a, b, height]` for trapeziums and `[length,
/// width, cut along the length, cut along the width]` for L-shapes.
final class AreaAndPerimeterGenerator extends QuestionGenerator {
  /// Creates an area and perimeter generator.
  AreaAndPerimeterGenerator();

  @override
  TopicKey get topic => Topic.areaAndPerimeter;

  /// Answers are never negative.
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  /// The same shape with the same measurements and question is a repeat,
  /// whatever the unit.
  @override
  String dedupeKey(Question question) => [
        question.metadata['kind'],
        question.metadata['asks'],
        question.metadata['sides'],
      ].join('|');

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeAreaAndPerimeter(difficulty);

  @override
  Question generate(QuestionContext ctx) {
    final unit = ctx.rng.nextInt(4) == 0 ? 'm' : 'cm';
    return switch (ctx.difficulty) {
      Difficulty.easy => _rectangle(ctx, unit),
      Difficulty.medium =>
        ctx.rng.nextBool() ? _missingSide(ctx, unit) : _triangle(ctx, unit),
      Difficulty.hard => switch (ctx.rng.nextInt(4)) {
          0 => _lShape(ctx, unit, area: true),
          1 => _lShape(ctx, unit, area: false),
          2 => _parallelogram(ctx, unit),
          _ => _trapezium(ctx, unit),
        },
    };
  }

  static String _squared(String unit) => '$unit²';

  static String _len(MathsStrings s, int value, String unit) =>
      s.withUnit(s.formatInteger(value), unit);

  static IntegerAnswer _answer(int value, String unit, String asks) =>
      IntegerAnswer(value, unit: asks == 'area' ? _squared(unit) : unit);

  static void _close(StepWriter w, int value, String unit, String asks) {
    final s = w.strings;
    final shown = s.withUnit(
      w.n(value),
      asks == 'area' ? _squared(unit) : unit,
    );
    w.add(switch (asks) {
      'area' => s.stepAreaIs(shown),
      'perimeter' => s.stepPerimeterIs(shown),
      _ => s.stepLengthIs(shown),
    });
  }

  static Question _build(
    QuestionContext ctx,
    StepWriter w, {
    required String prompt,
    required int value,
    required String unit,
    required String kind,
    required String asks,
    required List<int> sides,
  }) {
    _close(w, value, unit, asks);
    return ctx.question(
      prompt: prompt,
      answer: _answer(value, unit, asks),
      steps: w.steps,
      metadata: {
        'kind': kind,
        'asks': asks,
        'unit': unit,
        'sides': sides,
      },
    );
  }

  /// A rectangle (or, a quarter of the time, a square) with sides 2–12;
  /// asks for its area or perimeter.
  Question _rectangle(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final square = rng.nextInt(4) == 0;
    final (length, width) = square
        ? (rng.nextIntInRange(2, 12), null)
        : ctx.retry(
            () {
              final l = rng.nextIntInRange(3, 12);
              final w = rng.nextIntInRange(2, 12);
              return w < l ? (l, w) : null;
            },
            what: 'a rectangle',
          );
    final area = rng.nextBool();
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final wide = width ?? length;
    final int value;
    if (area) {
      value = length * wide;
      w.add(
        square ? s.stepSquareArea() : s.stepRectangleArea(),
        Expr([length, Op.times, wide]).equals(value),
      );
    } else {
      value = 2 * (length + wide);
      w.add(
        s.stepAddFourSides(),
        Expr([length, Op.plus, wide, Op.plus, length, Op.plus, wide])
            .equals(value),
      );
    }
    return _build(
      ctx,
      w,
      prompt: s.promptRectangle(
        _len(s, length, unit),
        width == null ? null : _len(s, width, unit),
        area: area,
      ),
      value: value,
      unit: unit,
      kind: square ? 'square' : 'rectangle',
      asks: area ? 'area' : 'perimeter',
      sides: [length, wide],
    );
  }

  /// A rectangle's length from its area or perimeter and its width.
  Question _missingSide(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final (length, width) = ctx.retry(
      () {
        final l = rng.nextIntInRange(3, 15);
        final w = rng.nextIntInRange(2, 12);
        return w < l ? (l, w) : null;
      },
      what: 'a rectangle',
    );
    final fromArea = rng.nextBool();
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final String given;
    if (fromArea) {
      final area = length * width;
      given = _len(s, area, _squared(unit));
      w.add(
        s.stepLengthFromArea(),
        Expr([area, Op.divide, width]).equals(length),
      );
    } else {
      final perimeter = 2 * (length + width);
      given = _len(s, perimeter, unit);
      w.add(
        s.stepHalfPerimeter(),
        Expr([perimeter, Op.divide, 2]).equals(length + width),
      );
      w.add(
        s.stepTakeAwayWidth(),
        Expr([length + width, Op.minus, width]).equals(length),
      );
    }
    return _build(
      ctx,
      w,
      prompt: s.promptMissingSide(
        given,
        _len(s, width, unit),
        fromArea: fromArea,
      ),
      value: length,
      unit: unit,
      kind: fromArea ? 'side_from_area' : 'side_from_perimeter',
      asks: 'length',
      sides: [length, width],
    );
  }

  /// A triangle with an even base × height, so the area is whole.
  Question _triangle(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final (base, height) = ctx.retry(
      () {
        final b = rng.nextIntInRange(2, 20);
        final h = rng.nextIntInRange(2, 12);
        return b * h % 2 == 0 ? (b, h) : null;
      },
      what: 'a triangle with a whole-number area',
    );
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final product = base * height;
    w.add(
      s.stepBaseTimesHeight(),
      Expr([base, Op.times, height]).equals(product),
    );
    w.add(
      s.stepHalveTriangle(),
      Expr([product, Op.divide, 2]).equals(product ~/ 2),
    );
    return _build(
      ctx,
      w,
      prompt: s.promptTriangleArea(
        _len(s, base, unit),
        _len(s, height, unit),
      ),
      value: product ~/ 2,
      unit: unit,
      kind: 'triangle',
      asks: 'area',
      sides: [base, height],
    );
  }

  /// A rectangle with a smaller rectangle cut from one corner.
  Question _lShape(QuestionContext ctx, String unit, {required bool area}) {
    final rng = ctx.rng;
    final width = rng.nextIntInRange(5, 12);
    final length = rng.nextIntInRange(width + 1, 15);
    final cutLength = rng.nextIntInRange(2, length - 2);
    final cutWidth = rng.nextIntInRange(2, width - 2);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final int value;
    if (area) {
      final whole = length * width;
      final cut = cutLength * cutWidth;
      value = whole - cut;
      w.add(
        s.stepWholeRectangle(),
        Expr([length, Op.times, width]).equals(whole),
      );
      w.add(
        s.stepCutOutArea(),
        Expr([cutLength, Op.times, cutWidth]).equals(cut),
      );
      w.add(s.stepTakeAwayCutOut(), Expr([whole, Op.minus, cut]).equals(value));
    } else {
      value = 2 * (length + width);
      w.add(
        s.stepLShapePerimeter(),
        Expr([length, Op.plus, width, Op.plus, length, Op.plus, width])
            .equals(value),
      );
    }
    return _build(
      ctx,
      w,
      prompt: s.promptLShape(
        _len(s, length, unit),
        _len(s, width, unit),
        _len(s, cutLength, unit),
        _len(s, cutWidth, unit),
        area: area,
      ),
      value: value,
      unit: unit,
      kind: 'l_shape',
      asks: area ? 'area' : 'perimeter',
      sides: [length, width, cutLength, cutWidth],
    );
  }

  /// A parallelogram with a slanted side longer than its height.
  Question _parallelogram(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final base = rng.nextIntInRange(3, 15);
    final height = rng.nextIntInRange(2, 12);
    final slant = height + rng.nextIntInRange(1, 4);
    final s = ctx.strings;
    final w = StepWriter(ctx);
    w.add(
      s.stepParallelogramArea(),
      Expr([base, Op.times, height]).equals(base * height),
    );
    return _build(
      ctx,
      w,
      prompt: s.promptParallelogramArea(
        _len(s, base, unit),
        _len(s, slant, unit),
        _len(s, height, unit),
      ),
      value: base * height,
      unit: unit,
      kind: 'parallelogram',
      asks: 'area',
      sides: [base, slant, height],
    );
  }

  /// A trapezium whose (a + b) × h is even, so the area is whole.
  Question _trapezium(QuestionContext ctx, String unit) {
    final rng = ctx.rng;
    final (a, b, height) = ctx.retry(
      () {
        final a = rng.nextIntInRange(2, 15);
        final b = rng.nextIntInRange(2, 15);
        final h = rng.nextIntInRange(2, 12);
        return a < b && (a + b) * h % 2 == 0 ? (a, b, h) : null;
      },
      what: 'a trapezium with a whole-number area',
    );
    final s = ctx.strings;
    final w = StepWriter(ctx);
    final sum = a + b;
    final product = sum * height;
    w.add(s.stepAddParallelSides(), Expr([a, Op.plus, b]).equals(sum));
    w.add(s.stepTimesHeight(), Expr([sum, Op.times, height]).equals(product));
    w.add(s.stepHalve(), Expr([product, Op.divide, 2]).equals(product ~/ 2));
    return _build(
      ctx,
      w,
      prompt: s.promptTrapeziumArea(
        _len(s, a, unit),
        _len(s, b, unit),
        _len(s, height, unit),
      ),
      value: product ~/ 2,
      unit: unit,
      kind: 'trapezium',
      asks: 'area',
      sides: [a, b, height],
    );
  }

  static List<int> _sides(Question q) =>
      [for (final v in q.metadata['sides']! as List<Object>) v as int];

  /// Mistake-based distractors (spec §9, D81). The first is the most
  /// instructive mistake; the others follow in a seeded order, so that the
  /// answer's place among the sorted choices does not give it away.
  ///
  /// - Rectangles and squares: the area given for the perimeter or the
  ///   perimeter for the area (7 by 4: 28 ↔ 22); then two sides added
  ///   (11), double the area, the length or width squared (areas), three
  ///   sides, four lengths or four widths (perimeters).
  /// - Missing side from the perimeter: the perimeter not halved (P 20,
  ///   width 4 → 16); then stopped at half the perimeter, both widths taken
  ///   away without halving, divided by 4 as if a square, the width taken
  ///   away twice after halving, divided by the width as if an area. From
  ///   the area: the width taken away instead of dividing; then the area
  ///   halved, multiplied by the width, worked as a perimeter, halved as if
  ///   a triangle, the width taken away again.
  /// - Triangles: not halved; then base + height, doubled instead of
  ///   halved, halved twice.
  /// - Trapeziums: not halved; then the longer side × the height, the
  ///   parallel sides multiplied instead of added, all three added, the
  ///   parallel sides taken away instead of added.
  /// - Parallelograms: the slanted side instead of the height; then halved
  ///   as if a triangle, the perimeter, two sides added, slant × height.
  /// - L-shapes: for the area, the cut-out added instead of taken away;
  ///   then the whole rectangle, only one of the two rectangles the L
  ///   splits into, the perimeter. For the perimeter, the cut-out's sides
  ///   taken away; then the area, the cut-out's perimeter added or taken
  ///   away.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final sides = _sides(question);
    final unit = question.metadata['unit']! as String;
    final asks = question.metadata['asks']! as String;
    final square = question.metadata['kind'] == 'square';
    final List<int> values;
    switch (question.metadata['kind']) {
      case 'rectangle' || 'square':
        final [l, w] = sides;
        values = asks == 'area'
            ? [
                2 * (l + w),
                l + w,
                2 * l * w,
                if (!square) ...[l * l, w * w],
              ]
            : [
                l * w,
                l + w,
                if (square) 3 * l else ...[l + w + l, 4 * l, 4 * w],
              ];
      case 'side_from_perimeter':
        final [l, w] = sides;
        final p = 2 * (l + w);
        values = [
          p - w,
          p ~/ 2,
          p - 2 * w,
          if (p % 4 == 0) p ~/ 4,
          l - w,
          if (p % w == 0) p ~/ w,
        ];
      case 'side_from_area':
        final [l, w] = sides;
        final a = l * w;
        values = [
          a - w,
          if (a.isEven) a ~/ 2,
          a * w,
          if (a.isEven) a ~/ 2 - w,
          if (l.isEven) l ~/ 2,
          l - w,
        ];
      case 'triangle':
        final [b, h] = sides;
        values = [
          b * h,
          b + h,
          2 * b * h,
          if (b * h % 4 == 0) b * h ~/ 4,
        ];
      case 'trapezium':
        final [a, b, h] = sides;
        // Not a * h as well: the answer is always halfway between it and
        // b * h, so the pipeline would drop it.
        values = [
          (a + b) * h,
          b * h,
          if ((a * b * h).isEven) a * b * h ~/ 2,
          a + b + h,
          if (((b - a) * h).isEven) (b - a) * h ~/ 2,
        ];
      case 'parallelogram':
        final [b, slant, h] = sides;
        values = [
          b * slant,
          if ((b * h).isEven) b * h ~/ 2,
          2 * (b + slant),
          b + slant,
          slant * h,
        ];
      default: // l_shape
        final [l, w, cl, cw] = sides;
        final p = 2 * (l + w);
        // For the perimeter, not p + cl + cw: the answer is always halfway
        // between it and p - cl - cw.
        values = asks == 'area'
            ? [
                l * w + cl * cw,
                l * w,
                l * (w - cw),
                (l - cl) * w,
                p,
              ]
            : [
                p - cl - cw,
                l * w - cl * cw,
                p + 2 * (cl + cw),
                p - 2 * (cl + cw),
              ];
    }
    // The first mistake is the most instructive and always comes first;
    // the rest are taken in a seeded order, so the answer's place among
    // the sorted choices does not give it away.
    final rest = values.sublist(1);
    ctx.rng.shuffle(rest);
    return [
      for (final v in [values.first, ...rest])
        if (v > 0) _answer(v, unit, asks),
    ];
  }

  @override
  bool verify(Question question) {
    final sides = _sides(question);
    final unit = question.metadata['unit']! as String;
    final asks = question.metadata['asks']! as String;
    final area = asks == 'area';
    final int? expected = switch (question.metadata['kind']) {
      'rectangle' ||
      'square' =>
        area ? sides[0] * sides[1] : 2 * (sides[0] + sides[1]),
      'side_from_area' || 'side_from_perimeter' => sides[0],
      'triangle' => sides[0] * sides[1] ~/ 2,
      'parallelogram' => sides[0] * sides[2],
      'trapezium' => (sides[0] + sides[1]) * sides[2] ~/ 2,
      'l_shape' => area
          ? sides[0] * sides[1] - sides[2] * sides[3]
          : 2 * (sides[0] + sides[1]),
      _ => null,
    };
    return expected != null &&
        expected > 0 &&
        question.answer == _answer(expected, unit, asks);
  }
}
