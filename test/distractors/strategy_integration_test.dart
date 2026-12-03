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
  test('47 + 38: the first distractor is the forgotten carry, 75', () {
    final q = MathsGenerator(
      config: GeneratorConfig(seed: 1, distractorCount: 3),
      registry: GeneratorRegistry([
        AdditionGenerator(
          options: ArithmeticOptions(
            medium: OperandRanges(OperandRange(47, 47), OperandRange(38, 38)),
          ),
        ),
      ]),
    ).generate(Topic.addition, Difficulty.medium);
    expect(q.prompt, 'What is 47 + 38?');
    // Forgot to carry, then subtracted instead, then the digits swapped.
    expect(q.distractors,
        [IntegerAnswer(75), IntegerAnswer(9), IntegerAnswer(58)]);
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

  group('medium and hard distractors come from mistake strategies', () {
    for (final topic in _arithmetic) {
      for (final d in [Difficulty.medium, Difficulty.hard]) {
        test('${topic.id} ${d.name}', () {
          final questions = _sample(topic, d);
          final fromStrategies = questions.where((q) {
            final displays = _strategyDisplays(q, false);
            return q.distractors.every((x) => displays.contains(x.display));
          }).length;
          expect(
              fromStrategies, greaterThanOrEqualTo(questions.length * 9 ~/ 10));
        });
      }
    }
  });

  group('the answer is never halfway between two distractors', () {
    for (final topic in _arithmetic) {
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
              final displays = q.distractors.map((x) => x.display).toSet();
              for (final x in q.distractors) {
                final mirror = mirrorOf(q.answer, x);
                if (mirror == null) continue;
                expect(displays.contains(mirror.display), isFalse,
                    reason: '${q.prompt} ${q.answer.display}: $displays');
              }
            }
          }
        }
      });
    }
  });
}
