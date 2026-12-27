@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/engine/distractor_pipeline.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

int _int(Question q, String key) => q.metadata[key]! as int;

int _pow(int base, int exponent) {
  var value = 1;
  for (var i = 0; i < exponent; i++) {
    value *= base;
  }
  return value;
}

const _digits = '⁰¹²³⁴⁵⁶⁷⁸⁹';

/// Works out [expression] as printed, such as `3 × 2³ − √16`, with no help
/// from the generator.
int _evaluate(String expression) {
  int number(String s) => int.parse(s.replaceAll(',', ''));
  int factor(String s) {
    if (s.startsWith('√') || s.startsWith('∛')) {
      final n = number(s.substring(1));
      final degree = s.startsWith('√') ? 2 : 3;
      return [
        for (var r = 1; r <= 100; r++)
          if (_pow(r, degree) == n) r,
      ].single;
    }
    final match = RegExp('^([0-9,]+)([$_digits]*)\$').firstMatch(s)!;
    final power = match[2]!;
    if (power.isEmpty) return number(match[1]!);
    return _pow(
      number(match[1]!),
      int.parse([for (final c in power.split('')) _digits.indexOf(c)].join()),
    );
  }

  int product(String s) =>
      s.split(' × ').map(factor).reduce((value, f) => value * f);
  var total = 0;
  var sign = 1;
  for (final part in expression.split(' ')) {
    if (part == '−') sign = -1;
  }
  final parts = expression.split(RegExp(' [+−] '));
  expect(parts.length, lessThanOrEqualTo(2));
  total = product(parts.first);
  if (parts.length == 2) total += sign * product(parts.last);
  return total;
}

