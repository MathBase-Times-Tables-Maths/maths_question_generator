@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

int _int(String text) => int.parse(
      text.replaceAll(',', '').replaceAll('\u2212', '-').replaceAll(' ', ''),
    );

final _numberPattern = RegExp('\u2212?\\d{1,3}(?:,\\d{3})*');

/// The sequence printed after the question mark, with null for `?`.
List<int?> _sequence(Question q) => [
      for (final t in q.prompt
          .substring(q.prompt.indexOf('sequence? ') + 10)
          .replaceAll(', …', '')
          .split(', '))
        t == '?' ? null : _int(t),
    ];

/// The rule printed in the prompt, as (number times n, constant).
(int, int) _printedRule(Question q) {
  final rule = RegExp(r'is (.+?)\. ').firstMatch(q.prompt)![1]!;
  if (RegExp('^(\u2212?\\d+)n(?: ([+\u2212]) (\\d+))?\$').firstMatch(rule)
      case final m?) {
    return (_int(m[1]!), m[3] == null ? 0 : _int('${m[2]}${m[3]}'));
  }
  final m = RegExp('^(\\d+) \u2212 (\\d+)n\$').firstMatch(rule)!;
  return (-_int(m[2]!), _int(m[1]!));
}

/// The term at [position] by counting along the sequence.
int _count(int first, int step, int position) {
  var value = first;
  for (var i = 1; i < position; i++) {
    value += step;
  }
  return value;
}

