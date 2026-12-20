import 'package:maths_question_generator/maths_question_generator.dart';

void main() {
  final gen =
      MathsGenerator(config: GeneratorConfig(seed: 42, distractorCount: 3));
  final q = gen.generate(Topic.addition, Difficulty.medium);
  print(q.prompt); // What is 15 + 56?
  print(q.choices.map((c) => c.display).join(', ')); // 72, 74, 71, 701
  print(q.answer.matches(' 71 ')); // true
  print(q.steps[0].explanation); // Add the ones: 5 + 6 = 11. …
}