void main() {
  final generator = PowersAndRootsGenerator();

  Question made(Map<String, Object> metadata, int answer) {
    final real = sample(Topic.powersAndRoots, Difficulty.easy, count: 1).single;
    return Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: IntegerAnswer(
        answer,
        powerBase:
            const ['index_law', 'missing_power'].contains(metadata['kind'])
                ? metadata['base']! as int
                : null,
      ),
      steps: real.steps,
      metadata: metadata,
    );
  }

  List<String> candidates(Map<String, Object> metadata, int answer) {
    final q = made(metadata, answer);
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  bool inWords(Question q) =>
      const ['index_law', 'missing_power'].contains(_kind(q));

  Question find(Difficulty d, String kind, [bool Function(Question)? test]) =>
      sample(Topic.powersAndRoots, d).firstWhere(
        (q) => _kind(q) == kind && (test == null || test(q)),
      );

  group('PowersAndRootsGenerator', () {
    sharedGeneratorTests(
      Topic.powersAndRoots,
      generator,
      negativesPossible: (d) => false,
      wordPrompt: inWords,
      check: (q, d, negatives) {
        final answer = intAnswer(q);
        expect(answer, greaterThan(0), reason: q.id);
        expect(
          _kind(q),
          switch (d) {
            Difficulty.easy => anyOf('power', 'square_root'),
            Difficulty.medium => anyOf('power', 'cube_root', 'sum'),
            Difficulty.hard => anyOf(
                'power', 'index_law', 'missing_power', 'order_of_operations'),
          },
          reason: q.id,
        );
        switch (_kind(q)) {
          case 'missing_power':
            expect(_pow(_int(q, 'base'), answer), _int(q, 'number'));
          case 'index_law':
            final [m as int, n as int] = q.metadata['exponents']! as List;
            // Check the law itself, with 2 for any base.
            final (left, right) = switch (q.metadata['law']) {
              'multiply' => (_pow(2, m) * _pow(2, n), _pow(2, answer)),
              'divide' => (_pow(2, m), _pow(2, n) * _pow(2, answer)),
              _ => (_pow(_pow(2, m), n), _pow(2, answer)),
            };
            expect(left, right, reason: q.prompt);
          default:
            final printed = RegExp(r'^What is (.+)\?$').firstMatch(q.prompt)!;
            expect(_evaluate(printed[1]!), answer, reason: q.prompt);
        }
        if (_kind(q) == 'power') {
          final exponent = _int(q, 'exponent');
          expect(
            exponent,
            switch (d) {
              Difficulty.easy => anyOf(2, 3),
              Difficulty.medium => inInclusiveRange(3, 10),
              Difficulty.hard => anyOf(0, 1),
            },
          );
          expect(answer, lessThanOrEqualTo(10000), reason: q.prompt);
        }
      },
    );

    test('easy has every square, cube and square root', () {
      final prompts = {
        for (final q in sample(Topic.powersAndRoots, Difficulty.easy)) q.prompt,
      };
      expect(prompts, {
        for (var i = 2; i <= 12; i++) 'What is $i²?',
        for (var i = 2; i <= 5; i++) 'What is $i³?',
        for (var i = 2; i <= 12; i++) 'What is √${i * i}?',
      });
    });

    test('every kind of hard question appears', () {
      final questions = sample(Topic.powersAndRoots, Difficulty.hard);
      expect({
        for (final q in questions)
          '${_kind(q)} ${q.metadata['law'] ?? q.metadata['form'] ?? ''}'.trim(),
      }, {
        'power',
        'missing_power',
        'index_law multiply',
        'index_law divide',
        'index_law power',
        'order_of_operations multiply_power',
        'order_of_operations add_product',
        'order_of_operations multiply_root',
      });
      expect({
        for (final q in questions)
          if (_kind(q) == 'power') q.metadata['exponent'],
      }, {
        0,
        1,
      });
    });

    test('a mistake never gives the right answer', () {
      for (final d in [Difficulty.medium, Difficulty.hard]) {
        for (final q in sample(Topic.powersAndRoots, d)) {
          // Swapping the numbers of 4⁴ changes nothing, so it is no mistake.
          if (q.metadata['base'] == q.metadata['exponent'] &&
              _kind(q) == 'power') {
            continue;
          }
          expect(
            candidates(q.metadata, intAnswer(q)),
            isNot(contains(q.answer.display)),
            reason: q.prompt,
          );
        }
      }
    });

    test('distractors', () {
      // 2⁵: × then 2⁶, 2⁴, 5², one 2 more or fewer, 3⁵ and 1⁵.
      final power = candidates({'kind': 'power', 'base': 2, 'exponent': 5}, 32);
      expect(power.first, '10');
      expect(power.skip(1).toSet(), {'64', '16', '25', '34', '30', '243', '1'});
      expect(
        candidates({'kind': 'power', 'base': 5, 'exponent': 0}, 1),
        ['0', '5'],
      );
      expect(
        candidates({'kind': 'power', 'base': 5, 'exponent': 1}, 5),
        ['1', '6'],
      );

      // √64: halved, then the cube root.
      expect(
        candidates({'kind': 'square_root', 'number': 64}, 8).take(2),
        ['32', '4'],
      );
      expect(
        candidates({'kind': 'square_root', 'number': 81}, 9),
        isNot(contains('40')),
      );
      // ∛64: not divisible by 3, so the square root comes first.
      expect(candidates({'kind': 'cube_root', 'number': 64}, 4).first, '8');
      expect(candidates({'kind': 'cube_root', 'number': 27}, 3).first, '9');

      // 3² + √16: 6 + 8; then 6 + 4, 9 + 8 and 9 − 4.
      final sum = candidates({
        'kind': 'sum',
        'operator': '+',
        'terms': [
          ['power', 3, 2],
          ['square_root', 16],
        ],
      }, 13);
      expect(sum.first, '14');
      expect(sum.skip(1).toSet(), {'10', '17', '5'});

      List<String> law(String law, int m, int n, int answer) => candidates({
            'kind': 'index_law',
            'base': 2,
            'law': law,
            'exponents': [m, n],
          }, answer);
      expect(law('multiply', 3, 4, 7).first, '12');
      expect(law('divide', 8, 2, 6).first, '4');
      expect(law('divide', 7, 2, 5).first, '9');
      expect(law('power', 3, 4, 12).first, '7');

      expect(
        candidates({'kind': 'missing_power', 'base': 3, 'number': 81}, 4).first,
        '27',
      );

      // 3 × 2³ − √16: 6³ − 4; then 3 × 6 − 4, 24 − 8 and 18 − 8.
      final order = candidates({
        'kind': 'order_of_operations',
        'form': 'multiply_power',
        'operator': '-',
        'numbers': [3, 2, 3, 16],
      }, 20);
      expect(order.first, '212');
      expect(order.skip(1).toSet(), {'14', '16', '10'});
    });

    test('0 is offered only for a power of 0', () {
      var zeros = 0;
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.powersAndRoots, d, distractorCount: 4)) {
          if (q.distractors.any((x) => x.display == '0')) {
            zeros++;
            expect(q.metadata['exponent'], 0, reason: q.prompt);
          }
        }
      }
      expect(zeros, greaterThan(0));
    });

    test('a power of 0 always offers 0', () {
      for (final count in [1, 3, 6]) {
        for (final q in sample(
          Topic.powersAndRoots,
          Difficulty.hard,
          distractorCount: count,
        )) {
          if (q.metadata['exponent'] != 0) continue;
          expect(q.distractors.map((x) => x.display), contains('0'),
              reason: q.prompt);
        }
      }
    });

    test('a question asking for a power accepts the whole power', () {
      var asked = 0;
      for (final q in sample(Topic.powersAndRoots, Difficulty.hard)) {
        final base = q.metadata['base'];
        final a = q.answer;
        if (inWords(q)) {
          asked++;
          expect(a.matches('$base^${a.display}'), isTrue, reason: q.prompt);
          expect(a.matches('11^${a.display}'), isFalse, reason: q.prompt);
        } else {
          expect((a as IntegerAnswer).powerBase, isNull);
        }
      }
      expect(asked, greaterThan(0));
    });

    test('the answer is spread among the sorted choices', () {
      // Easy and medium; at hard, 5⁰ = 1 can only have 0 below it.
      for (final d in [Difficulty.easy, Difficulty.medium]) {
        final places = List.filled(4, 0);
        for (final q in sample(Topic.powersAndRoots, d, distractorCount: 3)) {
          places[q.distractors
              .where((x) => compareToAnswer(q.answer, x)! < 0)
              .length]++;
        }
        for (final n in places) {
          expect(n, inInclusiveRange(180, 330), reason: '${d.name}: $places');
        }
      }
    });

    test('worked steps', () {
      List<String> texts(Question q) =>
          [for (final s in q.steps) s.explanation];
      final power =
          find(Difficulty.medium, 'power', (q) => q.prompt == 'What is 2⁵?');
      expect(texts(power), [
        'The power, 5, says how many 2s to multiply together.',
        'So 2⁵ = 32.',
      ]);
      expect(power.steps.first.expression, '2 × 2 × 2 × 2 × 2 = 32');
      expect(power.latex, '2^{5}');

      final root =
          find(Difficulty.medium, 'cube_root', (q) => intAnswer(q) == 4);
      expect(root.prompt, 'What is ∛64?');
      expect(root.latex, r'\sqrt[3]{64}');
      expect(texts(root), [
        'The cube root of 64 is the number that gives 64 when you multiply '
            'three of it together.',
        'So ∛64 = 4.',
      ]);

      final order = find(
        Difficulty.hard,
        'order_of_operations',
        (q) => q.metadata['form'] == 'add_product',
      );
      expect(texts(order).take(2), [
        'Work out the powers and roots first.',
        'Then multiply, before adding or subtracting.',
      ]);

      final zero =
          find(Difficulty.hard, 'power', (q) => q.metadata['exponent'] == 0);
      final b = _int(zero, 'base');
      expect(texts(zero), [
        'When the power goes down by 1, divide by $b.',
        'Divide by $b again to get to the power 0.',
        'Any number to the power 0 is 1 (except 0 itself).',
        'So $b⁰ = 1.',
      ]);
      expect(zero.steps[0].expression, '$b¹ = $b² ÷ $b = ${b * b} ÷ $b = $b');
      expect(zero.steps[1].expression, '$b⁰ = $b ÷ $b = 1');

      const s = EnglishMathsStrings();
      expect(s.stepIndexLawReason('multiply', '2', 3, 4),
          'In 2³, the number 2 is used 3 times. In 2⁴, it is used 4 more times.');
      for (final law in ['multiply', 'divide', 'power']) {
        final q =
            find(Difficulty.hard, 'index_law', (q) => q.metadata['law'] == law);
        final [m as int, n as int] = q.metadata['exponents']! as List;
        final base = '${q.metadata['base']}';
        final asked = q.prompt.split(' = ').first;
        expect(texts(q), [
          s.stepIndexLawReason(law, base, m, n),
          s.stepIndexLaw(law),
          'So the power is ${intAnswer(q)}.',
        ]);
        expect(q.steps.last.expression,
            '$asked = ${s.formatPower(base, intAnswer(q))}');
      }
    });

    test('prompts in words', () {
      const s = EnglishMathsStrings();
      expect(
        s.promptIndexLaw('2³ × 2⁴', '2'),
        '2³ × 2⁴ = 2 to the power of what?',
      );
      expect(s.promptMissingPower('3', '81'), '3 to what power is 81?');
      final q = find(
        Difficulty.hard,
        'index_law',
        (q) => q.metadata['law'] == 'power',
      );
      expect(q.prompt, matches(RegExp('^\\(\\d+[$_digits]\\)[$_digits] = ')));
    });

    test('verify rejects wrong questions', () {
      const power = {'kind': 'power', 'base': 2, 'exponent': 5};
      expect(generator.verify(made(power, 32)), isTrue);
      expect(generator.verify(made(power, 10)), isFalse);
      for (final m in <Map<String, Object>>[
        {'kind': 'square_root', 'number': 80},
        {'kind': 'missing_power', 'base': 3, 'number': 80},
        {'kind': 'other'},
      ]) {
        expect(generator.verify(made(m, 9)), isFalse);
      }
    });
  });
}
