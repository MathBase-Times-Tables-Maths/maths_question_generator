@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/engine/distractor_pipeline.dart';
import 'package:test/test.dart';

import 'fakes.dart';

void main() {
  group('negativeAnswersPossible and zeroAnswersPossible (D33)', () {
    test('custom generators allow both by default', () {
      final g = FakeAdditionGenerator();
      for (final d in Difficulty.values) {
        expect(g.negativeAnswersPossible(d), isTrue);
        expect(g.zeroAnswersPossible(d), isTrue);
      }
    });

    test('built-in generators follow spec §8', () {
      final negatives = {
        for (final g in builtInGenerators())
          g.topic.id: [
            for (final d in Difficulty.values)
              if (g.negativeAnswersPossible(d)) d.name,
          ],
      };
      expect(negatives, {
        'addition': ['medium', 'hard'],
        'subtraction': ['medium', 'hard'],
        'multiplication': ['hard'],
        'division': <String>[],
        'times_tables': <String>[],
        'fractions': ['medium', 'hard'],
        'percentages': <String>[],
      });
      final neverZero = [
        for (final g in builtInGenerators())
          if (Difficulty.values.every((d) => !g.zeroAnswersPossible(d)))
            g.topic.id,
      ];
      expect(neverZero, ['fractions', 'percentages']);
    });

    test('the pipeline drops zero when zero is not allowed', () {
      List<String> pick({required bool allowZero}) => [
            for (final a in selectDistractors(
              answer: IntegerAnswer(1),
              candidates: [IntegerAnswer(0), IntegerAnswer(5)],
              count: 3,
              allowNegatives: false,
              allowZero: allowZero,
              rng: SeededRandom(1),
            ))
              a.display,
          ];
      expect(pick(allowZero: true), contains('0'));
      expect(pick(allowZero: false), isNot(contains('0')));
      expect(isZeroAnswer(MoneyAnswer(0)), isTrue);
      expect(isZeroAnswer(FractionAnswer(0, 3)), isTrue);
      expect(isZeroAnswer(DecimalAnswer(0, 2)), isTrue);
      expect(isZeroAnswer(QuotientRemainderAnswer(0, 0)), isTrue);
      expect(isZeroAnswer(QuotientRemainderAnswer(0, 1)), isFalse);
      expect(isZeroAnswer(DurationAnswer(0)), isTrue);
      expect(isZeroAnswer(ClockTimeAnswer(0)), isFalse,
          reason: 'midnight is a time, not zero');
    });

    for (final g in builtInGenerators()) {
      test('${g.topic.id}: no negative or zero choice where none is possible',
          () {
        for (final d in Difficulty.values) {
          final questions = MathsGenerator(
            config: GeneratorConfig(
              seed: 5,
              allowNegatives: true,
              distractorCount: GeneratorConfig.maxDistractors,
            ),
          ).generateMany(g.topic, d, count: 300, unique: false);
          for (final q in questions) {
            for (final x in q.distractors) {
              if (!g.negativeAnswersPossible(d)) {
                expect(isNegativeAnswer(x), isFalse,
                    reason: '${q.prompt} ${x.display}');
              }
              if (!g.zeroAnswersPossible(d)) {
                expect(isZeroAnswer(x), isFalse,
                    reason: '${q.prompt} ${x.display}');
              }
            }
            if (!g.negativeAnswersPossible(d)) {
              expect(isNegativeAnswer(q.answer), isFalse, reason: q.id);
            }
            if (!g.zeroAnswersPossible(d)) {
              expect(isZeroAnswer(q.answer), isFalse, reason: q.id);
            }
          }
        }
      });
    }
  });
}
