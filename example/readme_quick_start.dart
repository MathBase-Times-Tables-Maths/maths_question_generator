import 'package:maths_question_generator/maths_question_generator.dart';

void main() {
  final gen = MathsGenerator(
    config: GeneratorConfig(seed: 42, distractorCount: 3),
  );
  final q = gen.generate(Topic.addition, Difficulty.medium);

  print(q.prompt); // What is 15 + 56?
  print(q.choices.map((c) => c.display).join(', ')); // 41, 17, 71, 61
  print(q.answer.matches(' 71 ')); // true
  for (final step in q.steps) {
    print(step.explanation); // Add the ones: 5 + 6 = 11. Write 1 and carry 1. …
  }
}
