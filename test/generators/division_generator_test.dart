@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

void main() {
  final generator = DivisionGenerator();

  group('DivisionGenerator', () {
    sharedGeneratorTests(
      Topic.division,
      generator,
      negativesPossible: (_) => false,
      check: (q, d, negatives) {
        final n = q.metadata['dividend']! as int;
        final divisor = q.metadata['divisor']! as int;
        switch (d) {
          case Difficulty.easy:
            expect(divisor, inInclusiveRange(2, 10));
            expect(intAnswer(q), inInclusiveRange(2, 10));
            expect(intAnswer(q) * divisor, n);
          case Difficulty.medium:
            expect(n, inInclusiveRange(10, 999));
            expect(divisor, inInclusiveRange(2, 9));
            expect(intAnswer(q), greaterThanOrEqualTo(2));
            expect(intAnswer(q) * divisor, n);
          case Difficulty.hard:
            expect(n, inInclusiveRange(100, 9999));
            expect(divisor, inInclusiveRange(2, 12));
            final a = q.answer as QuotientRemainderAnswer;
            expect(a.quotient, n ~/ divisor);
            expect(a.remainder, n % divisor);
            expect(a.remainder, inInclusiveRange(1, divisor - 1));
            expect(q.prompt, contains('remainder'));
            final method = q.steps.first.explanation;
            if (divisor >= 10 && !method.contains('does not go')) {
              expect(method, contains('Bring down'));
            }
        }
      },
    );

    test('long division is used for divisors of 10 or more', () {
      final q = sample(Topic.division, Difficulty.hard)
          .firstWhere((q) => (q.metadata['divisor']! as int) >= 10);
      expect(
        q.steps.where((s) => s.explanation.contains('Bring down')),
        isNotEmpty,
      );
    });

    test('verify rejects wrong answers', () {
      final q = sample(Topic.division, Difficulty.hard, count: 1).single;
      final wrong = Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: q.prompt,
        answer: QuotientRemainderAnswer(
          (q.answer as QuotientRemainderAnswer).quotient + 1,
          (q.answer as QuotientRemainderAnswer).remainder,
        ),
        steps: q.steps,
        metadata: q.metadata,
      );
      expect(generator.verify(wrong), isFalse);
    });

    group('options', () {
      test('custom divisor and quotient ranges', () {
        final custom = DivisionGenerator(
          options: ArithmeticOptions(
            hard: OperandRanges(OperandRange(7, 7), OperandRange(1, 30)),
          ),
        );
        for (final q in sample(Topic.division, Difficulty.hard,
            registry: GeneratorRegistry([custom]))) {
          final a = q.answer as QuotientRemainderAnswer;
          expect(q.metadata['divisor'], 7);
          expect(a.quotient, inInclusiveRange(2, 30));
          expect(a.remainder, inInclusiveRange(1, 6));
          expectWellFormed(q, custom);
        }
      });

      test('a divisor of 1 or a quotient of only 1 is rejected', () {
        expect(
          () => DivisionGenerator(
            options: ArithmeticOptions(
              easy: OperandRanges(OperandRange(1, 5), OperandRange(1, 5)),
            ),
          ),
          throwsArgumentError,
        );
        expect(
          () => DivisionGenerator(
            options: ArithmeticOptions(
              medium: OperandRanges(OperandRange(2, 5), OperandRange(1, 1)),
            ),
          ),
          throwsArgumentError,
        );
      });
    });
  });
}
