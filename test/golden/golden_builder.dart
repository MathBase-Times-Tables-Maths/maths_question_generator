import 'dart:convert';

import 'package:maths_question_generator/maths_question_generator.dart';

/// The seed of the golden file.
const int goldenSeed = 42;

/// Questions per topic, difficulty and negatives setting (spec §12).
const int goldenQuestionsPerCase = 5;

/// Builds the golden file's JSON: every built-in topic × difficulty ×
/// negatives off and on × 5 questions, with `distractorCount: 3` and
/// `includeLatex: true` (spec §12).
///
/// Used by `tool/generate_golden.dart` to write the file and by the tests
/// to compare against it, so both always build it the same way.
String buildGoldenJson() {
  final questions = <Object>[];
  for (final generator in builtInGenerators()) {
    for (final difficulty in Difficulty.values) {
      for (final allowNegatives in [false, true]) {
        final gen = MathsGenerator(
          config: GeneratorConfig(
            seed: goldenSeed,
            distractorCount: 3,
            includeLatex: true,
            allowNegatives: allowNegatives,
          ),
        );
        for (final q in gen.generateMany(
          generator.topic,
          difficulty,
          count: goldenQuestionsPerCase,
        )) {
          questions.add(q.toJson());
        }
      }
    }
  }
  return '${const JsonEncoder.withIndent('  ').convert({
        'seed': goldenSeed,
        'questions': questions,
      })}\n';
}
