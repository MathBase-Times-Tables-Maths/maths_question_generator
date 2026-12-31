@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/distractors/distractor_strategies.dart';
import 'package:maths_question_generator/src/engine/distractor_pipeline.dart';
import 'package:test/test.dart';

import 'fakes.dart';

void main() {
  group('negativeAnswersPossible and zeroAnswersPossible (D33)', () {
    test('custom generators allow both by default', () {
      final q = fakeGenerator().generate(Topic.addition, Difficulty.easy);
      expect(FakeAdditionGenerator().negativeAnswersPossible(q), isTrue);
      expect(FakeAdditionGenerator().zeroAnswersPossible(q), isTrue);
    });

    test('involvesNegative on hand-written questions', () {
      Question q(List<int> operands, int answer) => Question(
            id: 'v1:1:addition:medium:1',
            topicId: 'addition',
            difficulty: Difficulty.medium,
            prompt: '?',
            answer: IntegerAnswer(answer),
            steps: [SolutionStep('.')],
            metadata: {'operands': operands},
          );
      expect(involvesNegative(q([-3, 10], 7)), isTrue);
      expect(involvesNegative(q([3, 4], 7)), isFalse);
      expect(involvesNegative(q([3, 7], -4)), isTrue, reason: '3 − 7');
      expect(involvesNegative(q([0, 4], 4)), isFalse, reason: 'zero is not');
      const fractions = FractionsGenerator();
      expect(fractions.negativeAnswersPossible(q([3, 4], 7)), isFalse,
          reason: 'not a fraction answer, so no crash');
    });

    test('built-in generators decide per question', () {
      for (final g in builtInGenerators()) {
        for (final d in Difficulty.values) {
          for (final q in MathsGenerator(
            config: GeneratorConfig(seed: 9, allowNegatives: true),
          ).generateMany(g.topic, d, count: 200, unique: false)) {
            final negative = switch (g.topic) {
              Topic.addition ||
              Topic.subtraction ||
              Topic.multiplication =>
                _involvesNegative(q),
              Topic.fractions => (q.answer as FractionAnswer).numerator < 0,
              Topic.decimals => (q.answer as DecimalAnswer).scaledValue < 0,
              Topic.negativeNumbers || Topic.quadraticEquations => true,
              Topic.sequences => _negativeSequence(q),
              Topic.orderOfOperations =>
                q.metadata['negative'] == true || _intAnswer(q) < 0,
              Topic.linearEquations => _intAnswer(q) < 0 ||
                  _operands(q)[0] < 0 ||
                  _operands(q)[2] < 0 ||
                  (_operands(q)[2] == 0 && _operands(q)[3] < 0),
              _ => false,
            };
            expect(g.negativeAnswersPossible(q), negative, reason: q.id);
            expect(
              g.zeroAnswersPossible(q),
              !const [
                    Topic.fractions,
                    Topic.percentages,
                    Topic.linearEquations,
                    Topic.wordProblems,
                    Topic.decimals,
                    Topic.negativeNumbers,
                    Topic.ratio,
                    Topic.areaAndPerimeter,
                    Topic.angles,
                    Topic.circles,
                    Topic.statistics,
                    Topic.factorsAndPrimes,
                    Topic.expandingBrackets,
                    Topic.factorising,
                    Topic.quadraticEquations,
                  ].contains(g.topic) &&
                  // Zero is only believable among negative numbers.
                  (g.topic != Topic.sequences || negative) &&
                  // Only 5⁰ may offer 0.
                  (g.topic != Topic.powersAndRoots ||
                      q.metadata['exponent'] == 0),
            );
          }
        }
      }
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
      // Nearby fraction values skip zero even when zero is allowed, so
      // custom fraction generators never get a 0 choice.
      for (var seed = 0; seed < 50; seed++) {
        expect(
          selectDistractors(
            answer: FractionAnswer(1, 3),
            candidates: const [],
            count: 6,
            allowNegatives: true,
            rng: SeededRandom(seed),
          ).map((a) => a.display),
          isNot(contains('0')),
        );
      }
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
      test('${g.topic.id}: no negative or zero choice where none is plausible',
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
            // A question with no negative number in it never shows a
            // negative choice, whatever the topic.
            final hasNegative = (g.topic == Topic.sequences
                    ? _negativeSequence(q)
                    : _involvesNegative(q)) ||
                q.metadata['negative'] == true ||
                g.topic == Topic.quadraticEquations ||
                (q.answer is FractionAnswer &&
                    (q.answer as FractionAnswer).numerator < 0) ||
                (q.answer is DecimalAnswer &&
                    (q.answer as DecimalAnswer).scaledValue < 0);
            for (final x in q.distractors) {
              if (!hasNegative || !g.negativeAnswersPossible(q)) {
                expect(isNegativeAnswer(x), isFalse,
                    reason: '${q.prompt} ${x.display}');
              }
              if (!g.zeroAnswersPossible(q)) {
                expect(isZeroAnswer(x), isFalse,
                    reason: '${q.prompt} ${x.display}');
              }
            }
          }
        }
      });
    }
  });
}

/// Whether [q] has a negative whole-number answer or operand.
bool _involvesNegative(Question q) {
  final answer = q.answer;
  if (answer is IntegerAnswer && answer.value < 0) return true;
  final operands = q.metadata['operands'];
  return operands is List && operands.any((o) => o is int && o < 0);
}

int _intAnswer(Question q) => (q.answer as IntegerAnswer).value;

List<int> _operands(Question q) =>
    (q.metadata['operands']! as List<Object>).cast<int>();

/// Whether a negative choice is plausible: a number of the sequence, or the
/// answer, is negative, and the answer is not a position.
bool _negativeSequence(Question q) {
  if (q.metadata['kind'] == 'which_term') return false;
  final answer = q.answer.display;
  return RegExp('\u2212[0-9]').hasMatch('${q.prompt} $answer');
}
