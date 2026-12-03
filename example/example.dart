import 'package:maths_question_generator/maths_question_generator.dart';

/// A custom generator: "What is double n?".
///
/// Built-in topics arrive in later releases; until then, register your own.
final class DoublingGenerator extends QuestionGenerator {
  const DoublingGenerator();

  @override
  TopicKey get topic => const CustomTopic('doubling');

  @override
  String describe(Difficulty difficulty) => 'Double a number up to 100.';

  @override
  Question generate(QuestionContext ctx) {
    final n = ctx.rng.nextIntInRange(2, 100);
    return ctx.question(
      prompt: 'What is double $n?',
      answer: IntegerAnswer(2 * n),
      steps: [SolutionStep('Double $n is $n + $n = ${2 * n}.')],
    );
  }

  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final answer = (question.answer as IntegerAnswer).value;
    return [IntegerAnswer(answer ~/ 2 * 3)]; // tripled instead of doubled
  }

  @override
  bool verify(Question question) =>
      (question.answer as IntegerAnswer).value.isEven;
}

void main() {
  print('maths_question_generator $packageVersion');

  final gen = MathsGenerator(
    config: GeneratorConfig(seed: 42, distractorCount: 3),
    registry: GeneratorRegistry([const DoublingGenerator()]),
  );
  const doubling = CustomTopic('doubling');

  // A batch of questions with multiple-choice options.
  for (final q in gen.generateMany(doubling, Difficulty.easy, count: 3)) {
    print('${q.id}  ${q.prompt}');
    print('  choices: ${q.choices.map((c) => c.display).join(' | ')}');
    print('  answer: ${q.answer.display}; "${q.answer.display}" is '
        '${q.answer.matches(q.answer.display) ? 'right' : 'wrong'}');
  }

  // Any question can be rebuilt from its id.
  final q = gen.generateAt(doubling, Difficulty.easy, index: 7);
  print('rebuilt from id: ${gen.fromId(q.id) == q}');
}
