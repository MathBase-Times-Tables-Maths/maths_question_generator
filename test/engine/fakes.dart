import 'package:maths_question_generator/maths_question_generator.dart';

/// A small addition generator used to test the engine in isolation.
///
/// Options: [maxOperand] (default 50 gives an empty variant).
final class FakeAdditionGenerator extends QuestionGenerator {
  FakeAdditionGenerator({this.maxOperand = 50});

  final int maxOperand;

  @override
  TopicKey get topic => Topic.addition;

  @override
  String get variant => maxOperand == 50 ? '' : 'm$maxOperand';

  @override
  String describe(Difficulty difficulty) => 'a + b with a, b up to $maxOperand';

  @override
  Question generate(QuestionContext ctx) {
    final low = ctx.allowNegatives ? -maxOperand : 1;
    final a = ctx.rng.nextIntInRange(low, maxOperand);
    final b = ctx.rng.nextIntInRange(1, maxOperand);
    return ctx.question(
      prompt: 'What is $a + $b?',
      latex: ctx.includeLatex ? '$a + $b' : null,
      answer: IntegerAnswer(a + b),
      steps: [
        SolutionStep(
          'Add $a and $b.',
          expression: '$a + $b = ${a + b}',
          latex: ctx.includeLatex ? '$a + $b = ${a + b}' : null,
        ),
      ],
      metadata: {
        'operands': [a, b],
      },
    );
  }

  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final sum = (question.answer as IntegerAnswer).value;
    return [
      IntegerAnswer(sum + 10), // "carried twice"
      DecimalAnswer(sum * 10, 1), // wrong type: must be dropped
      IntegerAnswer(sum), // equals the answer: must be dropped
      IntegerAnswer(sum + 10), // duplicate: must be dropped
      IntegerAnswer(-sum), // negative: dropped unless allowed
      IntegerAnswer(sum + ctx.rng.nextIntInRange(20, 30)),
    ];
  }

  @override
  bool verify(Question question) {
    final operands = question.metadata['operands']! as List<Object>;
    final sum = (operands[0] as int) + (operands[1] as int);
    return question.answer == IntegerAnswer(sum);
  }
}

/// A topic with only three distinct questions, to test pool exhaustion.
final class TinyPoolGenerator extends QuestionGenerator {
  const TinyPoolGenerator();

  @override
  TopicKey get topic => const CustomTopic('test_tiny_pool');

  @override
  String describe(Difficulty difficulty) => 'One of three questions.';

  @override
  Question generate(QuestionContext ctx) {
    final n = ctx.rng.nextIntInRange(1, 3);
    return ctx.question(
      prompt: 'Say $n.',
      answer: IntegerAnswer(n),
      steps: [SolutionStep('It is $n.')],
    );
  }
}

/// Returns a question with the wrong id.
final class WrongIdGenerator extends QuestionGenerator {
  const WrongIdGenerator();

  @override
  TopicKey get topic => const CustomTopic('test_wrong_id');

  @override
  String describe(Difficulty difficulty) => 'Broken.';

  @override
  Question generate(QuestionContext ctx) => Question(
        id: 'v1:${ctx.questionId.seed}:test_wrong_id:'
            '${ctx.difficulty.name}:${ctx.index + 1}',
        topicId: 'test_wrong_id',
        difficulty: ctx.difficulty,
        prompt: 'Broken?',
        answer: IntegerAnswer(1),
        steps: [SolutionStep('Broken.')],
      );
}

/// Never manages to generate a question.
final class ImpossibleGenerator extends QuestionGenerator {
  const ImpossibleGenerator();

  @override
  TopicKey get topic => const CustomTopic('test_impossible');

  @override
  String describe(Difficulty difficulty) => 'Impossible.';

  @override
  Question generate(QuestionContext ctx) {
    final n = ctx.retry<int>(
      () => ctx.rng.nextIntInRange(1, 10) > 10 ? 1 : null,
      what: 'a number above 10',
    );
    return ctx.question(
      prompt: '$n?',
      answer: IntegerAnswer(n),
      steps: [SolutionStep('$n.')],
    );
  }
}

/// Generates a wrong answer, which verify() catches.
final class WrongAnswerGenerator extends QuestionGenerator {
  const WrongAnswerGenerator();

  @override
  TopicKey get topic => const CustomTopic('test_wrong_answer');

  @override
  String describe(Difficulty difficulty) => 'Wrong.';

  @override
  Question generate(QuestionContext ctx) => ctx.question(
        prompt: 'What is 2 + 2?',
        answer: IntegerAnswer(5),
        steps: [SolutionStep('2 + 2 = 5.')],
      );

  @override
  bool verify(Question question) => question.answer == IntegerAnswer(4);
}

/// A generator with an invalid topic id.
final class BadTopicGenerator extends QuestionGenerator {
  const BadTopicGenerator();

  @override
  TopicKey get topic => const CustomTopic('Bad Topic');

  @override
  String describe(Difficulty difficulty) => '';

  @override
  Question generate(QuestionContext ctx) => throw UnimplementedError();
}

/// A generator with an invalid variant.
final class BadVariantGenerator extends QuestionGenerator {
  const BadVariantGenerator();

  @override
  TopicKey get topic => const CustomTopic('test_bad_variant');

  @override
  String get variant => 'Not:Valid';

  @override
  String describe(Difficulty difficulty) => '';

  @override
  Question generate(QuestionContext ctx) => throw UnimplementedError();
}

/// A second topic, to test isolation between topics.
final class FakeDoublingGenerator extends QuestionGenerator {
  const FakeDoublingGenerator();

  @override
  TopicKey get topic => const CustomTopic('test_doubling');

  @override
  String describe(Difficulty difficulty) => 'Double a number.';

  @override
  Question generate(QuestionContext ctx) {
    final n = ctx.rng.nextIntInRange(2, 500);
    return ctx.question(
      prompt: 'What is double $n?',
      answer: IntegerAnswer(2 * n),
      steps: [SolutionStep('$n + $n = ${2 * n}.')],
    );
  }
}

/// A generator registry with the fake generators most tests need.
GeneratorRegistry fakeRegistry() => GeneratorRegistry([
      FakeAdditionGenerator(),
      const FakeDoublingGenerator(),
      const TinyPoolGenerator(),
    ]);

/// A generator using [fakeRegistry].
MathsGenerator fakeGenerator({
  int seed = 42,
  int distractorCount = 0,
  bool allowNegatives = false,
  bool includeLatex = false,
}) =>
    MathsGenerator(
      config: GeneratorConfig(
        seed: seed,
        distractorCount: distractorCount,
        allowNegatives: allowNegatives,
        includeLatex: includeLatex,
      ),
      registry: fakeRegistry(),
    );
