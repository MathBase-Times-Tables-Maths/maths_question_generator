import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

/// The number of questions sampled per difficulty and negatives setting
/// (spec §12).
const int sampleCount = 1000;

/// [count] questions for [topic] at [difficulty], from a fixed seed, using
/// the built-in generators or [registry].
List<Question> sample(
  TopicKey topic,
  Difficulty difficulty, {
  bool allowNegatives = false,
  int count = sampleCount,
  int seed = 2026,
  int distractorCount = 0,
  GeneratorRegistry? registry,
}) =>
    MathsGenerator(
      config: GeneratorConfig(
        seed: seed,
        allowNegatives: allowNegatives,
        distractorCount: distractorCount,
        includeLatex: true,
      ),
      registry: registry,
    ).generateMany(topic, difficulty, count: count, unique: false);

/// Checks the rules every question must follow (spec §8, §12): steps exist,
/// the last step states the answer, verify() passes, the answer accepts its
/// own display, and LaTeX is present unless the prompt is in words
/// ([wordPrompt]).
void expectWellFormed(
  Question q,
  QuestionGenerator generator, {
  bool wordPrompt = false,
}) {
  expect(q.steps, isNotEmpty, reason: q.id);
  expect(q.steps.last.explanation, contains(q.answer.display), reason: q.id);
  expect(generator.verify(q), isTrue, reason: q.id);
  expect(q.answer.matches(q.answer.display), isTrue, reason: q.id);
  expect(q.latex, wordPrompt ? isNull : isNotNull, reason: q.id);
  for (final s in q.steps) {
    expect(s.explanation.trim(), isNotEmpty);
    if (s.expression != null) expect(s.latex, isNotNull, reason: q.id);
  }
}

/// The integer value of [q]'s answer.
int intAnswer(Question q) => (q.answer as IntegerAnswer).value;

/// The two `operands` in [q]'s metadata.
(int, int) operands(Question q) {
  final [a as int, b as int] = q.metadata['operands']! as List<Object>;
  return (a, b);
}

/// Runs the shared tests for a built-in [topic]: well-formed questions at
/// every difficulty with and without negatives, multiple-choice rules,
/// fromId round trips and determinism. [check] adds the topic's own rules
/// for each question. [wordPrompt] tells which questions have a prompt in
/// words, with no LaTeX. [alwaysNegative] is for a topic that uses negative
/// numbers whatever `allowNegatives` says (D78).
void sharedGeneratorTests(
  TopicKey topic,
  QuestionGenerator generator, {
  required void Function(Question q, Difficulty d, bool negatives) check,
  required bool Function(Difficulty d) negativesPossible,
  bool Function(Question q) wordPrompt = _never,
  bool alwaysNegative = false,
}) {
  for (final d in Difficulty.values) {
    for (final negatives in [false, true]) {
      test('${d.name}, allowNegatives: $negatives', () {
        final questions = sample(topic, d, allowNegatives: negatives);
        var sawNegative = false;
        for (final q in questions) {
          expectWellFormed(q, generator, wordPrompt: wordPrompt(q));
          check(q, d, negatives);
          // A minus sign joined to what follows is a negative number
          // (−5, −3x); a subtraction sign has a space after it.
          if (_negative.hasMatch(q.prompt) ||
              _negative.hasMatch(q.answer.display)) {
            sawNegative = true;
          }
        }
        expect(
          sawNegative,
          alwaysNegative || (negatives && negativesPossible(d)),
          reason: 'negative numbers appear only when allowed',
        );
      });
    }
  }

  test('describe() has a line for every difficulty', () {
    for (final d in Difficulty.values) {
      expect(generator.describe(d), isNotEmpty);
    }
  });

  test('default options have an empty variant', () {
    expect(generator.variant, isEmpty);
  });

  for (var count = 1; count <= GeneratorConfig.maxDistractors; count++) {
    test('distractorCount $count', () {
      for (final d in Difficulty.values) {
        for (final q in sample(
          topic,
          d,
          count: 100,
          distractorCount: count,
          allowNegatives: count.isEven,
        )) {
          expect(q.distractors, hasLength(count));
          expect(q.distractors.map((x) => x.display).toSet(), hasLength(count));
          for (final x in q.distractors) {
            expect(x.runtimeType, q.answer.runtimeType);
            expect(q.answer.matches(x.display), isFalse, reason: q.id);
          }
        }
      }
    });
  }

  test('fromId rebuilds questions and the same seed gives the same JSON', () {
    for (final d in Difficulty.values) {
      final gen = MathsGenerator(
        config: GeneratorConfig(seed: 99, distractorCount: 3),
      );
      final questions = gen.generateMany(topic, d, count: 50);
      for (final q in questions) {
        expect(gen.fromId(q.id), q);
        expect(Question.fromJson(q.toJson()), q);
      }
      final again = MathsGenerator(
        config: GeneratorConfig(seed: 99, distractorCount: 3),
      ).generateMany(topic, d, count: 50);
      expect(again, questions);
    }
  });
  // Repeats across 1,000 batches are checked in builtin_isolation_test.dart.
}

bool _never(Question q) => false;

final _negative = RegExp('\u2212[^ ]');
