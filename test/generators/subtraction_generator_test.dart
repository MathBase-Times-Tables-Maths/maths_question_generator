@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

/// Whether an exchange in column subtraction of [a] − [b] passes through a
/// zero digit of [a]. Written independently of the generator's helper.
bool exchangesAcrossZero(int a, int b) {
  final top = a.toString().split('').reversed.map(int.parse).toList();
  final bottom = b.toString().split('').reversed.map(int.parse).toList();
  for (var i = 0; i < top.length; i++) {
    final t = top[i];
    final s = i < bottom.length ? bottom[i] : 0;
    if (t < s) {
      var j = i + 1;
      if (top[j] == 0) return true;
      while (top[j] == 0) {
        j++;
      }
      top[j]--;
      top[i] += 10;
    }
  }
  return false;
}

void main() {
  final generator = SubtractionGenerator();

  group('SubtractionGenerator', () {
    sharedGeneratorTests(
      Topic.subtraction,
      generator,
      negativesPossible: (d) => d != Difficulty.easy,
      check: (q, d, negatives) {
        var (a, b) = operands(q);
        expect(intAnswer(q), a - b, reason: q.id);
        if (a < b) {
          expect(negatives && d != Difficulty.easy, isTrue);
          (a, b) = (b, a);
        }
        switch (d) {
          case Difficulty.easy:
            expect(b, inInclusiveRange(1, a - 1));
            expect(a, lessThanOrEqualTo(9));
          case Difficulty.medium:
            expect(a, inInclusiveRange(20, 99));
            expect(b, inInclusiveRange(10, a - 1));
            expect(a % 10, lessThan(b % 10), reason: q.id);
          case Difficulty.hard:
            expect(a, inInclusiveRange(100, 9999));
            expect(b, inInclusiveRange(10, a - 1));
            expect(exchangesAcrossZero(a, b), isTrue, reason: q.id);
        }
        if (d != Difficulty.easy) expect(a - b, isNot(b), reason: q.id);
      },
    );

    test('negative answers explain the swap', () {
      final q =
          sample(Topic.subtraction, Difficulty.medium, allowNegatives: true)
              .firstWhere((q) => intAnswer(q) < 0);
      final (a, b) = operands(q);
      expect(q.steps.first.explanation, contains('make the answer negative'));
      expect(q.steps.first.explanation, contains('$b'));
      expect(q.steps.last.explanation, 'So $a − $b = −${b - a}.');
    });

    test('exchanging across zero is explained', () {
      final q = sample(Topic.subtraction, Difficulty.hard).firstWhere(
          (q) => q.prompt == 'What is 3,203 − 1,318?',
          orElse: () => sample(Topic.subtraction, Difficulty.hard).first);
      expect(
        q.steps.map((s) => s.explanation).join(' '),
        contains('but there are no'),
      );
    });

    group('options', () {
      test('custom ranges', () {
        final custom = SubtractionGenerator(
          options: ArithmeticOptions(
            medium: OperandRanges(OperandRange(50, 60), OperandRange(1, 9)),
          ),
        );
        expect(custom.variant, 'm50-60.1-9');
        for (final q in sample(Topic.subtraction, Difficulty.medium,
            registry: GeneratorRegistry([custom]))) {
          final (a, b) = operands(q);
          expect(a, inInclusiveRange(50, 60));
          expect(b, inInclusiveRange(1, 9));
          expectWellFormed(q, custom);
        }
      });

      test('overlapping ranges still keep b below a', () {
        final custom = SubtractionGenerator(
          options: ArithmeticOptions(
            easy: OperandRanges.both(OperandRange(1, 20)),
            hard: OperandRanges(OperandRange(10, 12), OperandRange(5, 11)),
          ),
        );
        final registry = GeneratorRegistry([custom]);
        for (final d in [Difficulty.easy, Difficulty.hard]) {
          for (final q in sample(Topic.subtraction, d, registry: registry)) {
            final (a, b) = operands(q);
            expect(b, lessThan(a));
            if (d == Difficulty.hard) expect(a, isNot(2 * b));
          }
        }
      });

      test('impossible ranges are rejected', () {
        expect(
          () => SubtractionGenerator(
            options: ArithmeticOptions(
              easy: OperandRanges(OperandRange(1, 5), OperandRange(5, 9)),
            ),
          ),
          throwsArgumentError,
        );
        // 2 − 1 = 1 is the only question, and its answer equals b.
        expect(
          () => SubtractionGenerator(
            options: ArithmeticOptions(
              medium: OperandRanges.both(OperandRange(1, 2)),
            ),
          ),
          throwsArgumentError,
        );
        // ...which is fine at easy.
        expect(
          SubtractionGenerator(
            options: ArithmeticOptions(
              easy: OperandRanges.both(OperandRange(1, 2)),
            ),
          ).variant,
          'e1-2.1-2',
        );
      });
    });
  });
}
