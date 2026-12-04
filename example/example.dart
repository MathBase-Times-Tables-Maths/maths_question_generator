import 'package:maths_question_generator/maths_question_generator.dart';

/// A custom generator: "What is double n?".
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
  print('maths_question_generator $packageVersion\n');

  final gen = MathsGenerator(
    config: GeneratorConfig(seed: 42, distractorCount: 3),
  );

  // A single question with worked steps.
  final q = gen.generate(Topic.addition, Difficulty.medium);
  print(q.prompt);
  for (final step in q.steps) {
    print('  ${step.explanation}');
  }

  // Checking answers: lenient about spaces and thousands separators.
  print(
      'Is "${q.answer.display}" right? ${q.answer.matches(q.answer.display)}');

  // Multiple choice.
  final d = gen.generate(Topic.division, Difficulty.hard);
  print('\n${d.prompt}');
  for (final (i, choice) in d.choices.indexed) {
    print('  ${'ABCD'[i]}) ${choice.display}');
  }
  print('  Answer: ${'ABCD'[d.correctChoiceIndex]}');

  // A batch of 5 fraction questions, with no repeats.
  print('');
  for (final f
      in gen.generateMany(Topic.fractions, Difficulty.medium, count: 5)) {
    print('${f.prompt}  (${f.answer.display})');
  }

  // A mixed quiz.
  print('');
  final quiz = gen.generateQuiz(
    {Topic.timesTables: 3, Topic.subtraction: 2},
    difficulty: Difficulty.easy,
  );
  for (final question in quiz) {
    print('${question.prompt}  (${question.answer.display})');
  }

  // Options: practise only the 7 times table.
  gen.registry.replace(
    TimesTablesGenerator(options: TimesTablesOptions(tables: {7})),
  );
  print('\n${gen.generate(Topic.timesTables, Difficulty.medium).prompt}');

  // A custom topic.
  gen.registry.register(const DoublingGenerator());
  print(gen.generate(const CustomTopic('doubling'), Difficulty.easy).prompt);

  // Any question can be rebuilt from its id.
  final q7 = gen.generateAt(Topic.multiplication, Difficulty.hard, index: 7);
  print('\n${q7.id} rebuilt: ${gen.fromId(q7.id) == q7}');
}
