@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

Question _make(List<int> operands, int x) => Question(
      id: 'v1:1:linear_equations:hard:1',
      topicId: 'linear_equations',
      difficulty: Difficulty.hard,
      prompt: '?',
      answer: IntegerAnswer(x, variable: 'x'),
      steps: [SolutionStep('.')],
      metadata: {'operands': operands},
    );

List<int> _operands(Question q) =>
    (q.metadata['operands']! as List<Object>).cast<int>();

void main() {
  const generator = LinearEquationsGenerator();

  List<int> distractors(Question q) {
    final ctx = QuestionContext(
      questionId: QuestionId.parse(q.id),
      config: GeneratorConfig(seed: 1),
      strings: const EnglishMathsStrings(),
    );
    return [
      for (final a in generator.distractorCandidates(q, ctx))
        (a as IntegerAnswer).value,
    ];
  }

  group('LinearEquationsGenerator', () {
    sharedGeneratorTests(
      Topic.linearEquations,
      generator,
      negativesPossible: (_) => true,
      check: (q, d, negatives) {
        final [a, b, c, dd] = _operands(q);
        final answer = q.answer as IntegerAnswer;
        final x = answer.value;
        expect(answer.variable, 'x');
        expect(answer.display, startsWith('x = '));
        expect(x, isNot(0));
        expect((a - c) * x + b, dd);
        expect(q.prompt, startsWith('Solve '));
        expect(q.steps.last.explanation, startsWith('Check: when x = '));
        if (negatives) {
          expect(x, inInclusiveRange(-12, 12));
        } else {
          expect([a, b.abs(), c, dd, x].every((n) => n >= 0), isTrue,
              reason: q.prompt);
          expect(dd, greaterThanOrEqualTo(1));
        }
        switch (d) {
          case Difficulty.easy:
            expect(a, 1);
            expect(c, 0);
            expect(b.abs(), inInclusiveRange(1, 20));
            if (!negatives) expect(x, inInclusiveRange(1, 20));
          case Difficulty.medium:
            expect(a.abs(), inInclusiveRange(2, 10));
            expect(c, 0);
            expect(b.abs(), inInclusiveRange(1, 30));
            if (!negatives) expect(x, inInclusiveRange(1, 12));
          case Difficulty.hard:
            expect(a.abs(), inInclusiveRange(2, 10));
            expect(c.abs(), inInclusiveRange(2, 10));
            expect(a, isNot(c));
            expect(b.abs(), inInclusiveRange(1, 30));
            expect(dd.abs(), inInclusiveRange(1, 100));
            expect(q.prompt, matches(RegExp(r'x .* = .*x ')));
        }
      },
    );

    test('hard equations collect x on either side', () {
      final firsts = {
        for (final q
            in sample(Topic.linearEquations, Difficulty.hard, count: 200))
          q.steps.first.expression!.startsWith(RegExp(r'\d+x')),
      };
      expect(firsts, {true, false});
    });

    test('medium steps: undo the constant, divide, check', () {
      for (final q
          in sample(Topic.linearEquations, Difficulty.medium, count: 50)) {
        final [a, b, _, d] = _operands(q);
        final x = intAnswer(q);
        final undo = b > 0 ? 'Subtract $b from' : 'Add ${-b} to';
        final sign = b > 0 ? '+' : '−';
        final inverse = b > 0 ? '−' : '+';
        expect(q.prompt, 'Solve ${a}x $sign ${b.abs()} = $d.');
        expect(q.steps.map((s) => s.explanation), [
          '$undo both sides.',
          'Divide both sides by $a.',
          'Check: when x = $x, $a × $x $sign ${b.abs()} = $d ✓',
        ]);
        expect(q.steps.map((s) => s.expression), [
          '${a}x = $d $inverse ${b.abs()} = ${d - b}',
          'x = ${d - b} ÷ $a = $x',
          '$a × $x $sign ${b.abs()} = $d',
        ]);
      }
    });

    test('a negative is offered only when the equation has one', () {
      expect(
          generator.negativeAnswersPossible(_make([2, -5, 0, 7], 6)), isFalse,
          reason: 'the minus in 2x − 5 is subtraction');
      expect(
          generator.negativeAnswersPossible(_make([2, 5, 0, -7], -6)), isTrue);
      expect(
          generator.negativeAnswersPossible(_make([-2, 5, 0, -7], 6)), isTrue);
      expect(
          generator.negativeAnswersPossible(_make([5, 5, -2, 26], 3)), isTrue);
      expect(generator.negativeAnswersPossible(_make([2, 14, 7, -36], 10)),
          isFalse,
          reason: 'the minus in 7x − 36 is subtraction');
      expect(generator.zeroAnswersPossible(_make([2, 5, 0, 7], 1)), isFalse);
    });

    test('verify rejects wrong answers and broken equations', () {
      expect(generator.verify(_make([3, 5, 0, 20], 5)), isTrue);
      expect(generator.verify(_make([3, 5, 0, 20], 4)), isFalse);
      expect(generator.verify(_make([3, 5, 3, 5], 0)), isFalse,
          reason: 'a = c has no single solution');
      expect(generator.verify(_make([3, 5, 0, 5], 0)), isFalse,
          reason: 'x is never 0');
      final q = _make([3, 5, 0, 20], 5);
      expect(
        generator.verify(Question(
          id: q.id,
          topicId: q.topicId,
          difficulty: q.difficulty,
          prompt: q.prompt,
          answer: IntegerAnswer(5),
          steps: q.steps,
          metadata: q.metadata,
        )),
        isFalse,
        reason: 'the answer names the variable',
      );
    });
  });

  group('linear equation distractors', () {
    test('3x + 5 = 20: forgot to divide; 25 ÷ 3 skipped; multiplied', () {
      expect(distractors(_make([3, 5, 0, 20], 5)).take(3), [15, 45, -5]);
    });

    test('3x + 3 = 27: forgot to divide 24; wrong inverse 30 ÷ 3 = 10', () {
      expect(distractors(_make([3, 3, 0, 27], 8)).take(3), [24, 10, 72]);
    });

    test('5x + 3 = 2x + 15: x terms added gives 12 ÷ 7, skipped', () {
      final values = distractors(_make([5, 3, 2, 15], 4));
      expect(values.first, 12, reason: 'forgot to divide');
      expect(values[1], 6, reason: '3x = 15 + 3, so x = 6');
    });

    test('2x + 9 = 5x: the x terms are collected on the right', () {
      // 9 = 3x, so forgetting to divide gives 9, not −9.
      final values = distractors(_make([2, 9, 5, 0], 3));
      expect(values.first, 9);
      expect(values, isNot(contains(-9)));
    });

    test('x + 7 = 12: no "forgot to divide"; wrong inverse 19', () {
      expect(distractors(_make([1, 7, 0, 12], 5)).first, 19);
    });
  });
}
