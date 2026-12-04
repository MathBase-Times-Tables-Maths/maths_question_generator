@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

List<List<int>> _operands(Question q) => [
      for (final pair in q.metadata['operands']! as List<Object>)
        (pair as List<Object>).cast<int>(),
    ];

int _gcd(int a, int b) => b == 0 ? a.abs() : _gcd(b, a % b);

Question _with(Question q, Answer answer) => Question(
      id: q.id,
      topicId: q.topicId,
      difficulty: q.difficulty,
      prompt: q.prompt,
      answer: answer,
      steps: q.steps,
      metadata: q.metadata,
    );

void main() {
  const generator = FractionsGenerator();

  group('FractionsGenerator', () {
    sharedGeneratorTests(
      Topic.fractions,
      generator,
      negativesPossible: (d) => d != Difficulty.easy,
      wordPrompt: (q) => q.metadata['kind'] == 'identify',
      check: (q, d, negatives) {
        final answer = q.answer as FractionAnswer;
        final kind = q.metadata['kind']! as String;
        final operands = _operands(q);
        expect(answer.value.numerator, answer.numerator,
            reason: 'answers are stored in simplest form');
        expect(answer.value.denominator, answer.denominator);
        expect(answer.requireSimplest, kind == 'simplify');
        expect(answer.preferMixed, d == Difficulty.hard);
        if (answer.numerator < 0) {
          expect(negatives, isTrue);
          expect(kind, 'subtract');
        }
        expect(answer.numerator, isNot(0));
        switch (d) {
          case Difficulty.easy:
            expect(kind, anyOf('simplify', 'identify'));
            final [n, den] = operands.single;
            expect(den, inInclusiveRange(2, 10));
            expect(n, inInclusiveRange(1, den - 1));
            if (kind == 'simplify') {
              expect(_gcd(n, den), greaterThan(1));
              expect(q.prompt, contains('simplest form'));
            } else {
              expect(q.metadata['story'], inInclusiveRange(0, 4));
            }
          case Difficulty.medium:
            expect(kind, anyOf('add', 'subtract'));
            final [[a, d1], [b, d2]] = operands;
            expect(d1, d2);
            expect(d1, inInclusiveRange(2, 12));
            expect([a, b], everyElement(inInclusiveRange(1, d1 - 1)));
            expect(answer.value <= Fraction.one, isTrue);
          case Difficulty.hard:
            expect(kind, anyOf('add', 'subtract', 'multiply', 'divide'));
            final mixed = q.metadata['mixed'] == true;
            for (final [n, den] in operands) {
              expect(den, inInclusiveRange(2, 12));
              expect(_gcd(n, den), 1, reason: 'operands are simplified');
              if (mixed) {
                expect(n ~/ den, inInclusiveRange(1, 5));
              } else {
                expect(n, inInclusiveRange(1, den - 1));
              }
            }
            if (!mixed && (kind == 'add' || kind == 'subtract')) {
              expect(operands[0][1], isNot(operands[1][1]));
            }
        }
      },
    );

    test('every kind of question appears', () {
      final kinds = <Difficulty, Set<String>>{};
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.fractions, d, count: 300)) {
          (kinds[d] ??= {}).add(
            '${q.metadata['kind']}${q.metadata['mixed'] == true ? '-mixed' : ''}',
          );
        }
      }
      expect(kinds[Difficulty.easy], {'simplify', 'identify'});
      expect(kinds[Difficulty.medium], {'add', 'subtract'});
      expect(kinds[Difficulty.hard], {
        'add',
        'subtract',
        'multiply',
        'divide',
        'add-mixed',
        'subtract-mixed',
      });
    });

    test('simplify questions accept only the simplest form', () {
      final q = sample(Topic.fractions, Difficulty.easy)
          .firstWhere((q) => q.metadata['kind'] == 'simplify');
      final [n, d] = _operands(q).single;
      expect(q.answer.matches('$n/$d'), isFalse);
      expect(q.answer.matches(q.answer.display), isTrue);
    });

    test('identify questions accept equivalent forms (D26)', () {
      final q = sample(Topic.fractions, Difficulty.easy).firstWhere(
        (q) {
          final [n, d] = _operands(q).single;
          return q.metadata['kind'] == 'identify' && _gcd(n, d) > 1;
        },
      );
      final [n, d] = _operands(q).single;
      expect(q.answer.matches('$n/$d'), isTrue);
      expect(q.answer.display, isNot('$n/$d'));
    });

    test('hard answers above 1 are mixed numbers; improper is accepted', () {
      final q = sample(Topic.fractions, Difficulty.hard)
          .firstWhere((q) => (q.answer as FractionAnswer).value.isImproper);
      final value = (q.answer as FractionAnswer).value;
      expect(q.answer.display, contains(' '));
      expect(
          q.answer.matches('${value.numerator}/${value.denominator}'), isTrue);
    });

    test('worked steps: common denominator, convert, add, simplify', () {
      for (final q in sample(Topic.fractions, Difficulty.hard).where(
          (q) => q.metadata['kind'] == 'add' && q.metadata['mixed'] != true)) {
        final [[_, d1], [_, d2]] = _operands(q);
        final steps = q.steps.map((s) => s.explanation).toList();
        expect(steps.first, startsWith('The lowest common denominator'));
        final converted = (d1 % d2 == 0 || d2 % d1 == 0) ? 1 : 2;
        expect(
          steps.where(
              (s) => s.startsWith('Write ') && s.contains('denominator of')),
          hasLength(converted),
          reason: q.id,
        );
        expect(steps, contains(startsWith('The denominators are the same')));
        expect(steps.last, startsWith('So '));
      }
    });

    test('mixed operands are stored as improper fractions of their value', () {
      for (final q in sample(Topic.fractions, Difficulty.hard)
          .where((q) => q.metadata['mixed'] == true)) {
        final operands = _operands(q);
        const en = EnglishMathsStrings();
        // [3, 2] is 3/2, shown in the prompt as 1 1/2.
        for (final [n, d] in operands) {
          expect(q.prompt, contains(en.formatFraction(n, d, mixed: true)));
        }
        final [[n1, d1], [n2, d2]] = operands;
        final left = Fraction(n1, d1);
        final right = Fraction(n2, d2);
        final expected =
            q.metadata['kind'] == 'add' ? left + right : left - right;
        expect((q.answer as FractionAnswer).value, expected, reason: q.id);
        expect(generator.verify(q), isTrue);
      }
    });

    test('verify accepts only the stored simplest form, as generated', () {
      final q = sample(Topic.fractions, Difficulty.easy)
          .firstWhere((q) => q.metadata['kind'] == 'identify');
      expect(generator.verify(q), isTrue);
    });

    test('worked steps for mixed numbers start by converting them', () {
      final q = sample(Topic.fractions, Difficulty.hard)
          .firstWhere((q) => q.metadata['mixed'] == true);
      expect(q.steps[0].explanation, endsWith('as an improper fraction.'));
      expect(q.steps[1].explanation, endsWith('as an improper fraction.'));
    });

    test('verify rejects wrong answers', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.fractions, d, count: 50)) {
          final a = q.answer as FractionAnswer;
          expect(
            generator.verify(_with(
              q,
              FractionAnswer(
                a.numerator + 1,
                a.denominator,
                requireSimplest: a.requireSimplest,
                preferMixed: a.preferMixed,
              ),
            )),
            isFalse,
          );
          expect(
            generator.verify(_with(
                q,
                FractionAnswer(a.numerator * 2, a.denominator * 2,
                    requireSimplest: a.requireSimplest))),
            isFalse,
            reason: 'answers must be stored simplified',
          );
          expect(generator.verify(_with(q, IntegerAnswer(1))), isFalse);
        }
      }
      final q = sample(Topic.fractions, Difficulty.easy, count: 1).single;
      expect(
        generator.verify(Question(
          id: q.id,
          topicId: q.topicId,
          difficulty: q.difficulty,
          prompt: q.prompt,
          answer: q.answer,
          steps: q.steps,
          metadata: {...q.metadata, 'kind': 'unknown'},
        )),
        isFalse,
      );
    });

    test('describe() text', () {
      expect(generator.describe(Difficulty.medium), contains('same'));
    });
  });

  group('fraction distractors', () {
    List<String> distractors(Question q) {
      final ctx = QuestionContext(
        questionId: QuestionId.parse(q.id),
        config: GeneratorConfig(seed: 1),
        strings: const EnglishMathsStrings(),
      );
      return [
        for (final a in generator.distractorCandidates(q, ctx)) a.display,
      ];
    }

    Question make(
      String kind,
      List<List<int>> operands,
      FractionAnswer answer, {
      bool mixed = false,
    }) =>
        Question(
          id: 'v1:1:fractions:hard:1',
          topicId: 'fractions',
          difficulty: Difficulty.hard,
          prompt: '?',
          answer: answer,
          steps: [SolutionStep('.')],
          metadata: {
            'kind': kind,
            'operands': operands,
            if (mixed) 'mixed': true,
          },
        );

    test('added denominators: 1/2 + 1/3 → 2/5', () {
      final q = make(
          'add',
          [
            [1, 2],
            [1, 3],
          ],
          FractionAnswer(5, 6, preferMixed: true));
      expect(generator.verify(q), isTrue);
      // Added denominators (2/5); numerators not converted (2/6 → 1/3);
      // denominators multiplied without scaling (2/6 → 1/3 again, removed
      // later by the pipeline as a duplicate); the wrong operation (1/6);
      // upside down (6/5).
      expect(distractors(q), ['2/5', '1/3', '1/3', '1/6', '1 1/5']);
    });

    test('added denominators, simplified: 1/4 + 1/2 → 2/6 → 1/3', () {
      final q = make(
          'add',
          [
            [1, 4],
            [1, 2],
          ],
          FractionAnswer(3, 4, preferMixed: true));
      expect(distractors(q).first, '1/3');
    });

    test('subtracted denominators: 5/12 − 1/4 → 4/8 → 1/2', () {
      final q = make(
          'subtract',
          [
            [5, 12],
            [1, 4],
          ],
          FractionAnswer(1, 6, preferMixed: true));
      // Subtracted denominators, numerators not converted (4/12),
      // denominators multiplied (4/48), the wrong operation (8/12), upside
      // down, then 2/12 simplified on the top only and the bottom only.
      expect(distractors(q), ['1/2', '1/3', '1/12', '2/3', '6', '1/12', '2/6']);
      // Equal denominators would give a zero denominator, so there is no
      // added-denominators candidate: the list starts with the wrong
      // operation (4/8).
      final same = make(
          'subtract',
          [
            [3, 8],
            [1, 8],
          ],
          FractionAnswer(1, 4));
      expect(distractors(same), ['1/2', '4', '1/8', '2/4']);
    });

    test('mixed numbers: whole parts and fraction parts added separately', () {
      // 1 1/2 + 2 1/3: 3 and 2/5.
      final q = make(
        'add',
        [
          [3, 2],
          [7, 3],
        ],
        FractionAnswer(23, 6, preferMixed: true),
        mixed: true,
      );
      // Then the fraction parts only (dropped the whole parts): 5/6.
      expect(distractors(q).take(4), ['3 2/5', '3 1/3', '3 1/3', '5/6']);
    });

    test('multiplied the numerators only: 2/3 × 3/4 → 6/4, shown as-is', () {
      final q = make(
          'multiply',
          [
            [2, 3],
            [3, 4],
          ],
          FractionAnswer(1, 2, preferMixed: true));
      // 6/4 in the answer's mixed style, then 6/3.
      expect(distractors(q).take(2), ['1 2/4', '2']);
    });

    test('divided without inverting: 1/2 ÷ 1/4 → 1/8', () {
      final q = make(
          'divide',
          [
            [1, 2],
            [1, 4],
          ],
          FractionAnswer(2, 1, preferMixed: true));
      expect(generator.verify(q), isTrue);
      // Not inverted, upside down, 4/2 simplified on one side only.
      expect(distractors(q), ['1/8', '1/2', '2/2', '4']);
    });

    test('partially simplified: 4/8 → 2/4 (simplify questions only)', () {
      final q = make(
          'simplify',
          [
            [4, 8],
          ],
          FractionAnswer(1, 2, requireSimplest: true));
      // Partially simplified, upside down, top only, bottom only.
      expect(distractors(q), ['2/4', '2', '1/8', '4/2']);
      expect(q.answer.matches('2/4'), isFalse);
      expect(
        distractors(make(
            'identify',
            [
              [4, 8],
            ],
            FractionAnswer(1, 2))),
        ['1', '2', '1/8', '4/2'],
        reason: 'part over the rest is 4/4, then upside down and 4/8 '
            'simplified on one side only',
      );
    });

    test('part over the rest: 3 of 8 → 3/5', () {
      expect(
        distractors(make(
            'identify',
            [
              [3, 8],
            ],
            FractionAnswer(3, 8))),
        ['3/5', '8/3'],
      );
    });

    test('simplified on the top only or the bottom only: 6/8 → 3/8, 6/4', () {
      expect(
        distractors(make(
            'simplify',
            [
              [6, 8],
            ],
            FractionAnswer(3, 4, requireSimplest: true))),
        ['4/3', '3/8', '6/4'],
      );
    });

    test('a candidate that works out to zero is left out', () {
      // 5 1/4 − 4 2/3 done in parts: 1 and (1 − 2)/(4 − 3) = 0.
      final q = make(
        'subtract',
        [
          [21, 4],
          [14, 3],
        ],
        FractionAnswer(7, 12, preferMixed: true),
        mixed: true,
      );
      expect(distractors(q), isNot(contains('0')));
      expect(distractors(q), isNot(contains('1')));
    });

    test('sign error for a negative answer', () {
      final q = sample(Topic.fractions, Difficulty.medium, allowNegatives: true)
          .firstWhere((q) => (q.answer as FractionAnswer).numerator < 0);
      final value = (q.answer as FractionAnswer).value;
      expect(
        distractors(q),
        contains(const EnglishMathsStrings()
            .formatFraction(-value.numerator, value.denominator)),
      );
    });

    test('no distractor is zero', () {
      for (final d in Difficulty.values) {
        for (final q
            in sample(Topic.fractions, d, count: 300, distractorCount: 6)) {
          expect(q.distractors.map((x) => x.display), isNot(contains('0')));
        }
      }
    });
  });
}
