@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/utils/number_utils.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

void main() {
  const generator = AdditionGenerator();

  group('AdditionGenerator', () {
    sharedGeneratorTests(
      Topic.addition,
      generator,
      negativesPossible: (d) => d != Difficulty.easy,
      check: (q, d, negatives) {
        final (a, b) = operands(q);
        expect(intAnswer(q), a + b, reason: q.id);
        expect(a < 0 && b < 0, isFalse, reason: 'at most one negative');
        if (a < 0 || b < 0) expect(a.abs(), isNot(b.abs()));
        final (x, y) = (a.abs(), b.abs());
        switch (d) {
          case Difficulty.easy:
            expect([x, y], everyElement(inInclusiveRange(1, 9)));
            expect(a > 0 && b > 0, isTrue);
          case Difficulty.medium:
            expect([x, y], everyElement(inInclusiveRange(10, 99)));
            expect(x % 10 + y % 10, greaterThanOrEqualTo(10), reason: q.id);
          case Difficulty.hard:
            expect([x, y], everyElement(inInclusiveRange(100, 9999)));
            expect(carryCount(x, y), greaterThanOrEqualTo(2), reason: q.id);
        }
        if (d != Difficulty.easy) {
          expect(q.answer, isNot(IntegerAnswer(a)));
          expect(q.answer, isNot(IntegerAnswer(b)));
        }
      },
    );

    test('worked example from spec §8: 47 + 38', () {
      final q = sample(Topic.addition, Difficulty.medium, count: 3000)
          .firstWhere((q) => q.prompt == 'What is 47 + 38?');
      expect(q.steps.map((s) => s.explanation), [
        'Add the ones: 7 + 8 = 15. Write 5 and carry 1.',
        'Add the tens: 4 + 3 + 1 (carried) = 8.',
        'So 47 + 38 = 85.',
      ]);
      expect(q.steps.map((s) => s.expression), [
        '7 + 8 = 15',
        '40 + 30 + 10 = 80',
        '47 + 38 = 85',
      ]);
      expect(q.latex, '47 + 38');
    });

    test('an easy addition pool of 81 is shared out evenly', () {
      final batch = MathsGenerator(config: GeneratorConfig(seed: 1))
          .generateMany(Topic.addition, Difficulty.easy, count: 200);
      expect(batch, hasLength(200));
      final counts = <String, int>{};
      for (final q in batch) {
        counts[q.prompt] = (counts[q.prompt] ?? 0) + 1;
      }
      expect(counts.values, everyElement(lessThanOrEqualTo((200 / 81).ceil())));
    });

    group('options', () {
      final custom = AdditionGenerator(
        options: ArithmeticOptions(
          easy: OperandRanges(OperandRange(10, 20), OperandRange(1, 5)),
          hard: OperandRanges.both(OperandRange(1000, 1000)),
        ),
      );

      test('custom ranges are used and encoded in the variant', () {
        expect(custom.variant, 'e10-20.1-5_h1000-1000.1000-1000');
        final registry = GeneratorRegistry([custom]);
        for (final q
            in sample(Topic.addition, Difficulty.easy, registry: registry)) {
          final (a, b) = operands(q);
          expect(a, inInclusiveRange(10, 20));
          expect(b, inInclusiveRange(1, 5));
          expectWellFormed(q, custom);
        }
        final hard = sample(Topic.addition, Difficulty.hard,
            registry: registry, count: 5);
        expect(hard.map((q) => q.prompt).toSet(), {'What is 1,000 + 1,000?'});
        // A difficulty without a custom range keeps the default.
        final medium = sample(Topic.addition, Difficulty.medium,
            registry: registry, count: 1);
        expect(medium.single.id, contains('addition~'));
        expect(operands(medium.single).$1, inInclusiveRange(10, 99));
      });

      test('fromId needs the same options', () {
        final q = MathsGenerator(
          config: GeneratorConfig(seed: 3),
          registry: GeneratorRegistry([custom]),
        ).generate(Topic.addition, Difficulty.easy);
        expect(
            () => MathsGenerator(config: GeneratorConfig(seed: 3)).fromId(q.id),
            throwsStateError);
      });

      test('invalid ranges are rejected', () {
        expect(() => OperandRange(0, 5), throwsArgumentError);
        expect(() => OperandRange(5, 4), throwsArgumentError);
        expect(() => OperandRange(1, 1000000), throwsArgumentError);
      });

      test('option equality and descriptions', () {
        expect(
          ArithmeticOptions(easy: OperandRanges.both(OperandRange(1, 5))),
          ArithmeticOptions(easy: OperandRanges.both(OperandRange(1, 5))),
        );
        expect(ArithmeticOptions.defaults.variant, isEmpty);
        expect(
          custom.describe(Difficulty.easy),
          'Add a number from 10 to 20 to a number from 1 to 5.',
        );
        expect(OperandRange(2, 4).contains(3), isTrue);
        expect(OperandRange(2, 4).contains(5), isFalse);
      });
    });
  });
}
