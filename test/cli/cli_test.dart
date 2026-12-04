import 'dart:convert';

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/cli/cli.dart';
import 'package:test/test.dart';

import '../engine/fakes.dart';
import '../l10n/pseudo_maths_strings.dart';

/// The result of one `mathgen` run.
typedef Run = ({int code, String out, String err});

Run mathgen(
  List<String> args, {
  GeneratorRegistry? registry,
  MathsStrings strings = const EnglishMathsStrings(),
}) {
  final out = StringBuffer();
  final err = StringBuffer();
  final code = run(args, out, err, registry: registry, strings: strings);
  return (code: code, out: out.toString(), err: err.toString());
}

/// The questions in a JSON run.
List<Question> questionsOf(Run r) => [
      for (final q in (jsonDecode(r.out) as Map<String, dynamic>)['questions']
          as List<dynamic>)
        Question.fromJson(q as Map<String, dynamic>),
    ];

void main() {
  group('help, version and topics', () {
    test('--help prints the usage', () {
      final r = mathgen(['--help']);
      expect(r.code, exitOk);
      expect(r.out, contains('Usage: mathgen --topic <id>'));
      expect(r.out, contains('show-steps'));
      expect(r.err, isEmpty);
    });

    test('--version prints the version', () {
      final r = mathgen(['--version']);
      expect((r.code, r.out), (exitOk, 'mathgen $packageVersion\n'));
    });

    test('--list-topics describes every topic at every difficulty', () {
      final r = mathgen(['--list-topics']);
      expect(r.code, exitOk);
      final blocks = r.out.trimRight().split('\n\n');
      expect(blocks, hasLength(Topic.values.length));
      for (final (i, topic) in Topic.values.indexed) {
        final lines = blocks[i].split('\n');
        expect(lines.first, topic.id);
        final generator = builtInGenerators()[i];
        expect(lines.sublist(1), [
          for (final d in Difficulty.values)
            '  ${d.name}: ${generator.describe(d)}',
        ]);
      }
    });
  });

  group('usage errors exit with 64', () {
    final cases = {
      'no topic': ['-n', '3'],
      'unknown topic': ['-t', 'algebra'],
      'unknown flag': ['-t', 'addition', '--colour'],
      'extra argument': ['-t', 'addition', 'please'],
      'missing value': ['-t', 'addition', '--count'],
      'bad difficulty': ['-t', 'addition', '-d', 'tricky'],
      'bad format': ['-t', 'addition', '-f', 'pdf'],
      'count 0': ['-t', 'addition', '-n', '0'],
      'count 1001': ['-t', 'addition', '-n', '1001'],
      'count not a number': ['-t', 'addition', '-n', 'ten'],
      'negative seed': ['-t', 'addition', '-s', '-1'],
      'seed too big': ['-t', 'addition', '-s', '4294967296'],
      '1 choice': ['-t', 'addition', '-c', '1'],
      '8 choices': ['-t', 'addition', '-c', '8'],
      'topic id in the wrong case': ['-t', 'Addition'],
      'fewer questions than topics': [
        '-t', 'addition', '-t', 'fractions', '-t', 'division', '-n', '2', //
      ],
      'hex count': ['-t', 'addition', '-n', '0x5'],
      'count with a plus': ['-t', 'addition', '-n', '+5'],
      'seed with a space': ['-t', 'addition', '-s', ' 42'],
      'version with other options': ['--version', '-n', 'abc'],
      'version with list-topics': ['--version', '--list-topics'],
      'list-topics with a topic': ['--list-topics', '-t', 'bogus'],
      'list-topics with an extra argument': ['--list-topics', 'stray'],
    };
    for (final MapEntry(key: name, value: args) in cases.entries) {
      test(name, () {
        final r = mathgen(args);
        expect(r.code, exitUsage, reason: r.err);
        expect(r.out, isEmpty);
        expect(r.err, startsWith('mathgen: '));
        expect(r.err, contains('mathgen --help'));
      });
    }

    test('the message names the valid values', () {
      expect(mathgen(['-t', 'algebra']).err, contains('times_tables'));
      expect(mathgen(['-t', 'addition', '-n', '0']).err, contains('1 to 1000'));
      expect(
          mathgen(['-t', 'addition', '--colour']).err, contains('--difficulty'),
          reason: 'an unknown flag lists the options');
      expect(
          mathgen(['-t', 'addition', '-f', 'pdf']).err, contains('[markdown]'));
      expect(mathgen(['-t', 'addition', '-t', 'division', '-n', '1']).err,
          contains('at least the number of topics (2)'));
    });
  });

  test('an unexpected failure exits with 70', () {
    final r = mathgen(
      ['-t', 'test_impossible', '-s', '1'],
      registry: GeneratorRegistry([const ImpossibleGenerator()]),
    );
    expect(r.code, exitInternal);
    expect(r.out, isEmpty);
    expect(r.err, startsWith('mathgen: internal error: '));

    final noSeed = mathgen(
      ['-t', 'test_impossible'],
      registry: GeneratorRegistry([const ImpossibleGenerator()]),
    );
    expect(noSeed.err, matches(RegExp(r'^Seed: \d+\nmathgen: internal error')),
        reason: 'the seed is printed first, so the failure can be repeated');
  });

  group('json', () {
    test('parses back into the questions the library makes', () {
      final r = mathgen([
        '-t',
        'fractions',
        '-d',
        'hard',
        '-n',
        '6',
        '-s',
        '42',
        '-f',
        'json'
      ]);
      expect(r.code, exitOk);
      expect(r.err, isEmpty);
      expect((jsonDecode(r.out) as Map<String, dynamic>)['seed'], 42);
      final expected = MathsGenerator(config: GeneratorConfig(seed: 42))
          .generateMany(Topic.fractions, Difficulty.hard, count: 6);
      expect(questionsOf(r), expected);
      expect(questionsOf(r).every((q) => q.distractors.isEmpty), isTrue,
          reason: 'no choices without --choices (D57)');
    });

    test('options reach the generator', () {
      final r = mathgen([
        '-t', 'subtraction', '-n', '5', '-s', '9', '-f', 'json', //
        '-c', '5', '--allow-negatives', '--latex', '--no-unique',
      ]);
      final expected = MathsGenerator(
        config: GeneratorConfig(
          seed: 9,
          distractorCount: 4,
          allowNegatives: true,
          includeLatex: true,
        ),
      ).generateMany(Topic.subtraction, Difficulty.medium,
          count: 5, unique: false);
      expect(questionsOf(r), expected);
      expect(questionsOf(r).first.latex, isNotNull);
      expect(questionsOf(r).first.distractors, hasLength(4));
    });

    test('without a seed, the chosen seed is in the JSON only', () {
      final r = mathgen(['-t', 'addition', '-n', '2', '-f', 'json']);
      expect(r.err, isEmpty);
      final seed = (jsonDecode(r.out) as Map<String, dynamic>)['seed'] as int;
      final again =
          mathgen(['-t', 'addition', '-n', '2', '-f', 'json', '-s', '$seed']);
      expect(again.out, r.out);
    });
  });

  group('mixed quizzes (D58)', () {
    test('the count is the total, split in the order given', () {
      final r = mathgen([
        '-t', 'addition', '-t', 'timesTables', '-t', 'fractions', //
        '-n', '8', '-s', '3', '-f', 'json',
      ]);
      final counts = <String, int>{};
      for (final q in questionsOf(r)) {
        counts[q.topicId] = (counts[q.topicId] ?? 0) + 1;
      }
      expect(counts, {'addition': 3, 'times_tables': 3, 'fractions': 2});
      final expected =
          MathsGenerator(config: GeneratorConfig(seed: 3)).generateQuiz({
        Topic.addition: 3,
        Topic.timesTables: 3,
        Topic.fractions: 2,
      }, difficulty: Difficulty.medium);
      expect(questionsOf(r), expected);
    });

    test('a topic named twice counts once', () {
      final once = mathgen(['-t', 'times_tables', '-n', '4', '-s', '1']);
      final twice = mathgen(
          ['-t', 'times_tables', '-t', 'timesTables', '-n', '4', '-s', '1']);
      expect(twice.out, once.out);
    });
  });

  group('text', () {
    test('questions only by default', () {
      final r = mathgen(['-t', 'addition', '-d', 'easy', '-n', '3', '-s', '5']);
      final questions = MathsGenerator(config: GeneratorConfig(seed: 5))
          .generateMany(Topic.addition, Difficulty.easy, count: 3);
      expect(
          r.out,
          [
            for (final (i, q) in questions.indexed) '${i + 1}. ${q.prompt}\n',
          ].join('\n'));
    });

    test('choices, answers and steps', () {
      final r = mathgen([
        '-t', 'division', '-n', '1', '-s', '5', '-c', '4', //
        '--show-answers', '--show-steps',
      ]);
      final q =
          MathsGenerator(config: GeneratorConfig(seed: 5, distractorCount: 3))
              .generate(Topic.division, Difficulty.medium);
      const labels = ['A', 'B', 'C', 'D'];
      expect(
          r.out,
          [
            '1. ${q.prompt}',
            for (final (i, c) in q.choices.indexed)
              '   ${labels[i]}) ${c.display}',
            '   Answer: ${labels[q.correctChoiceIndex]}) ${q.answer.display}',
            for (final s in q.steps) '   - ${s.explanation}',
            '',
          ].join('\n'));
    });

    test('without a seed, the seed goes to stderr and reproduces the output',
        () {
      final r = mathgen(['-t', 'percentages', '-n', '3']);
      final seed = RegExp(r'^Seed: (\d+)\n$').firstMatch(r.err)!.group(1)!;
      expect(mathgen(['-t', 'percentages', '-n', '3', '-s', seed]).out, r.out);
    });
  });

  group('markdown', () {
    test('a worksheet with an answer key', () {
      final r =
          mathgen(['-t', 'addition', '-n', '3', '-s', '2', '-f', 'markdown']);
      final questions = MathsGenerator(config: GeneratorConfig(seed: 2))
          .generateMany(Topic.addition, Difficulty.medium, count: 3);
      expect(
          r.out,
          [
            '# Addition (medium)',
            '',
            for (final (i, q) in questions.indexed) ...[
              '${i + 1}. ${q.prompt}',
              ''
            ],
            '## Answer key',
            '',
            for (final (i, q) in questions.indexed)
              '${i + 1}. ${q.answer.display}',
            '',
          ].join('\n'));
    });

    test('seven choices are labelled A to G, and the key names the letter', () {
      final r = mathgen([
        '-t',
        'multiplication',
        '-n',
        '2',
        '-s',
        '8',
        '-c',
        '7',
        '-f',
        'markdown',
      ]);
      for (final letter in 'ABCDEFG'.split('')) {
        expect(
            RegExp('^   - \\*\\*$letter\\*\\* ', multiLine: true)
                .allMatches(r.out),
            hasLength(2));
      }
      final key = r.out.split('## Answer key').last;
      expect(RegExp(r'^\d\. [A-G]\) ', multiLine: true).allMatches(key),
          hasLength(2));
    });

    test('mixed title, steps and LaTeX', () {
      final r = mathgen([
        '-t', 'linear_equations', '-t', 'order_of_operations', '-n', '2', //
        '-s', '4', '-f', 'markdown', '--show-steps', '--latex',
      ]);
      expect(r.out,
          startsWith('# Linear equations and Order of operations (medium)\n'));
      final key = r.out.split('## Answer key').last;
      expect(key, contains(r'   - '));
      expect(RegExp(r'^   \$.+\$$', multiLine: true).allMatches(r.out),
          hasLength(2),
          reason: 'one LaTeX line per question');
      expect(
          RegExp(r' \$[^$]+\$$', multiLine: true).allMatches(key), isNotEmpty,
          reason: 'steps carry LaTeX');
    });

    test('items from 10 on keep their choices and steps inside the item', () {
      final r = mathgen([
        '-t', 'addition', '-n', '11', '-s', '6', '-c', '3', //
        '-f', 'markdown', '--show-steps', '--latex',
      ]);
      final lines = r.out.split('\n');
      String? marker;
      for (final line in lines) {
        final item = RegExp(r'^(\d+)\. ').firstMatch(line);
        if (item != null) {
          marker = item.group(0);
        } else if (line.startsWith(' ')) {
          final indent = line.length - line.trimLeft().length;
          expect(indent, marker!.length, reason: line);
        }
      }
      expect(r.out, contains('\n10. '));
      expect(r.out, contains('\n    - **A** '));
      expect(r.out, contains('\n    \$'));
    });

    test('markdown characters in the text are escaped', () {
      final r = mathgen(
        ['-t', 'test_markdown', '-n', '1', '-s', '1', '-f', 'markdown'],
        registry: GeneratorRegistry([const _MarkdownCharacters()]),
      );
      expect(r.out, contains(r'1. Is 2 \* 3 \$6 or \_6\_ \[\#\]?'));
      expect(r.out, startsWith('# test\\_markdown (medium)\n'));
    });
  });

  group('every worksheet word goes through MathsStrings (D61)', () {
    final letter = RegExp('[A-Za-z]');
    for (final format in ['text', 'markdown']) {
      test(format, () {
        final r = mathgen([
          '-t', 'word_problems', '-t', 'fractions', '-d', 'hard', //
          '-n', '6', '-s', '11', '-c', '4', '-f', format,
          '--show-answers', '--show-steps',
        ], strings: const PseudoMathsStrings());
        expect(r.code, exitOk);
        expect(withoutWrapped(r.out), isNot(contains(letter)));
      });
    }
  });
}

/// A prompt full of characters that markdown treats as formatting.
final class _MarkdownCharacters extends QuestionGenerator {
  const _MarkdownCharacters();

  @override
  TopicKey get topic => const CustomTopic('test_markdown');

  @override
  String describe(Difficulty difficulty) => '';

  @override
  Question generate(QuestionContext ctx) => ctx.question(
        prompt: r'Is 2 * 3 $6 or _6_ [#]?',
        answer: IntegerAnswer(6),
        steps: [SolutionStep('6.')],
      );
}
