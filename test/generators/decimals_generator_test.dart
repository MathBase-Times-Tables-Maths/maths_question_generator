@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

/// The `kind` and the two operands, as (scaled value, decimal places), from
/// [q]'s metadata.
(String, (int, int), (int, int)) _read(Question q) {
  final [first as List<Object>, second as List<Object>] =
      q.metadata['operands']! as List<Object>;
  final [sa as int, da as int] = first;
  final [sb as int, db as int] = second;
  return (q.metadata['kind']! as String, (sa, da), (sb, db));
}

int _pow10(int p) => p == 0 ? 1 : 10 * _pow10(p - 1);

void main() {
  const generator = DecimalsGenerator();

  /// The displays of [generator]'s candidates for a question with these
  /// operands and [answer], built on the id of a real question.
  List<String> candidates(
    String kind,
    (int, int) a,
    (int, int) b,
    DecimalAnswer answer,
  ) {
    final real = sample(Topic.decimals, Difficulty.easy, count: 1).single;
    final q = Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: answer,
      steps: real.steps,
      metadata: {
        'kind': kind,
        'operands': [
          [a.$1, a.$2],
          [b.$1, b.$2],
        ],
      },
    );
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  group('DecimalsGenerator', () {
    sharedGeneratorTests(
      Topic.decimals,
      generator,
      negativesPossible: (d) => d == Difficulty.medium,
      check: (q, d, negatives) {
        final (kind, (sa, da), (sb, db)) = _read(q);
        final answer = q.answer as DecimalAnswer;
        expect(answer.scaledValue % 10, isNot(0),
            reason: 'never a trailing zero or a whole number: ${q.id}');
        if (answer.scaledValue < 0) {
          expect(
              negatives && d == Difficulty.medium && kind == 'subtract', isTrue,
              reason: q.id);
        }
        switch (d) {
          case Difficulty.easy:
            expect(kind, anyOf('add', 'subtract'));
            expect((da, db), (1, 1));
            expect(sa, inInclusiveRange(11, 99));
            expect(sb, inInclusiveRange(11, 99));
            if (kind == 'add') {
              expect(sa % 10 + sb % 10, greaterThan(10), reason: q.id);
            } else {
              expect(sa % 10, lessThan(sb % 10), reason: q.id);
              expect(sb, lessThan(sa));
            }
          case Difficulty.medium:
            if (db == 0) {
              expect(kind, anyOf('multiply', 'divide'));
              expect(sb, anyOf(10, 100, 1000));
            } else {
              expect(kind, anyOf('add', 'subtract'));
              expect({da, db}, {1, 2});
              expect(sa, lessThan(100 * _pow10(da)));
              expect(sb, lessThan(100 * _pow10(db)));
            }
          case Difficulty.hard:
            expect(kind, anyOf('multiply', 'divide'));
            if (kind == 'divide') {
              expect(db, 0);
              expect(sb, inInclusiveRange(2, 9));
              expect(sa, lessThan(100 * _pow10(da)));
            } else if (da == 0 || db == 0) {
              final whole = da == 0 ? sa : sb;
              expect(whole, inInclusiveRange(2, 9));
            } else {
              expect((da, db), (1, 1));
              expect(sa < 10 || sb < 10, isTrue, reason: q.id);
            }
        }
      },
    );

    test('every kind of question appears', () {
      final kinds = <(Difficulty, String, bool)>{};
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.decimals, d, count: 200)) {
          final (kind, _, (sb, db)) = _read(q);
          kinds.add((d, kind, db == 0 && sb >= 10));
        }
      }
      expect(kinds, {
        (Difficulty.easy, 'add', false),
        (Difficulty.easy, 'subtract', false),
        (Difficulty.medium, 'add', false),
        (Difficulty.medium, 'subtract', false),
        (Difficulty.medium, 'multiply', true),
        (Difficulty.medium, 'divide', true),
        (Difficulty.hard, 'multiply', false),
        (Difficulty.hard, 'divide', false),
      });
    });

    test('worked steps follow the method for each kind', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.decimals, d, count: 200)) {
          final (kind, (_, da), (sb, db)) = _read(q);
          final first = q.steps.first.explanation;
          final all = q.steps.map((s) => s.explanation).join(' ');
          if (kind == 'add' || kind == 'subtract') {
            expect(first, 'Line up the decimal points.');
            if (da != db) expect(all, contains('so both numbers have 2'));
            expect(all, contains('tenths'));
          } else if (db == 0 && sb >= 10) {
            expect(first, contains('moves every digit'));
            expect(q.steps, hasLength(2));
          } else if (kind == 'multiply') {
            expect(first, startsWith('Leave out the decimal points'));
            expect(all, contains('decimal place'));
          } else {
            expect(first, startsWith('Leave out the decimal points'));
            expect(all, contains('Put the decimal point in the answer'));
          }
        }
      }
    });

    test('column steps name the decimal columns', () {
      final q = sample(Topic.decimals, Difficulty.easy).firstWhere((q) =>
          _read(q).$1 == 'add' && (q.answer as DecimalAnswer).value > 10);
      final (_, (sa, _), (sb, _)) = _read(q);
      final tenths = sa % 10 + sb % 10;
      expect(
          q.steps[1].explanation,
          'Add the tenths: ${sa % 10} + ${sb % 10} = $tenths. '
          'Write ${tenths % 10} and carry 1.');
      expect(q.steps[1].expression,
          '0.${sa % 10} + 0.${sb % 10} = 1.${tenths % 10}');
      expect(q.steps[2].explanation, startsWith('Add the ones:'));
    });

    test('negative answers explain the swap', () {
      final q = sample(Topic.decimals, Difficulty.medium, allowNegatives: true)
          .firstWhere((q) => (q.answer as DecimalAnswer).scaledValue < 0);
      expect(
        q.steps.map((s) => s.explanation).join(' '),
        contains('make the answer negative'),
      );
    });

    test('zero is never an answer or a choice', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.decimals, d,
            count: 300, distractorCount: GeneratorConfig.maxDistractors)) {
          expect(generator.zeroAnswersPossible(q), isFalse);
          for (final x in [q.answer, ...q.distractors]) {
            expect((x as DecimalAnswer).scaledValue, isNot(0));
          }
        }
      }
    });

    group('distractors (spec §9, D76)', () {
      test('digits lined up on the right: 4.5 + 2.37 → 2.82', () {
        expect(
          candidates('add', (45, 1), (237, 2), DecimalAnswer(687, 2)),
          containsAllInOrder(['2.82', '2.13']),
        );
      });

      test('forgot to carry across the point: 3.4 + 2.7 → 5.1', () {
        expect(
          candidates('add', (34, 1), (27, 1), DecimalAnswer(61, 1)).first,
          '5.1',
        );
      });

      test('forgot to exchange, then added: 4.2 − 2.7 → 2.5, 6.9', () {
        expect(
          candidates('subtract', (42, 1), (27, 1), DecimalAnswer(15, 1)),
          containsAllInOrder(['2.5', '6.9', '0.15']),
        );
      });

      test('a negative answer offers the sign error first', () {
        expect(
          candidates('subtract', (27, 1), (42, 1), DecimalAnswer(-15, 1)).first,
          '1.5',
        );
      });

      test('× 100: moved the wrong way, one place too far or too few', () {
        expect(
          candidates('multiply', (7255, 3), (100, 0), DecimalAnswer(7255, 1)),
          // One place too few would be the whole number 7,255: left out.
          containsAllInOrder(['0.07255', '72.55']),
        );
      });

      test('÷ 100: moved one place too far or too few', () {
        expect(
          candidates('divide', (1781, 0), (100, 0), DecimalAnswer(1781, 2)),
          containsAllInOrder(['1.781', '178.1', '0.1781', '0.01781']),
        );
      });

      test('decimal × decimal: the point in the wrong place, 0.3 × 0.4', () {
        expect(
          candidates('multiply', (3, 1), (4, 1), DecimalAnswer(12, 2)),
          containsAllInOrder(['1.2', '0.012', '0.7']),
        );
      });

      test('3.4 × 6: the parts multiplied separately → 18.24', () {
        expect(
          candidates('multiply', (34, 1), (6, 0), DecimalAnswer(204, 1)),
          containsAllInOrder(['18.24', '2.04', '9.4']),
        );
        expect(
          candidates('multiply', (6, 0), (34, 1), DecimalAnswer(204, 1)).first,
          '18.24',
        );
      });

      test('7.2 ÷ 4: the point one place out, subtracted instead', () {
        expect(
          candidates('divide', (72, 1), (4, 0), DecimalAnswer(18, 1)),
          containsAllInOrder(['0.18', '3.2']),
        );
      });

      test('no choice ends in 0 or is whole, even with the most choices', () {
        for (final d in Difficulty.values) {
          for (final q in sample(Topic.decimals, d,
              count: 500,
              allowNegatives: true,
              distractorCount: GeneratorConfig.maxDistractors)) {
            for (final x in q.distractors) {
              final shown = x.display;
              expect(shown, contains('.'), reason: q.id);
              expect(shown, isNot(endsWith('0')), reason: q.id);
            }
          }
        }
      });

      test('candidates never end in 0', () {
        for (final d in Difficulty.values) {
          for (final q in sample(Topic.decimals, d, count: 300)) {
            final ctx = QuestionContext(
              questionId: q.parsedId,
              config: GeneratorConfig(seed: 1, allowNegatives: true),
            ).withForkedRng('distractors');
            for (final c in generator.distractorCandidates(q, ctx)) {
              expect((c as DecimalAnswer).scaledValue % 10, isNot(0));
            }
          }
        }
      });
    });

    test('verify rejects a wrong or unnormalised answer', () {
      final q = sample(Topic.decimals, Difficulty.hard, count: 1).single;
      final a = q.answer as DecimalAnswer;
      Question withAnswer(Answer answer) => Question(
            id: q.id,
            topicId: q.topicId,
            difficulty: q.difficulty,
            prompt: q.prompt,
            answer: answer,
            steps: q.steps,
            metadata: q.metadata,
          );
      expect(generator.verify(q), isTrue);
      expect(
        generator.verify(
            withAnswer(DecimalAnswer(a.scaledValue + 1, a.decimalPlaces))),
        isFalse,
      );
      expect(
        generator.verify(
            withAnswer(DecimalAnswer(a.scaledValue * 10, a.decimalPlaces + 1))),
        isFalse,
      );
    });
  });

  test('placeName covers the decimal columns', () {
    const en = EnglishMathsStrings();
    expect(en.placeName(-1), 'tenths');
    expect(en.placeName(-2, plural: false), 'hundredth');
    expect(en.placeName(-4), 'ten-thousandths');
    expect(en.placeName(-7), '10^-7s');
    expect(en.placeName(7), '10^7s');
    expect(en.placeName(6, plural: false), 'million');
    expect(en.stepExchange('2', '7', 0, -1),
        '2 is smaller than 7, so exchange 1 one for 10 tenths.');
  });
}