void main() {
  final generator = SequencesGenerator();

  Question made(Map<String, Object> metadata, Answer answer) {
    final real = sample(Topic.sequences, Difficulty.easy, count: 1).single;
    return Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: answer,
      steps: real.steps,
      metadata: metadata,
    );
  }

  List<String> candidates(Map<String, Object> metadata, Answer answer) {
    final q = made(metadata, answer);
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  group('SequencesGenerator', () {
    sharedGeneratorTests(
      Topic.sequences,
      generator,
      negativesPossible: (d) => true,
      wordPrompt: (q) => true,
      check: (q, d, negatives) {
        expect(
          _kind(q),
          switch (d) {
            Difficulty.easy => anyOf('next', 'missing'),
            Difficulty.medium => anyOf('next', 'missing', 'next_multiply',
                'next_divide', 'term_from_rule'),
            Difficulty.hard => anyOf('nth_term', 'term_at', 'which_term'),
          },
          reason: q.id,
        );
        final answer = q.answer;
        if (q.prompt.contains('sequence? ')) {
          final terms = _sequence(q);
          final known = terms.nonNulls.toList();
          expect(known, hasLength(4), reason: q.prompt);
          if (!negatives) {
            expect(known.every((t) => t > 0), isTrue, reason: q.prompt);
          }
          expect(known.every((t) => t.abs() < 1000), isTrue);
          switch (_kind(q)) {
            case 'next_multiply':
              final ratio = known[1] ~/ known[0];
              expect(ratio, inInclusiveRange(2, 5));
              for (var i = 1; i < 4; i++) {
                expect(known[i], known[i - 1] * ratio, reason: q.prompt);
              }
              expect(intAnswer(q), known[3] * ratio, reason: q.prompt);
            case 'next_divide':
              final ratio = known[0] ~/ known[1];
              expect(ratio, inInclusiveRange(2, 5));
              for (var i = 1; i < 4; i++) {
                expect(known[i] * ratio, known[i - 1], reason: q.prompt);
              }
              expect(intAnswer(q) * ratio, known[3], reason: q.prompt);
            case 'missing':
              final gap = terms.indexOf(null);
              expect(gap, inInclusiveRange(1, 3));
              final all = [...terms]..[gap] = intAnswer(q);
              final steps = {
                for (var i = 1; i < 5; i++) all[i]! - all[i - 1]!,
              };
              expect(steps, hasLength(1), reason: q.prompt);
            default:
              final step = known[1] - known[0];
              for (var i = 2; i < 4; i++) {
                expect(known[i] - known[i - 1], step, reason: q.prompt);
              }
              expect(
                step.abs(),
                d == Difficulty.medium
                    ? inInclusiveRange(11, 25)
                    : inInclusiveRange(2, 10),
              );
              if (answer is LinearExpressionAnswer) {
                for (var n = 1; n <= 4; n++) {
                  expect(answer.coefficient * n + answer.constant, known[n - 1],
                      reason: q.prompt);
                }
              } else {
                final position =
                    RegExp(r'What is the (\d+)th term').firstMatch(q.prompt);
                expect(
                  intAnswer(q),
                  _count(known[0], step,
                      position == null ? 5 : int.parse(position[1]!)),
                  reason: q.prompt,
                );
              }
          }
        } else {
          final (a, b) = _printedRule(q);
          expect(b, isNot(0));
          final last = _int(
            _numberPattern.allMatches(q.prompt.split('. ')[1]).single[0]!,
          );
          final value = intAnswer(q);
          if (_kind(q) == 'which_term') {
            expect(a * value + b, last, reason: q.prompt);
            expect(value, greaterThan(0));
          } else {
            expect(value, a * last + b, reason: q.prompt);
          }
          if (!negatives) {
            expect(a, greaterThan(0), reason: q.prompt);
            expect(a + b, greaterThan(0), reason: q.prompt);
          }
        }
        if (!negatives && answer is IntegerAnswer) {
          expect(answer.value, greaterThan(0), reason: q.id);
        }
      },
    );

    test('every kind of question appears', () {
      Set<String> kinds(Difficulty d) =>
          {for (final q in sample(Topic.sequences, d)) _kind(q)};
      expect(kinds(Difficulty.easy), {'next', 'missing'});
      expect(kinds(Difficulty.medium), {
        'next',
        'missing',
        'next_multiply',
        'next_divide',
        'term_from_rule'
      });
      expect(kinds(Difficulty.hard), {'nth_term', 'term_at', 'which_term'});
    });

    test('about half the questions use negative numbers when allowed', () {
      for (final d in Difficulty.values) {
        final negative = sample(Topic.sequences, d, allowNegatives: true)
            .where(
                (q) => RegExp('\u2212[^ ]').hasMatch('${q.prompt} ${q.answer}'))
            .length;
        expect(negative, inInclusiveRange(250, 600), reason: d.name);
      }
    });

    test('steps give the working', () {
      final q = sample(Topic.sequences, Difficulty.hard)
          .firstWhere((q) => _kind(q) == 'term_at');
      final step = q.metadata['step']! as int;
      final position = q.metadata['position']! as int;
      expect(q.steps[1].explanation,
          contains('is ${position - 1} steps after the first'));
      expect(q.steps[1].expression,
          '${position - 1} × $step = ${(position - 1) * step}');
      for (final q in sample(Topic.sequences, Difficulty.medium)) {
        if (_kind(q) != 'missing') continue;
        // The first step never uses the missing number.
        final [a, b] = [
          for (final m in _numberPattern
              .allMatches(q.steps.first.expression!.split(' = ').first))
            _int(m[0]!),
        ];
        expect(_sequence(q), containsAll([a, b]), reason: q.prompt);
      }
    });

    test('distractors', () {
      // 37, 31, 25, 19: 25 is shown, so going up instead is not offered.
      final down = candidates(
          {'kind': 'next', 'first': 37, 'step': -6}, IntegerAnswer(13));
      expect(down.first, '7');
      expect(down.skip(1).take(3).toSet(), {'14', '12', '6'});

      // 100, 80, ?, 40, 20: the step, 20, is shown.
      final missing = candidates(
          {'kind': 'missing', 'first': 100, 'step': -20, 'gap': 2},
          IntegerAnswer(60));
      expect(missing.take(2).toSet(), {'61', '59'});
      expect(missing, isNot(contains('20')));

      // 96, 48, 24, 12: subtracting 2 gives 10.
      final divide = candidates(
          {'kind': 'next_divide', 'first': 96, 'ratio': 2}, IntegerAnswer(6));
      expect(divide.first, '10');
      expect(divide.skip(1).take(5).toSet(), {'2', '3', '4', '7', '5'});

      final up = candidates(
          {'kind': 'next', 'first': 4, 'step': 3}, IntegerAnswer(16));
      expect(up.first, '19');

      // 3, 6, 12, 24: adding the last difference gives 36.
      final multiply = candidates(
          {'kind': 'next_multiply', 'first': 3, 'ratio': 2}, IntegerAnswer(48));
      expect(multiply.first, '36');
      expect(multiply.skip(1).take(4).toSet(), {'26', '2', '96', '72'});

      final fromRule = candidates({
        'kind': 'term_from_rule',
        'coefficient': 3,
        'constant': 2,
        'position': 10,
      }, IntegerAnswer(32));
      expect(fromRule.first, '15');
      expect(fromRule, containsAll(['312', '30', '28', '36', '35', '29']));

      final rule = candidates({'kind': 'nth_term', 'first': 5, 'step': 3},
          LinearExpressionAnswer(3, 2));
      expect(rule.first, '3n + 5');
      expect(rule.skip(1).toSet(),
          {'2n + 3', 'n + 3', '3n', '3n − 2', '2 − 3n', '3n + 8'});

      final far = candidates(
          {'kind': 'term_at', 'first': 5, 'step': 3, 'position': 20},
          IntegerAnswer(62));
      expect(far.take(2), ['65', '60']);
      expect(far.skip(2).take(3).toSet(), {'59', '57', '100'});

      final which = candidates({
        'kind': 'which_term',
        'coefficient': 4,
        'constant': -1,
        'term': 79,
      }, IntegerAnswer(20));
      expect(which.take(2), ['19', '80']);
      expect(which, contains('21'));
      expect(which, isNot(contains('315')));
    });

    test('no choice is already shown in the sequence', () {
      for (final (negatives, count) in [
        (false, 3),
        (true, 3),
        (false, GeneratorConfig.maxDistractors),
        (true, GeneratorConfig.maxDistractors),
      ]) {
        final gen = MathsGenerator(
          config: GeneratorConfig(
              seed: 7, distractorCount: count, allowNegatives: negatives),
        );
        for (final d in [Difficulty.easy, Difficulty.medium]) {
          for (final q in gen.generateMany(Topic.sequences, d, count: 400)) {
            if (_kind(q) == 'term_from_rule') continue;
            final shown = _sequence(q);
            expect(q.distractors, hasLength(count), reason: q.prompt);
            for (final c in q.distractors) {
              expect(shown, isNot(contains(_int(c.display))), reason: q.prompt);
            }
          }
        }
      }
    });

    test('a rule that goes down is worked out without negative numbers', () {
      final down = [
        for (final q in sample(Topic.sequences, Difficulty.hard))
          if (_kind(q) == 'nth_term' && (q.metadata['step']! as int) < 0) q,
      ];
      expect(down, isNotEmpty);
      for (final q in down) {
        for (final s in q.steps) {
          expect('${s.explanation} ${s.expression}',
              isNot(matches(RegExp('\u2212[^ ]'))),
              reason: q.prompt);
        }
        final first = q.metadata['first']! as int;
        final size = -(q.metadata['step']! as int);
        expect(q.steps[2].expression, '$first + $size = ${first + size}');
      }
    });

    test('verify() rejects wrong answers and metadata', () {
      final good = <(Map<String, Object>, Answer)>[
        ({'kind': 'next', 'first': 4, 'step': 3}, IntegerAnswer(16)),
        (
          {'kind': 'missing', 'first': 5, 'step': 4, 'gap': 2},
          IntegerAnswer(13)
        ),
        ({'kind': 'next_multiply', 'first': 3, 'ratio': 2}, IntegerAnswer(48)),
        ({'kind': 'next_divide', 'first': 96, 'ratio': 2}, IntegerAnswer(6)),
        (
          {
            'kind': 'term_from_rule',
            'coefficient': 3,
            'constant': 2,
            'position': 10,
          },
          IntegerAnswer(32)
        ),
        (
          {'kind': 'term_at', 'first': 5, 'step': 3, 'position': 20},
          IntegerAnswer(62)
        ),
        (
          {'kind': 'which_term', 'coefficient': 4, 'constant': -1, 'term': 79},
          IntegerAnswer(20)
        ),
      ];
      for (final (m, a) in good) {
        expect(generator.verify(made(m, a)), isTrue, reason: '$m');
        expect(generator.verify(made(m, IntegerAnswer(17))), isFalse);
      }
      const rule = {'kind': 'nth_term', 'first': 5, 'step': 3};
      bool ok(Answer a) => generator.verify(made(rule, a));
      expect(ok(LinearExpressionAnswer(3, 2)), isTrue);
      expect(ok(LinearExpressionAnswer(3, 5)), isFalse);
      expect(ok(LinearExpressionAnswer(2, 3)), isFalse);
      expect(ok(IntegerAnswer(5)), isFalse);
      expect(
        generator.verify(made(
          {'kind': 'which_term', 'coefficient': 4, 'constant': -1, 'term': 80},
          IntegerAnswer(20),
        )),
        isFalse,
      );
      expect(
        generator.verify(made(
          {'kind': 'next_divide', 'first': 100, 'ratio': 2},
          IntegerAnswer(6),
        )),
        isFalse,
      );
      expect(
          generator.verify(made({'kind': 'other'}, IntegerAnswer(1))), isFalse);
    });
  });
}
