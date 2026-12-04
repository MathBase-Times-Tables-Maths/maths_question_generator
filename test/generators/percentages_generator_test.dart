@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

Question _make(Map<String, Object> metadata, Answer answer) => Question(
      id: 'v1:1:percentages:hard:1',
      topicId: 'percentages',
      difficulty: Difficulty.hard,
      prompt: '?',
      answer: answer,
      steps: [SolutionStep('.')],
      metadata: metadata,
    );

void main() {
  const generator = PercentagesGenerator();

  List<String> distractors(Question q) {
    final ctx = QuestionContext(
      questionId: QuestionId.parse(q.id),
      config: GeneratorConfig(seed: 1),
      strings: const EnglishMathsStrings(),
    );
    return [for (final a in generator.distractorCandidates(q, ctx)) a.display];
  }

  group('PercentagesGenerator', () {
    sharedGeneratorTests(
      Topic.percentages,
      generator,
      negativesPossible: (_) => false,
      wordPrompt: (_) => true,
      check: (q, d, negatives) {
        final m = q.metadata;
        switch (d) {
          case Difficulty.easy:
            expect(m['kind'], 'of');
            expect(m['percent'], anyOf(10, 25, 50));
            final n = m['amount']! as int;
            expect(n % 20, 0);
            expect(n, inInclusiveRange(20, 400));
          case Difficulty.medium:
            expect(m['kind'], 'of');
            final p = m['percent']! as int;
            final n = m['amount']! as int;
            expect(p, inInclusiveRange(1, 99));
            expect(n, inInclusiveRange(10, 1000));
            expect(n, isNot(100));
            expect(intAnswer(q) * 100, n * p);
          case Difficulty.hard:
            expect(m['kind'], anyOf('change', 'reverse'));
            if (m['kind'] == 'change') {
              final answer = q.answer as IntegerAnswer;
              expect(answer.unit, '%');
              final from = m['from']! as int;
              final to = m['to']! as int;
              expect(from, inInclusiveRange(10, 1000));
              expect(from, isNot(100));
              expect(to, isNot(from));
              expect(to, greaterThan(0));
              expect(
                q.prompt,
                contains(to > from ? 'increase' : 'decrease'),
              );
            } else {
              final p = m['percent']! as int;
              expect(p % 5, 0);
              expect(p, inInclusiveRange(5, 100));
              if (m['money'] == true) {
                final money = q.answer as MoneyAnswer;
                expect(money.currency, 'GBP');
                expect(money.minorUnits % 100, 0,
                    reason: 'the original is whole pounds');
                expect(money.minorUnits, inInclusiveRange(200, 20000));
              } else {
                expect(intAnswer(q), inInclusiveRange(10, 1000));
              }
            }
        }
      },
    );

    test('every kind of hard question appears, in both directions', () {
      String kind(Question q) {
        final m = q.metadata;
        if (m['kind'] == 'change') {
          final up = (m['to']! as int) > (m['from']! as int);
          return 'change-${up ? 'up' : 'down'}';
        }
        return 'reverse${m['money'] == true ? '-money' : ''}'
            '-${m['increase'] == true ? 'up' : 'down'}';
      }

      expect(
        {
          for (final q
              in sample(Topic.percentages, Difficulty.hard, count: 300))
            kind(q),
        },
        {
          'change-up',
          'change-down',
          'reverse-up',
          'reverse-down',
          'reverse-money-up',
          'reverse-money-down',
        },
      );
    });

    test('easy steps use the fraction, other steps use 1% or ×p ÷ 100', () {
      final easy = sample(Topic.percentages, Difficulty.easy, count: 1).single;
      expect(easy.steps.first.explanation, contains(', so divide by'));
      final medium = sample(Topic.percentages, Difficulty.medium);
      expect(
        medium.map((q) => q.steps.first.explanation),
        containsAll([
          'Find 1% by dividing by 100.',
          startsWith('Multiply by '),
        ]),
      );
    });

    test('"an" before 8, 11, 18 and 80', () {
      final prompts = sample(Topic.percentages, Difficulty.hard)
          .map((q) => q.prompt)
          .where((p) => p.startsWith('After '));
      for (final p in prompts) {
        final percent = RegExp(r'After an? (\d+)%').firstMatch(p)!;
        final article = p.startsWith('After an ') ? 'an' : 'a';
        expect(article, percent.group(1)!.startsWith('8') ? 'an' : 'a',
            reason: p);
      }
      const s = EnglishMathsStrings();
      expect(s.promptReversePercentage('11%', '5', increase: true),
          startsWith('After an 11%'));
      expect(s.promptReversePercentage('18%', '5', increase: true),
          startsWith('After an 18%'));
      expect(s.promptReversePercentage('110%', '5', increase: true),
          startsWith('After a 110%'));
    });

    test('verify rejects wrong answers and inconsistent metadata', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.percentages, d, count: 50)) {
          final wrong = switch (q.answer) {
            IntegerAnswer(:final value, :final unit) =>
              IntegerAnswer(value + 1, unit: unit),
            MoneyAnswer(:final minorUnits) => MoneyAnswer(minorUnits + 1),
            _ => throw StateError('unexpected answer type'),
          };
          expect(generator.verify(_make(q.metadata, wrong)), isFalse);
        }
      }
      expect(
        generator.verify(_make(
          {'kind': 'of', 'percent': 7, 'amount': 150},
          IntegerAnswer(10),
        )),
        isFalse,
        reason: '7% of 150 is not whole',
      );
      expect(
        generator.verify(_make(
          {'kind': 'change', 'from': 30, 'to': 40},
          IntegerAnswer(33, unit: '%'),
        )),
        isFalse,
      );
      expect(
        generator.verify(_make(
          {'kind': 'reverse', 'percent': 30, 'increase': true, 'after': 100},
          IntegerAnswer(77),
        )),
        isFalse,
      );
      expect(
        generator.verify(_make({'kind': 'other'}, IntegerAnswer(1))),
        isFalse,
      );
      expect(
        generator.verify(_make(
          {'kind': 'change', 'from': 40, 'to': 50},
          IntegerAnswer(25),
        )),
        isFalse,
        reason: 'a percentage change has the % unit',
      );
    });
  });

  group('percentage distractors', () {
    test('percentage as a number: 20% of 50 → 20 and 70', () {
      final q =
          _make({'kind': 'of', 'percent': 20, 'amount': 50}, IntegerAnswer(10));
      expect(distractors(q).take(2), ['20', '70']);
    });

    test('change on the wrong base: 40 → 50 is 25%, distractor 20%', () {
      final q = _make({'kind': 'change', 'from': 40, 'to': 50},
          IntegerAnswer(25, unit: '%'));
      expect(distractors(q).take(2), ['20%', '10%']);
    });

    test('reverse percentage on the wrong base: +20% gives 60 → 48', () {
      final q = _make(
        {'kind': 'reverse', 'percent': 20, 'increase': true, 'after': 60},
        IntegerAnswer(50),
      );
      expect(generator.verify(q), isTrue);
      // Then 60 treated as 20% of the original: 300.
      expect(distractors(q).take(2), ['48', '300']);
    });

    test('zero and negative candidates are left out', () {
      // After a 100% rise the wrong base gives £0.00.
      final q = _make(
        {
          'kind': 'reverse',
          'percent': 100,
          'increase': true,
          'after': 20800,
          'money': true,
        },
        MoneyAnswer(10400),
      );
      // Dividing by 100 instead of 200 would give the new price itself,
      // so it is left out too.
      expect(distractors(q), ['£10,400.00', '£1.04']);
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.percentages, d, count: 500)) {
          for (final x in distractors(q)) {
            expect(x, isNot(anyOf('0', '0%', '£0.00')), reason: q.id);
            expect(x, isNot(startsWith('\u2212')), reason: q.id);
          }
        }
      }
    });

    test('1% of a multiple of 100 has no "multiply by 1" step', () {
      final q = sample(Topic.percentages, Difficulty.medium)
          .firstWhere((q) => q.metadata['percent'] == 1);
      expect(q.steps.map((s) => s.explanation),
          isNot(contains(startsWith('Multiply by 1 '))));
    });

    test('reverse price on the wrong base: 20% off gives £36 → £43.20', () {
      final q = _make(
        {
          'kind': 'reverse',
          'percent': 20,
          'increase': false,
          'after': 3600,
          'money': true,
        },
        MoneyAnswer(4500),
      );
      expect(generator.verify(q), isTrue);
      // Then £36 treated as 20%, and pounds and pence confusion.
      expect(distractors(q), ['£43.20', '£180.00', '£4,500.00', '45p']);
    });
  });
}
