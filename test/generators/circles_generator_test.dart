@Tags(['cross-platform'])
library;

import 'dart:math' as math;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

String _asks(Question q) => q.metadata['asks']! as String;

void main() {
  final generator = CirclesGenerator();

  /// A question of this [kind] built on the id of a real question.
  Question made(
    String kind,
    String asks,
    String given,
    int value, {
    String unit = 'cm',
    Answer? answer,
  }) {
    final real = sample(Topic.circles, Difficulty.easy, count: 1).single;
    return Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: answer ?? IntegerAnswer(1, unit: unit),
      steps: real.steps,
      metadata: {
        'kind': kind,
        'asks': asks,
        'given': given,
        'value': value,
        'unit': unit,
      },
    );
  }

  /// The displays of [generator]'s candidates for this question.
  List<String> candidates(
    String kind,
    String asks,
    String given,
    int value,
  ) {
    final q = made(kind, asks, given, value);
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  group('CirclesGenerator', () {
    sharedGeneratorTests(
      Topic.circles,
      generator,
      negativesPossible: (d) => false,
      wordPrompt: (q) => true,
      check: (q, d, negatives) {
        final kind = _kind(q);
        final asks = _asks(q);
        final unit = q.metadata['unit']! as String;
        final value = q.metadata['value']! as int;
        expect(unit, anyOf('cm', 'm'));
        expect(
          kind,
          switch (d) {
            Difficulty.easy => 'radius_diameter',
            Difficulty.medium => 'circumference',
            Difficulty.hard =>
              anyOf('area', 'from_circumference', 'semicircle'),
          },
          reason: q.id,
        );
        expect(value, greaterThanOrEqualTo(2), reason: q.id);
        expect(value, lessThanOrEqualTo(100), reason: q.id);
        final answerUnit = asks == 'area' ? '$unit²' : unit;
        switch (q.answer) {
          case IntegerAnswer(:final value, :final unit):
            expect(kind, 'radius_diameter', reason: q.id);
            expect(value, greaterThan(0), reason: q.id);
            expect(unit, answerUnit, reason: q.id);
          case DecimalAnswer(
              :final scaledValue,
              :final decimalPlaces,
              :final unit
            ):
            expect(kind, isNot('radius_diameter'), reason: q.id);
            expect(decimalPlaces, 1, reason: q.id);
            expect(scaledValue, greaterThan(0), reason: q.id);
            expect(unit, answerUnit, reason: q.id);
            expect(q.prompt, contains('1 decimal place'), reason: q.id);
          default:
            fail('unexpected answer type for ${q.id}');
        }
      },
    );

    test('each kind and question appears at its difficulty', () {
      for (final (d, kinds) in [
        (
          Difficulty.easy,
          {'radius_diameter diameter', 'radius_diameter radius'}
        ),
        (Difficulty.medium, {'circumference circumference'}),
        (
          Difficulty.hard,
          {
            'area area',
            'from_circumference diameter',
            'from_circumference radius',
            'semicircle area',
            'semicircle perimeter',
          }
        ),
      ]) {
        final seen = {
          for (final q in sample(Topic.circles, d, count: 200))
            '${_kind(q)} ${_asks(q)}',
        };
        expect(seen, kinds);
      }
    });

    test('given the radius and given the diameter both appear', () {
      for (final d in [Difficulty.easy, Difficulty.medium]) {
        final given = {
          for (final q in sample(Topic.circles, d, count: 100))
            q.metadata['given'],
        };
        expect(given, {'radius', 'diameter'});
      }
    });

    test('lengths are in centimetres or, sometimes, metres', () {
      final units = [
        for (final q in sample(Topic.circles, Difficulty.medium, count: 200))
          q.metadata['unit'],
      ];
      expect(units.where((u) => u == 'm').length, inInclusiveRange(20, 90));
      expect(units.toSet(), {'cm', 'm'});
    });

    test('integer π agrees with a double π (checked in the test only)', () {
      // The generator never uses doubles; this test checks it against
      // them for every value it can be asked about.
      int tenths(double v) => (v * 10).round();
      for (var n = 1; n <= 400; n++) {
        expect(
          CirclesGenerator.roundTenths(CirclesGenerator.exact(n, 1)),
          tenths(n * math.pi),
          reason: 'π × $n',
        );
        expect(
          CirclesGenerator.roundTenths(CirclesGenerator.exact(n, 2)),
          tenths(n * math.pi / 2),
          reason: 'π × $n ÷ 2',
        );
        expect(
          CirclesGenerator.roundTenths(
            CirclesGenerator.exact(n, 1, piPower: -1),
          ),
          tenths(n / math.pi),
          reason: '$n ÷ π',
        );
        expect(
          CirclesGenerator.roundTenths(
            CirclesGenerator.exact(n, 2, piPower: -1),
          ),
          tenths(n / math.pi / 2),
          reason: '$n ÷ 2π',
        );
        expect(
          CirclesGenerator.roundTenths(
            CirclesGenerator.exact(n, 4, piPower: 2),
          ),
          tenths(n * math.pi * math.pi / 4),
          reason: 'π² × $n ÷ 4',
        );
        expect(
          CirclesGenerator.cutTenths(CirclesGenerator.exact(n, 1)),
          (n * math.pi * 10).floor(),
        );
        expect(
          CirclesGenerator.wholeTenths(CirclesGenerator.exact(n, 1)),
          (n * math.pi).round() * 10,
        );
      }
    });

    test('known answers', () {
      String answer(String kind, String asks, String given, int value) {
        final d = kind == 'radius_diameter'
            ? Difficulty.easy
            : kind == 'circumference'
                ? Difficulty.medium
                : Difficulty.hard;
        final q = [
          for (var seed = 1; seed <= 40; seed++)
            ...sample(Topic.circles, d, count: 100, seed: seed),
        ].firstWhere(
          (q) =>
              _kind(q) == kind &&
              _asks(q) == asks &&
              q.metadata['given'] == given &&
              q.metadata['value'] == value &&
              q.metadata['unit'] == 'cm',
        );
        return q.answer.display;
      }

      expect(answer('radius_diameter', 'diameter', 'radius', 7), '14 cm');
      expect(
          answer('circumference', 'circumference', 'diameter', 10), '31.4 cm');
      expect(answer('circumference', 'circumference', 'radius', 5), '31.4 cm');
      expect(answer('area', 'area', 'radius', 5), '78.5 cm²');
      expect(answer('area', 'area', 'diameter', 10), '78.5 cm²');
      expect(
        answer('from_circumference', 'diameter', 'circumference', 50),
        '15.9 cm',
      );
      expect(answer('semicircle', 'area', 'diameter', 10), '39.3 cm²');
      expect(answer('semicircle', 'perimeter', 'diameter', 10), '25.7 cm');
    });

    test('an answer that rounds to a whole number keeps its .0', () {
      final q = sample(Topic.circles, Difficulty.medium, count: 300).firstWhere(
        (q) =>
            q.metadata['given'] == 'diameter' &&
            q.metadata['value'] == 21 &&
            q.metadata['unit'] == 'cm',
      );
      expect(q.answer.display, '66.0 cm');
      expect(q.answer.matches('66'), isTrue);
      expect(q.answer.matches('66.0 cm'), isTrue);
    });

    test('every question that uses π gives its value in a step', () {
      for (final d in [Difficulty.medium, Difficulty.hard]) {
        for (final q in sample(Topic.circles, d, count: 300)) {
          expect(
            q.steps.where((s) => s.explanation.contains('3.14159…')),
            hasLength(1),
            reason: q.prompt,
          );
        }
      }
    });

    test('worked steps for a circumference from the radius', () {
      final q = sample(Topic.circles, Difficulty.medium, count: 300).firstWhere(
        (q) => q.metadata['given'] == 'radius' && q.metadata['value'] == 3,
      );
      final unit = q.metadata['unit']! as String;
      expect([
        for (final s in q.steps) s.explanation
      ], [
        'The circumference is π × the diameter.',
        'The diameter is twice the radius.',
        'Multiply by π, which is 3.14159… (use the π button on a '
            'calculator).',
        'Round to 1 decimal place: look at the second decimal place, and '
            'round up if it is 5 or more.',
        'So the circumference is 18.8 $unit.',
      ]);
      expect([
        for (final s in q.steps) s.expression
      ], [
        null,
        '3 × 2 = 6',
        'π × 6 = 18.849…',
        '18.849… ≈ 18.8',
        null,
      ]);
    });

    test('worked steps for a radius from the circumference', () {
      final q = [
        for (var seed = 1; seed <= 40; seed++)
          ...sample(Topic.circles, Difficulty.hard, count: 100, seed: seed),
      ].firstWhere(
        (q) =>
            _kind(q) == 'from_circumference' &&
            _asks(q) == 'radius' &&
            q.metadata['value'] == 50,
      );
      final unit = q.metadata['unit']! as String;
      expect([
        for (final s in q.steps) s.explanation
      ], [
        'The circumference is π × the diameter, so the diameter is the '
            'circumference ÷ π (π is 3.14159…).',
        'The radius is half the diameter.',
        'Round to 1 decimal place: look at the second decimal place, and '
            'round up if it is 5 or more.',
        'So the radius is 8.0 $unit.',
      ]);
      expect([for (final s in q.steps) s.expression].take(3), [
        '50 ÷ π = 15.915…',
        '15.915… ÷ 2 = 7.957…',
        '7.957… ≈ 8.0',
      ]);
    });

    test('worked steps for a semicircle perimeter', () {
      final q = sample(Topic.circles, Difficulty.hard, count: 300).firstWhere(
        (q) =>
            _kind(q) == 'semicircle' &&
            _asks(q) == 'perimeter' &&
            q.metadata['value'] == 10,
      );
      expect([for (final s in q.steps) s.expression].take(2), [
        'π × 10 ÷ 2 = 15.707…',
        '15.707… + 10 = 25.707…',
      ]);
    });

    test('steps with π have LaTeX', () {
      final q = sample(Topic.circles, Difficulty.medium, count: 300).firstWhere(
        (q) => q.metadata['given'] == 'diameter' && q.metadata['value'] == 10,
      );
      final withLatex = MathsGenerator(
        config: GeneratorConfig(seed: 2026, includeLatex: true),
      ).fromId(q.id);
      expect([
        for (final s in withLatex.steps) s.latex
      ], [
        null,
        r'\pi \times 10 = 31.415\ldots',
        r'31.415\ldots \approx 31.4',
        null,
      ]);
    });

    test(
        'hard questions are about a third each of area, from the '
        'circumference and semicircles', () {
      final kinds = <String, int>{};
      for (final q in sample(Topic.circles, Difficulty.hard, count: 600)) {
        kinds[_kind(q)] = (kinds[_kind(q)] ?? 0) + 1;
      }
      for (final kind in ['area', 'from_circumference', 'semicircle']) {
        expect(kinds[kind], inInclusiveRange(150, 250), reason: kind);
      }
    });

    test('prompts', () {
      const s = EnglishMathsStrings();
      expect(
        s.promptRadiusOrDiameter('7 cm', givenRadius: true),
        'A circle has a radius of 7 cm. What is its diameter?',
      );
      expect(
        s.promptCircleArea('10 cm', givenRadius: false),
        'A circle has a diameter of 10 cm. What is its area? Give your '
        'answer to 1 decimal place.',
      );
      expect(
        s.promptFromCircumference('50 cm', askRadius: true),
        'A circle has a circumference of 50 cm. What is its radius? Give '
        'your answer to 1 decimal place.',
      );
      expect(
        s.promptSemicircle('10 m', area: false),
        'A semicircle has a diameter of 10 m. What is its perimeter? Give '
        'your answer to 1 decimal place.',
      );
    });

    test('typed answers must be exact to 1 decimal place', () {
      final a = DecimalAnswer(785, 1, unit: 'cm²');
      for (final ok in [
        '78.5',
        '78.50',
        '78.5 cm²',
        '78.5 cm2',
        '78.5 sq cm'
      ]) {
        expect(a.matches(ok), isTrue, reason: ok);
      }
      for (final bad in ['78.54', '78', '79', '78.6']) {
        expect(a.matches(bad), isFalse, reason: bad);
      }
    });

    test('the same circle in another unit is a repeat', () {
      expect(
        generator.dedupeKey(made('area', 'area', 'radius', 5, unit: 'm')),
        generator.dedupeKey(made('area', 'area', 'radius', 5)),
      );
      expect(
        generator.dedupeKey(made('area', 'area', 'diameter', 5)),
        isNot(generator.dedupeKey(made('area', 'area', 'radius', 5))),
      );
    });

    test('verify accepts every question and rejects wrong ones', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.circles, d, count: 100)) {
          expect(generator.verify(q), isTrue, reason: q.id);
        }
      }
      expect(
        generator.verify(
          made('area', 'area', 'radius', 5,
              answer: DecimalAnswer(786, 1, unit: 'cm²')),
        ),
        isFalse,
      );
      expect(
        generator.verify(
          made('area', 'area', 'radius', 5,
              answer: DecimalAnswer(785, 1, unit: 'cm²')),
        ),
        isTrue,
      );
      expect(
        generator.verify(
          made('radius_diameter', 'radius', 'diameter', 7,
              answer: IntegerAnswer(3, unit: 'cm')),
        ),
        isFalse,
      );
      expect(
        generator.verify(
          made('cylinder', 'area', 'radius', 5,
              answer: DecimalAnswer(785, 1, unit: 'cm²')),
        ),
        isFalse,
      );
    });

    test('distractors: radius and diameter', () {
      expect(
        candidates('radius_diameter', 'diameter', 'radius', 6),
        ['3 cm', '6 cm'],
      );
      expect(
        candidates('radius_diameter', 'diameter', 'radius', 7),
        ['7 cm'],
      );
      expect(
        candidates('radius_diameter', 'radius', 'diameter', 6),
        ['12 cm', '6 cm'],
      );
    });

    test('distractors: circumference', () {
      expect(
        candidates('circumference', 'circumference', 'diameter', 10),
        ['62.8 cm', '78.5 cm', '31.4 cm', '31.0 cm', '30.0 cm'],
      );
      expect(
        candidates('circumference', 'circumference', 'radius', 3),
        ['9.4 cm', '28.3 cm', '18.8 cm', '19.0 cm', '18.0 cm'],
      );
    });

    test('distractors: area', () {
      expect(
        candidates('area', 'area', 'radius', 5),
        [
          '19.6 cm²',
          '31.4 cm²',
          '246.7 cm²',
          '78.5 cm²',
          '79.0 cm²',
          '75.0 cm²'
        ],
      );
      expect(
        candidates('area', 'area', 'diameter', 10).first,
        '314.2 cm²',
      );
    });

    test('distractors: from the circumference', () {
      expect(
        candidates('from_circumference', 'diameter', 'circumference', 50),
        ['8.0 cm', '157.1 cm', '15.9 cm', '16.0 cm', '16.7 cm'],
      );
      expect(
        candidates('from_circumference', 'radius', 'circumference', 50),
        ['15.9 cm', '157.1 cm', '7.9 cm', '8.0 cm', '8.3 cm'],
      );
    });

    test('distractors: semicircles', () {
      expect(
        candidates('semicircle', 'area', 'diameter', 10),
        ['78.5 cm²', '157.1 cm²', '39.2 cm²', '39.0 cm²', '37.5 cm²'],
      );
      expect(
        candidates('semicircle', 'perimeter', 'diameter', 10),
        ['15.7 cm', '41.4 cm', '31.4 cm', '25.7 cm', '26.0 cm', '25.0 cm'],
      );
    });
  });
}
