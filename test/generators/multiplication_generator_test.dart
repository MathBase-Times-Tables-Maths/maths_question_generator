@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

void main() {
  final generator = MultiplicationGenerator();

  group('MultiplicationGenerator', () {
    sharedGeneratorTests(
      Topic.multiplication,
      generator,
      negativesPossible: (d) => d == Difficulty.hard,
      check: (q, d, negatives) {
        final (a, b) = operands(q);
        expect(intAnswer(q), a * b, reason: q.id);
        expect(a < 0 && b < 0, isFalse);
        final (x, y) = (a.abs(), b.abs());
        switch (d) {
          case Difficulty.easy:
            expect([x, y], everyElement(inInclusiveRange(2, 9)));
          case Difficulty.medium:
            expect(x, inInclusiveRange(11, 99));
            expect(x % 10, isNot(0));
            expect(y, inInclusiveRange(2, 9));
          case Difficulty.hard:
            expect(x, inInclusiveRange(11, 999));
            expect(y, inInclusiveRange(11, 99));
        }
      },
    );

    test('hard questions use long multiplication', () {
      final q = sample(Topic.multiplication, Difficulty.hard, count: 1).single;
      final (a, _) = operands(q);
      expect(q.steps.first.explanation, startsWith('Multiply $a by'));
      expect(q.steps.first.explanation, contains('(the ones)'));
    });

    test('medium questions partition the larger number', () {
      final q =
          sample(Topic.multiplication, Difficulty.medium, count: 1).single;
      expect(q.steps.first.explanation, startsWith('Split'));
      expect(
          q.steps[q.steps.length - 2].explanation, 'Add the parts together.');
    });

    group('options', () {
      test('custom ranges never use 1 above easy', () {
        final custom = MultiplicationGenerator(
          options: ArithmeticOptions(
            easy: OperandRanges.both(OperandRange(1, 3)),
            medium: OperandRanges(OperandRange(1, 3), OperandRange(1, 120)),
          ),
        );
        final registry = GeneratorRegistry([custom]);
        final easy =
            sample(Topic.multiplication, Difficulty.easy, registry: registry);
        expect(easy.any((q) => operands(q).$1 == 1), isTrue);
        for (final q in sample(Topic.multiplication, Difficulty.medium,
            registry: registry)) {
          final (a, b) = operands(q);
          expect(a, inInclusiveRange(2, 3));
          expect(b, inInclusiveRange(2, 120));
          expectWellFormed(q, custom);
        }
      });

      test('ranges of only 1 are rejected above easy', () {
        expect(
          () => MultiplicationGenerator(
            options: ArithmeticOptions(
              hard: OperandRanges(OperandRange(1, 1), OperandRange(2, 9)),
            ),
          ),
          throwsArgumentError,
        );
      });
    });
  });
}
