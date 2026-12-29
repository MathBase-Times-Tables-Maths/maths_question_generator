@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/engine/distractor_pipeline.dart';
import 'package:test/test.dart';

const _arithmetic = [
  Topic.addition,
  Topic.subtraction,
  Topic.multiplication,
  Topic.division,
  Topic.timesTables,
];

const _withMistakes = [
  ..._arithmetic,
  Topic.fractions,
  Topic.percentages,
  Topic.orderOfOperations,
  Topic.linearEquations,
  Topic.wordProblems,
  Topic.decimals,
  Topic.negativeNumbers,
  Topic.ratio,
  Topic.factorsAndPrimes,
  Topic.sequences,
];

List<Question> _sample(
  TopicKey topic,
  Difficulty d, {
  int count = 300,
  int distractorCount = 3,
  bool allowNegatives = false,
}) =>
    MathsGenerator(
      config: GeneratorConfig(
        seed: 11,
        distractorCount: distractorCount,
        allowNegatives: allowNegatives,
      ),
    ).generateMany(topic, d, count: count, unique: false);

/// The strategy candidates the engine would have offered for [q].
Set<String> _strategyDisplays(Question q, bool allowNegatives) {
  final generator = GeneratorRegistry(builtInGenerators()).byId(q.topicId);
  final ctx = QuestionContext(
    questionId: q.parsedId,
    config: GeneratorConfig(seed: 11, allowNegatives: allowNegatives),
  ).withForkedRng('distractors');
  return {
    for (final c in generator.distractorCandidates(q, ctx)) c.display,
  };
}

void main() {
  test('47 + 38: a choice below 85 is first the forgotten carry, 75', () {
    // D86 puts a seeded number of choices below the answer; the first of
    // them is always the most instructive mistake on that side.
    var below = 0;
    for (var seed = 1; seed <= 40; seed++) {
      final q = MathsGenerator(
        config: GeneratorConfig(seed: seed, distractorCount: 3),
        registry: GeneratorRegistry([
          AdditionGenerator(
            options: ArithmeticOptions(
              medium: OperandRanges(OperandRange(47, 47), OperandRange(38, 38)),
            ),
          ),
        ]),
      ).generate(Topic.addition, Difficulty.medium);
      expect(q.prompt, 'What is 47 + 38?');
      final values = [
        for (final d in q.distractors) (d as IntegerAnswer).value
      ];
      if (values.any((v) => v < 85)) {
        below++;
        expect(values, contains(75), reason: 'seed $seed: $values');
      }
    }
    expect(below, greaterThan(20));
  });

  test('hard division offers remainder errors first', () {
    final q = _sample(Topic.division, Difficulty.hard, count: 1).single;
    final a = q.answer as QuotientRemainderAnswer;
    final divisor = q.metadata['divisor']! as int;
    expect(
      q.distractors.first,
      a.remainder + 1 < divisor
          ? QuotientRemainderAnswer(a.quotient, a.remainder + 1)
          : QuotientRemainderAnswer(a.quotient + 1, a.remainder),
    );
  });

  test('missing-factor questions offer the product as a distractor', () {
    final q = _sample(Topic.timesTables, Difficulty.hard)
        .firstWhere((q) => (q.metadata['missing']! as int) >= 0);
    final [x as int, y as int] = q.metadata['factors']! as List<Object>;
    expect(q.distractors.first, IntegerAnswer(x * y));
  });

  test('negative answers offer the sign error first', () {
    final q = _sample(
      Topic.subtraction,
      Difficulty.medium,
      allowNegatives: true,
    ).firstWhere((q) => (q.answer as IntegerAnswer).value < 0);
    expect(
      q.distractors.first,
      IntegerAnswer(-(q.answer as IntegerAnswer).value),
    );
  });

  // The share of medium and hard questions whose three distractors all come
  // from mistake strategies, a little below the levels measured over 300
  // questions after D86 spread the answer's place evenly (the side of the
  // answer short of mistakes takes nearby values): addition 62% and 71%,
  // subtraction 48% and 68%, division 49% (hard: remainders), times tables
  // 79% and 68%, fractions 27% and 36%, percentages 82% and 22%, order of
  // operations 47% and 44%, linear equations 31% and 32%, word problems 44%
  // and 41%, negative numbers 43% and 54%, factors and primes 75% and 64%,
  // sequences 68% and 70%.
  // 90% for the rest (100% measured).
  const minimumPercent = {
    (Topic.addition, Difficulty.medium): 55,
    (Topic.addition, Difficulty.hard): 64,
    (Topic.subtraction, Difficulty.medium): 41,
    (Topic.subtraction, Difficulty.hard): 61,
    (Topic.division, Difficulty.medium): 42,
    (Topic.timesTables, Difficulty.medium): 72,
    (Topic.timesTables, Difficulty.hard): 61,
    (Topic.fractions, Difficulty.medium): 20,
    (Topic.fractions, Difficulty.hard): 29,
    (Topic.percentages, Difficulty.medium): 75,
    (Topic.percentages, Difficulty.hard): 15,
    (Topic.orderOfOperations, Difficulty.medium): 40,
    (Topic.orderOfOperations, Difficulty.hard): 37,
    (Topic.linearEquations, Difficulty.medium): 24,
    (Topic.linearEquations, Difficulty.hard): 25,
    (Topic.wordProblems, Difficulty.medium): 37,
    (Topic.wordProblems, Difficulty.hard): 34,
    (Topic.negativeNumbers, Difficulty.medium): 36,
    (Topic.negativeNumbers, Difficulty.hard): 47,
    (Topic.factorsAndPrimes, Difficulty.medium): 68,
    (Topic.factorsAndPrimes, Difficulty.hard): 57,
    (Topic.sequences, Difficulty.medium): 61,
    (Topic.sequences, Difficulty.hard): 63,
  };

  group('medium and hard distractors come from mistake strategies', () {
    for (final topic in _withMistakes) {
      for (final d in [Difficulty.medium, Difficulty.hard]) {
        test('${topic.id} ${d.name}', () {
          final questions = _sample(topic, d);
          final fromStrategies = questions.where((q) {
            final displays = _strategyDisplays(q, false);
            return q.distractors.every((x) => displays.contains(x.display));
          }).length;
          final percent = minimumPercent[(topic, d)] ?? 90;
          expect(
            fromStrategies,
            greaterThanOrEqualTo(questions.length * percent ~/ 100),
          );
        });
      }
    }
  });

  group('the answer is never halfway between two distractors', () {
    for (final topic in _withMistakes) {
      test(topic.id, () {
        for (final d in Difficulty.values) {
          for (final count in [3, 6]) {
            for (final q in _sample(
              topic,
              d,
              count: 200,
              distractorCount: count,
              allowNegatives: count == 6,
            )) {
              final values = q.distractors.map(valueKey).toSet();
              for (final x in q.distractors) {
                final mirror = mirrorKey(q.answer, x);
                // A distractor equal in value to the answer (2/4 for a
                // simplest-form 1/2) mirrors itself, which is no middle.
                if (mirror == null || mirror == valueKey(x)) continue;
                expect(values.contains(mirror), isFalse,
                    reason: '${q.prompt} ${q.answer.display}: $values');
              }
            }
          }
        }
      });
    }
  });
}
