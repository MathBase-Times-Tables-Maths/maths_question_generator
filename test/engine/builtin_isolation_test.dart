@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

/// The spec §12 isolation tests, run on the real built-in generators (the
/// engine tests use fakes).
List<TopicKey> get _topics => [for (final g in builtInGenerators()) g.topic];

/// The parts of a question that must not depend on distractorCount or
/// includeLatex.
Object _content(Question q) => [
      q.id,
      q.prompt,
      q.answer.toJson(),
      for (final s in q.steps) [s.explanation, s.expression],
      q.metadata,
    ];

void main() {
  test('order independence: other topics never change a topic', () {
    for (final topic in _topics) {
      for (final d in Difficulty.values) {
        final alone = MathsGenerator(config: GeneratorConfig(seed: 21))
            .generateMany(topic, d, count: 20);
        final mixed = MathsGenerator(config: GeneratorConfig(seed: 21));
        for (final other in _topics.reversed) {
          if (other.id != topic.id) mixed.generateMany(other, d, count: 7);
        }
        expect(mixed.generateMany(topic, d, count: 20), alone,
            reason: '${topic.id} ${d.name}');
      }
    }
  });

  test('config independence: distractors and LaTeX never change content', () {
    for (final topic in _topics) {
      for (final d in Difficulty.values) {
        for (final negatives in [false, true]) {
          List<Question> run({required int distractors, required bool latex}) =>
              MathsGenerator(
                config: GeneratorConfig(
                  seed: 22,
                  distractorCount: distractors,
                  includeLatex: latex,
                  allowNegatives: negatives,
                ),
              ).generateMany(topic, d, count: 50);
          final plain = run(distractors: 0, latex: false).map(_content);
          final rich = run(distractors: 3, latex: true).map(_content);
          final mcq = run(distractors: 6, latex: false).map(_content);
          expect(rich, plain, reason: '${topic.id} ${d.name}');
          expect(mcq, plain, reason: '${topic.id} ${d.name}');
        }
      }
    }
  });

  test('a mixed quiz of every built-in topic is deterministic and rebuildable',
      () {
    List<Question> quiz() => MathsGenerator(
          config: GeneratorConfig(seed: 23, distractorCount: 3),
        ).generateQuiz(
          {for (final t in _topics) t: 4},
          difficulty: Difficulty.medium,
        );
    final q = quiz();
    expect(q, hasLength(4 * _topics.length));
    expect(quiz(), q);
    final gen = MathsGenerator(
      config: GeneratorConfig(seed: 1, distractorCount: 3),
    );
    for (final question in q) {
      expect(gen.fromId(question.id), question);
    }
  });

  test('1,000 batches of 20 per topic and difficulty never repeat', () {
    for (final topic in _topics) {
      for (final d in Difficulty.values) {
        final gen = MathsGenerator(config: GeneratorConfig(seed: 24));
        for (var i = 0; i < 1000; i++) {
          final batch = gen.generateMany(topic, d, count: 20);
          final keys = batch.map((q) => q.prompt).toSet();
          expect(keys, hasLength(20), reason: '${topic.id} ${d.name} #$i');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
