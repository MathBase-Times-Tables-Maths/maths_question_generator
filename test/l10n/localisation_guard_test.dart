@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'pseudo_maths_strings.dart';

/// Any letter outside a ⟦…⟧ section is text that skipped MathsStrings.
final _letter = RegExp('[A-Za-z]');

/// The contents of each `\text{...}` in LaTeX.
final _latexText = RegExp(r'\\text\{([^}]*)\}');

void main() {
  test('the wrapper itself works', () {
    expect(withoutWrapped('⟦So ⟦47⟧ + ⟦38⟧.⟧'), '');
    expect(withoutWrapped('⟦a⟧ b ⟦c⟧'), ' b ');
    expect(() => withoutWrapped('⟦a'), throwsFormatException);
    expect(() => withoutWrapped('a⟧'), throwsFormatException);
  });

  test('the guard catches text that skips MathsStrings', () {
    final q = MathsGenerator(
      config: GeneratorConfig(seed: 1),
      strings: const PseudoMathsStrings(),
      registry: GeneratorRegistry([const _HardCodedEnglish()]),
    ).generate(const CustomTopic('hard_coded'), Difficulty.easy);
    expect(withoutWrapped(q.prompt), contains(_letter));
  });

  test('descriptions with custom options use MathsStrings', () {
    final ranges = OperandRanges(OperandRange(2, 20), OperandRange(2, 9));
    final options =
        ArithmeticOptions(easy: ranges, medium: ranges, hard: ranges);
    final custom = <QuestionGenerator>[
      AdditionGenerator(options: options),
      SubtractionGenerator(
        options: ArithmeticOptions(
          easy: OperandRanges(OperandRange(10, 20), OperandRange(2, 9)),
        ),
      ),
      MultiplicationGenerator(options: options),
      DivisionGenerator(options: options),
      TimesTablesGenerator(
        options: TimesTablesOptions(tables: {3}, missingFactorPercent: 50),
      ),
      TimesTablesGenerator(options: TimesTablesOptions(tables: {3, 4})),
      WordProblemsGenerator(
        options: WordProblemsOptions(contexts: {WordContext.money}),
      ),
    ];
    for (final g in custom) {
      for (final d in Difficulty.values) {
        final text = g.describeWith(d, const PseudoMathsStrings());
        expect(withoutWrapped(text), isNot(contains(_letter)),
            reason: '${g.topic.id} ${d.name}: $text');
      }
    }
  });

  test('the times-tables example uses the configured tables', () {
    final g = TimesTablesGenerator(
      options: TimesTablesOptions(tables: {3}, missingFactorPercent: 50),
    );
    expect(
      g.describe(Difficulty.easy),
      'The 3 times table \u00d7 1 to 10; 50% missing factor (3 \u00d7 ? = 24).',
    );
  });

  for (final generator in builtInGenerators()) {
    final topic = generator.topic;
    test('${topic.id}: prompts, steps and descriptions use MathsStrings', () {
      for (final d in Difficulty.values) {
        expect(
          withoutWrapped(generator.describeWith(d, const PseudoMathsStrings())),
          isNot(contains(_letter)),
          reason: '${topic.id} ${d.name} description',
        );
        for (final negatives in [false, true]) {
          final pseudo = MathsGenerator(
            config: GeneratorConfig(
              seed: 3,
              allowNegatives: negatives,
              distractorCount: 3,
              includeLatex: true,
            ),
            strings: const PseudoMathsStrings(),
          ).generateMany(topic, d, count: 200, unique: false);
          for (final q in pseudo) {
            const pseudoStrings = PseudoMathsStrings();
            for (final text in [
              q.prompt,
              for (final s in q.steps) s.explanation,
              for (final s in q.steps)
                if (s.expression != null) s.expression!,
              q.answer.displayWith(pseudoStrings),
              for (final x in q.distractors) x.displayWith(pseudoStrings),
              // Words inside LaTeX live in \text{...}.
              for (final latex in [
                if (q.latex != null) q.latex!,
                for (final s in q.steps)
                  if (s.latex != null) s.latex!,
              ])
                for (final m in _latexText.allMatches(latex)) m.group(1)!,
            ]) {
              expect(withoutWrapped(text), isNot(contains(_letter)),
                  reason: '${q.id}: $text');
            }
          }
        }
      }
    });

    test('${topic.id}: changing the strings never changes the numbers', () {
      for (final d in Difficulty.values) {
        List<Question> run(MathsStrings strings) => MathsGenerator(
              config: GeneratorConfig(
                seed: 8,
                allowNegatives: true,
                distractorCount: 3,
              ),
              strings: strings,
            ).generateMany(topic, d, count: 100);
        final english = run(const EnglishMathsStrings());
        final pseudo = run(const PseudoMathsStrings());
        expect(pseudo.map((q) => q.id), english.map((q) => q.id));
        expect(pseudo.map((q) => q.answer), english.map((q) => q.answer));
        expect(pseudo.map((q) => q.metadata), english.map((q) => q.metadata));
        expect(
          pseudo.map((q) => q.distractors),
          english.map((q) => q.distractors),
        );
        expect(
          pseudo.map((q) => q.steps.length),
          english.map((q) => q.steps.length),
        );
      }
    });
  }
}

/// Writes its prompt in English directly, which the guard must catch.
final class _HardCodedEnglish extends QuestionGenerator {
  const _HardCodedEnglish();

  @override
  TopicKey get topic => const CustomTopic('hard_coded');

  @override
  String describe(Difficulty difficulty) => '';

  @override
  Question generate(QuestionContext ctx) => ctx.question(
        prompt: 'What is double 5?',
        answer: IntegerAnswer(10),
        steps: [SolutionStep(ctx.strings.stepSo('5 + 5 = 10'))],
      );
}
