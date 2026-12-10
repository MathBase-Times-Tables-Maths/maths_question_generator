@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

bool _temperature(Question q) => q.metadata['context'] == 'temperature';

void main() {
  const generator = NegativeNumbersGenerator();

  /// The displays of [generator]'s candidates for a question with these
  /// operands and [answer], built on the id of a real question.
  List<String> candidates(String kind, int a, int b, IntegerAnswer answer) {
    final real =
        sample(Topic.negativeNumbers, Difficulty.easy, count: 1).single;
    final q = Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: answer,
      steps: real.steps,
      metadata: {
        'kind': kind,
        'operands': [a, b],
      },
    );
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  group('NegativeNumbersGenerator', () {
    sharedGeneratorTests(
      Topic.negativeNumbers,
      generator,
      negativesPossible: (d) => true,
      alwaysNegative: true,
      wordPrompt: _temperature,
      check: (q, d, negatives) {
        final (a, b) = operands(q);
        final kind = _kind(q);
        final r = intAnswer(q);
        expect(r, isNot(0), reason: q.id);
        expect(
          r,
          switch (kind) {
            'add' => a + b,
            'subtract' => a - b,
            'multiply' => a * b,
            _ => a ~/ b,
          },
          reason: q.id,
        );
        switch (d) {
          case Difficulty.easy:
            expect(kind, anyOf('add', 'subtract'));
            expect(a, inInclusiveRange(-10, 10));
            expect(b, inInclusiveRange(1, 10));
            expect(r, inInclusiveRange(-10, 10));
            expect(a < 0, isNot(r < 0), reason: 'crosses zero: ${q.id}');
            expect(a, isNot(0));
            expect((q.answer as IntegerAnswer).unit,
                _temperature(q) ? '°C' : isNull);
          case Difficulty.medium:
            expect(kind, anyOf('add', 'subtract'));
            expect(a.abs(), inInclusiveRange(1, 20));
            expect(b.abs(), inInclusiveRange(1, 20));
            expect(a < 0 || b < 0, isTrue, reason: q.id);
            expect(_temperature(q), isFalse);
          case Difficulty.hard:
            expect(kind, anyOf('multiply', 'divide'));
            expect(a < 0 || b < 0, isTrue, reason: q.id);
            if (kind == 'multiply') {
              expect(a.abs(), inInclusiveRange(2, 12));
              expect(b.abs(), inInclusiveRange(2, 12));
            } else {
              expect(b.abs(), inInclusiveRange(2, 12));
              expect(r.abs(), inInclusiveRange(2, 12));
              expect(a % b, 0);
            }
        }
      },
    );

    test('about half of easy questions are temperature changes', () {
      final questions = sample(Topic.negativeNumbers, Difficulty.easy);
      final count = questions.where(_temperature).length;
      expect(count, inInclusiveRange(400, 600));
      final q = questions.firstWhere(_temperature);
      final (a, b) = operands(q);
      expect(
        q.prompt,
        'The temperature is ${_c(a)}. It '
        '${_kind(q) == 'add' ? 'rises' : 'falls'} by ${_c(b)}. '
        'What is the temperature now?',
      );
      expect(q.steps.last.explanation,
          'So the temperature is now ${_c(intAnswer(q))}.');
      expect(q.answer.matches(q.answer.display), isTrue);
      expect(q.answer.matches(_c(intAnswer(q)).replaceAll('°C', '')), isTrue);
    });

    test('every question uses negative numbers, even with negatives off', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.negativeNumbers, d, count: 300)) {
          final (a, b) = operands(q);
          expect(a < 0 || b < 0 || intAnswer(q) < 0, isTrue, reason: q.id);
        }
      }
    });

    test('negative choices are offered even with allowNegatives off (D78)', () {
      expect(generator.alwaysUsesNegatives, isTrue);
      expect(const AdditionGenerator().alwaysUsesNegatives, isFalse);
      for (final d in Difficulty.values) {
        final questions =
            sample(Topic.negativeNumbers, d, count: 200, distractorCount: 3);
        final withNegativeChoice = questions.where(
          (q) => q.distractors.any((x) => (x as IntegerAnswer).value < 0),
        );
        expect(withNegativeChoice.length, greaterThan(150), reason: d.name);
      }
    });

    test('worked steps', () {
      final easy = sample(Topic.negativeNumbers, Difficulty.easy)
          .firstWhere((q) => !_temperature(q) && _kind(q) == 'add');
      final (a, b) = operands(easy);
      expect(easy.steps.first.expression, isNull,
          reason: 'the closing step shows the equation');
      expect(
        easy.steps.first.explanation,
        'Start at ${_n(a)} and count on $b: '
        '${[for (var i = 1; i <= b; i++) _n(a + i)].join(', ')}.',
      );
      final minusNegative = sample(Topic.negativeNumbers, Difficulty.medium)
          .firstWhere((q) => _kind(q) == 'subtract' && operands(q).$2 < 0);
      final (_, y) = operands(minusNegative);
      expect(minusNegative.steps.first.explanation,
          'Subtracting ${_n(y)} is the same as adding ${-y}.');
      final plusNegative = sample(Topic.negativeNumbers, Difficulty.medium)
          .firstWhere((q) => _kind(q) == 'add' && operands(q).$2 < 0);
      expect(plusNegative.steps.first.explanation,
          startsWith('Adding ${_n(operands(plusNegative).$2)} is the same'));
      for (final q in sample(Topic.negativeNumbers, Difficulty.hard)) {
        final (a, b) = operands(q);
        expect(q.steps[1].explanation,
            contains((a < 0) == (b < 0) ? 'the same' : 'different'));
        expect(q.steps.first.explanation,
            contains(a < 0 && b < 0 ? 'minus signs' : 'minus sign first'));
      }
    });

    group('distractors (spec §9, D77)', () {
      test('−3 + 5: wrong way, zero counted twice or skipped', () {
        final c = candidates('add', -3, 5, IntegerAnswer(2));
        expect(c, hasLength(4));
        expect(c.take(2), ['−2', '−8']);
        // The answer is halfway between 1 and 3, so only one is offered.
        expect(c[2], anyOf('1', '3'));
        expect(c.last, '8');
        // Without crossing zero, off by one takes that place.
        expect(
          candidates('add', -9, 5, IntegerAnswer(-4))[2],
          anyOf('−3', '−5'),
        );
      });

      test('4 − (−6): subtracting a negative treated as subtracting', () {
        expect(
          candidates('subtract', 4, -6, IntegerAnswer(10)),
          containsAllInOrder(['−10', '−2']),
        );
      });

      test('−6 × −4: wrong sign rule; −6 × 4: added instead', () {
        expect(candidates('multiply', -6, -4, IntegerAnswer(24)).first, '−24');
        expect(
          candidates('multiply', -6, 4, IntegerAnswer(-24)),
          containsAllInOrder(['24', '−2']),
        );
      });

      test('−24 ÷ (−3): wrong sign rule, then a neighbouring fact', () {
        expect(
          candidates('divide', -24, -3, IntegerAnswer(8)),
          ['−8', '9', '−9', '−21'],
        );
      });

      test('temperature choices keep the unit', () {
        for (final q in sample(Topic.negativeNumbers, Difficulty.easy,
            count: 200, distractorCount: 3)) {
          for (final x in q.distractors) {
            expect((x as IntegerAnswer).unit, (q.answer as IntegerAnswer).unit);
          }
        }
      });
    });

    test('verify rejects a wrong answer', () {
      final q = sample(Topic.negativeNumbers, Difficulty.hard, count: 1).single;
      final wrong = Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: q.prompt,
        answer: IntegerAnswer(-intAnswer(q)),
        steps: q.steps,
        metadata: q.metadata,
      );
      expect(generator.verify(q), isTrue);
      expect(generator.verify(wrong), isFalse);
    });
  });

  test('withUnit writes °C without a space', () {
    expect(const EnglishMathsStrings().withUnit('−4', '°C'), '−4°C');
    expect(const EnglishMathsStrings().withUnit('5', 'kg'), '5 kg');
  });
}

String _n(int v) => const EnglishMathsStrings().formatInteger(v);

String _c(int v) => '${_n(v)}°C';
