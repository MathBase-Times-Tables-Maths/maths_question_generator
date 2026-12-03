import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';
import 'options.dart';

/// Times-table facts, including missing factors (spec §8).
///
/// | Difficulty | Facts |
/// |---|---|
/// | Easy | the 1, 2, 5 and 10 tables × 1 to 10 (not 1 × 1) |
/// | Medium | the 2 to 10 tables × 2 to 10 |
/// | Hard | the 2 to 12 tables × 2 to 12; 40% missing factor (`7 × ? = 56`) |
///
/// The table's number appears first or second at random. Answers are never
/// negative.
///
/// [options] can choose the tables, the largest factor and the percentage
/// of missing-factor questions, for every difficulty.
final class TimesTablesGenerator extends QuestionGenerator {
  /// Creates a times-tables generator.
  TimesTablesGenerator({TimesTablesOptions? options})
      : options = options ?? TimesTablesOptions.defaults;

  /// The options in use.
  final TimesTablesOptions options;

  @override
  TopicKey get topic => Topic.timesTables;

  @override
  String get variant => options.variant;

  /// The tables used at [difficulty].
  List<int> tablesFor(Difficulty difficulty) =>
      options.tables ??
      switch (difficulty) {
        Difficulty.easy => const [1, 2, 5, 10],
        Difficulty.medium => const [2, 3, 4, 5, 6, 7, 8, 9, 10],
        Difficulty.hard => const [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
      };

  /// The smallest factor at [difficulty].
  int minFactorFor(Difficulty difficulty) =>
      difficulty == Difficulty.easy ? 1 : 2;

  /// The largest factor at [difficulty].
  int maxFactorFor(Difficulty difficulty) =>
      options.maxFactor ?? (difficulty == Difficulty.hard ? 12 : 10);

  /// The percentage of missing-factor questions at [difficulty].
  int missingPercentFor(Difficulty difficulty) =>
      options.missingFactorPercent ?? (difficulty == Difficulty.hard ? 40 : 0);

  /// Answers are never negative (spec §8).
  @override
  bool negativeAnswersPossible(Difficulty difficulty) => false;

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) {
    final tables = tablesFor(difficulty);
    final percent = missingPercentFor(difficulty);
    // An example built from the tables in use, such as 7 × ? = 56.
    final table = tables.last;
    final factor = maxFactorFor(difficulty) < 8 ? maxFactorFor(difficulty) : 8;
    return strings.describeTimesTables(
      [for (final t in tables) strings.formatInteger(t)],
      strings.formatInteger(minFactorFor(difficulty)),
      strings.formatInteger(maxFactorFor(difficulty)),
      missingPercent: percent == 0
          ? null
          : strings.withUnit(strings.formatInteger(percent), '%'),
      missingExample: percent == 0
          ? null
          : Expr([table, Op.times, Op.missing, Op.equals, table * factor])
              .plain(strings),
    );
  }

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final d = ctx.difficulty;
    final facts = <(int, int)>[
      for (final table in tablesFor(d))
        for (var f = minFactorFor(d); f <= maxFactorFor(d); f++)
          if (table != 1 || f != 1) (table, f),
    ];
    final (table, factor) = rng.pick(facts);
    final tableFirst = rng.nextBool();
    final missing = rng.nextPercent(missingPercentFor(d));
    final missingFirst = rng.nextBool();

    final (x, y) = tableFirst ? (table, factor) : (factor, table);
    final product = x * y;
    final fact = Expr([x, Op.times, y]).equals(product);
    final w = StepWriter(ctx);
    if (!missing) {
      final question = Expr([x, Op.times, y]);
      w.add(w.strings.stepTimesTableFact(w.n(table)), fact);
      w.so(fact);
      return ctx.question(
        prompt: ctx.strings.promptCalculate(question.plain(ctx.strings)),
        latex: ctx.includeLatex ? question.latex(ctx.strings) : null,
        answer: IntegerAnswer(product),
        steps: w.steps,
        metadata: {
          'factors': [x, y],
          'missing': -1,
        },
      );
    }

    final known = missingFirst ? y : x;
    final answer = missingFirst ? x : y;
    final equation = Expr([
      if (missingFirst) Op.missing else x,
      Op.times,
      if (missingFirst) y else Op.missing,
      Op.equals,
      product,
    ]);
    w.add(w.strings.stepCountUpTo(w.n(known), w.n(product)), fact);
    w.add(w.strings.stepMissingNumberIs(w.n(answer)));
    return ctx.question(
      prompt: ctx.strings.promptMissingNumber(equation.plain(ctx.strings)),
      latex: ctx.includeLatex ? equation.latex(ctx.strings) : null,
      answer: IntegerAnswer(answer),
      steps: w.steps,
      metadata: {
        'factors': [x, y],
        'missing': missingFirst ? 0 : 1,
      },
    );
  }

  /// Mistake-based distractors (spec §9). Facts: times-table neighbours,
  /// added instead, digit swap, off by one. Missing factor: wrote the
  /// product, subtracted the known factor, off by one, repeated the known
  /// factor.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final [x as int, y as int] = question.metadata['factors']! as List<Object>;
    final missing = question.metadata['missing']! as int;
    final product = x * y;
    if (missing >= 0) {
      final known = missing == 0 ? y : x;
      final answer = missing == 0 ? x : y;
      return integerCandidates([
        product,
        product - known,
        offByOne(answer, ctx.rng),
        known,
        product + known,
      ]);
    }
    final neighbours = timesTableNeighbours(x, y);
    return integerCandidates([
      neighbours.first,
      neighbours.last,
      x + y,
      digitSwap(product),
      ...neighbours,
      offByOne(product, ctx.rng),
    ]);
  }

  @override
  bool verify(Question question) {
    final [x as int, y as int] = question.metadata['factors']! as List<Object>;
    final missing = question.metadata['missing']! as int;
    final expected = switch (missing) {
      0 => x,
      1 => y,
      _ => x * y,
    };
    return question.answer == IntegerAnswer(expected);
  }
}
