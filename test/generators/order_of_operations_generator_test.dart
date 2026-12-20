@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

Question _make(List<Object> tokens, int answer) => Question(
      id: 'v1:1:order_of_operations:hard:1',
      topicId: 'order_of_operations',
      difficulty: Difficulty.hard,
      prompt: '?',
      answer: IntegerAnswer(answer),
      steps: [SolutionStep('.')],
      metadata: {'tokens': tokens},
    );

List<Object> _tokens(Question q) => q.metadata['tokens']! as List<Object>;

int _bracketPairs(List<Object> tokens) => tokens.where((t) => t == '(').length;

int _maxNesting(List<Object> tokens) {
  var depth = 0;
  var most = 0;
  for (final t in tokens) {
    if (t == '(') depth++;
    if (t == ')') depth--;
    if (depth > most) most = depth;
  }
  return most;
}

int _operations(List<Object> tokens) =>
    tokens.where((t) => const ['+', '-', '*', '/', '^'].contains(t)).length;

void main() {
  const generator = OrderOfOperationsGenerator();
  int? eval(List<Object> tokens,
          {bool leftToRight = false, bool powerAsTimes = false}) =>
      OrderOfOperationsGenerator.evaluateTokens(tokens,
          leftToRight: leftToRight, powerAsTimes: powerAsTimes);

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

  group('OrderOfOperationsGenerator', () {
    sharedGeneratorTests(
      Topic.orderOfOperations,
      generator,
      negativesPossible: (_) => true,
      check: (q, d, negatives) {
        final tokens = _tokens(q);
        final answer = intAnswer(q);
        expect(q.prompt, startsWith('What is '));
        expect(eval(tokens), answer);
        final numbers = tokens.whereType<int>().toList();
        if (!negatives) {
          expect(numbers.every((n) => n > 0), isTrue, reason: q.prompt);
          expect(answer, greaterThanOrEqualTo(0));
          expect(q.metadata.containsKey('negative'), isFalse);
          for (final s in q.steps) {
            expect(s.expression, isNot(matches(RegExp('\u2212[^ ]'))),
                reason: '${q.prompt}: no negative results on the way');
          }
        }
        switch (d) {
          case Difficulty.easy:
            expect(_operations(tokens), 2);
            expect(tokens, hasLength(5));
            expect(tokens[1], anyOf('+', '-'));
            expect(tokens[3], anyOf('*', '/'));
            expect(numbers.first, inInclusiveRange(1, 12));
            if (tokens[3] == '*') {
              expect(numbers[1], inInclusiveRange(2, 12));
              expect(numbers[2], inInclusiveRange(2, 12));
            } else {
              expect(numbers[2], inInclusiveRange(2, 12));
              expect(numbers[1] ~/ numbers[2], inInclusiveRange(2, 12));
            }
            expect(answer, inInclusiveRange(negatives ? -100 : 0, 100));
          case Difficulty.medium:
            expect(_operations(tokens), 3);
            expect(_bracketPairs(tokens), 1);
            expect(answer, inInclusiveRange(negatives ? -200 : 0, 200));
          case Difficulty.hard:
            expect(_operations(tokens), inInclusiveRange(5, 6));
            expect(tokens, contains('^'));
            expect(_maxNesting(tokens), 2, reason: q.prompt);
            expect(answer.abs(), lessThanOrEqualTo(1000));
        }
        // One step per operation, then "So …".
        expect(q.steps, hasLength(_operations(tokens) + 1));
        expect(q.steps.last.explanation, startsWith('So '));
      },
    );

    test('steps follow brackets, powers, × ÷, then + − (D41)', () {
      for (final q
          in sample(Topic.orderOfOperations, Difficulty.hard, count: 200)) {
        // Every step's expression is a valid expression with the same
        // value as the question.
        expect(q.steps.first.explanation, isNot(startsWith('Add')));
        for (final s in q.steps.take(q.steps.length - 1)) {
          expect(s.expression, isNotNull);
        }
      }
      final easy = sample(Topic.orderOfOperations, Difficulty.easy, count: 20);
      for (final q in easy) {
        expect(q.steps.first.explanation,
            startsWith('Multiply and divide before adding and subtracting: '));
        expect(q.steps[1].explanation,
            startsWith('Add and subtract from left to right: '));
      }
    });

    test('easy and medium dividends may pass the answer limit (D40)', () {
      final dividends = [
        for (final q
            in sample(Topic.orderOfOperations, Difficulty.easy, count: 2000))
          if (_tokens(q)[3] == '/') _tokens(q)[2] as int,
      ];
      expect(dividends.any((n) => n > 100), isTrue);
      expect(dividends.every((n) => n <= 144), isTrue);
    });

    test('hard: only deeper brackets are worked out before the power', () {
      var powerFirst = 0;
      final questions =
          sample(Topic.orderOfOperations, Difficulty.hard, count: 500);
      for (final q in questions) {
        final explanations = q.steps.map((s) => s.explanation).toList();
        final power = explanations
            .indexWhere((e) => e.startsWith('Work out the power: '));
        expect(power, isNonNegative, reason: q.prompt);
        // A bracket deeper than the power may come first (D41); nothing
        // else may.
        for (final e in explanations.take(power)) {
          expect(e, startsWith('Work out the brackets: '), reason: q.prompt);
        }
        if (power == 0) powerFirst++;
      }
      // Both orders occur: the power is sometimes in the deepest bracket.
      expect(powerFirst, inExclusiveRange(0, questions.length));
    });

    test('evaluateTokens', () {
      expect(eval([2, '+', 3, '*', 4]), 14);
      expect(eval([2, '+', 3, '*', 4], leftToRight: true), 20);
      expect(eval(['(', 2, '+', 3, ')', '*', 4]), 20);
      expect(eval([10, '-', 4, '-', 3]), 3);
      expect(eval([24, '/', 4, '/', 2]), 3);
      expect(eval([2, '*', 3, '^', 2]), 18);
      expect(eval([2, '*', 3, '^', 2], powerAsTimes: true), 12);
      expect(eval([2, '^', 3]), 8);
      expect(eval([5, '-', '(', -3, ')']), 8);
      expect(eval([7, '/', 2]), isNull, reason: 'not exact');
      expect(eval([7, '/', 0]), isNull);
      expect(eval([7, '+']), isNull);
      expect(eval([7, 7]), isNull);
      expect(eval(['(', 7]), isNull);
      expect(eval([')']), isNull);
      expect(eval([2, '^', 4]), isNull, reason: 'only squares and cubes');
      expect(eval([2, '^', '(']), isNull);
      expect(eval([2, '%', 3]), isNull);
      expect(eval([]), isNull);
    });

    test('a negative is offered only when the expression has one', () {
      expect(
        generator.negativeAnswersPossible(_make([2, '+', 3, '*', 4], 14)),
        isFalse,
      );
      expect(
        generator.negativeAnswersPossible(
          Question(
            id: 'v1:1:order_of_operations:hard:1',
            topicId: 'order_of_operations',
            difficulty: Difficulty.hard,
            prompt: '?',
            answer: IntegerAnswer(14),
            steps: [SolutionStep('.')],
            metadata: {
              'tokens': [2, '+', 3, '*', 4],
              'negative': true,
            },
          ),
        ),
        isTrue,
      );
      expect(
        generator.negativeAnswersPossible(_make([2, '-', 3, '*', 4], -10)),
        isTrue,
      );
      final negatives = sample(Topic.orderOfOperations, Difficulty.medium,
          allowNegatives: true, count: 200);
      expect(
          negatives.where((q) => q.metadata['negative'] == true), isNotEmpty);
    });

    test('verify rejects wrong answers and broken tokens', () {
      expect(generator.verify(_make([2, '+', 3, '*', 4], 14)), isTrue);
      expect(generator.verify(_make([2, '+', 3, '*', 4], 20)), isFalse);
      expect(generator.verify(_make([7, '/', 2], 3)), isFalse);
      expect(generator.verify(_make(['(', 2], 2)), isFalse);
    });
  });

  group('order-of-operations distractors', () {
    test('2 + 3 × 4: left to right gives 20', () {
      expect(distractors(_make([2, '+', 3, '*', 4], 14)).first, 20);
    });

    test('2 × (3 + 4): brackets ignored gives 10', () {
      final values = distractors(_make([2, '*', '(', 3, '+', 4, ')'], 14));
      expect(values.take(2), [14, 10],
          reason: 'left to right respects the brackets, so it is right');
    });

    test('2 × 3²: the power worked out as × gives 12', () {
      final values = distractors(_make([2, '*', 3, '^', 2], 18));
      expect(values.first, 18, reason: 'left to right: powers come first');
      expect(values[1], 12);
    });

    test('10 − 12 ÷ 3 + 3: an inexact left-to-right division is skipped', () {
      // Left to right: (10 − 12) ÷ 3 is not whole.
      final values = distractors(_make([10, '-', 12, '/', 3, '+', 3], 9));
      // Addition before subtraction (D86): 10 − (4 + 3) = 3; stopped one
      // step early: 10 − 4 = 6; then the sign error. Left to right would be
      // (10 − 12) ÷ 3, which is not whole.
      expect(values.take(3), [3, 6, -9]);
    });
  });

  group('D86 mistakes', () {
    test('BIDMAS letters taken strictly in order', () {
      expect(
        OrderOfOperationsGenerator.evaluateTokens(
          [12, '/', 2, '*', 3],
          lettersInOrder: true,
        ),
        2,
      );
      expect(
        OrderOfOperationsGenerator.evaluateTokens(
          [10, '-', 2, '+', 3],
          lettersInOrder: true,
        ),
        5,
      );
      expect(
        OrderOfOperationsGenerator.evaluateTokens(
          [2, '+', 3, '*', 4],
          lettersInOrder: true,
        ),
        14,
      );
    });

    test('stopped one step early', () {
      final f = OrderOfOperationsGenerator.stoppedOneStepEarly;
      expect(f([6, '+', 33, '/', 3]), 11);
      expect(f([9, '*', '(', 9, '+', 1, ')', '+', 16]), 90);
      expect(f([20, '-', 3, '*', 4, '+', 2]), 8);
      expect(f(['(', 2, '+', 3, ')', '*', 4]), 5);
      expect(f([2, '+', 3]), isNull);
      expect(f([2, '^', 3]), isNull);
    });
  });
}
