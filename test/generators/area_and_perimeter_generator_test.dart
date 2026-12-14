@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

String _asks(Question q) => q.metadata['asks']! as String;

List<int> _sides(Question q) =>
    [for (final v in q.metadata['sides']! as List<Object>) v as int];

/// The most instructive mistake comes first; the rest come in a seeded
/// order.
Matcher _firstThenAnyOrder(String first, List<String> all) => allOf(
      predicate<List<String>>((c) => c.first == first, 'starts with $first'),
      unorderedEquals(all),
    );

void main() {
  final generator = AreaAndPerimeterGenerator();

  /// The displays of [generator]'s candidates for a question with this
  /// [metadata] and [answer], built on the id of a real question.
  List<String> candidates(Map<String, Object> metadata, Answer answer) {
    final real =
        sample(Topic.areaAndPerimeter, Difficulty.easy, count: 1).single;
    final q = Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: answer,
      steps: real.steps,
      metadata: metadata,
    );
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  Question rebuilt(Question q, Map<String, Object> metadata) => Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: q.prompt,
        answer: q.answer,
        steps: q.steps,
        metadata: metadata,
      );

  group('AreaAndPerimeterGenerator', () {
    sharedGeneratorTests(
      Topic.areaAndPerimeter,
      generator,
      negativesPossible: (d) => false,
      wordPrompt: (q) => true,
      check: (q, d, negatives) {
        final kind = _kind(q);
        final asks = _asks(q);
        final sides = _sides(q);
        final unit = q.metadata['unit']! as String;
        expect(unit, anyOf('cm', 'm'));
        expect(
          kind,
          switch (d) {
            Difficulty.easy => anyOf('rectangle', 'square'),
            Difficulty.medium =>
              anyOf('side_from_area', 'side_from_perimeter', 'triangle'),
            Difficulty.hard => anyOf('l_shape', 'parallelogram', 'trapezium'),
          },
          reason: q.id,
        );
        final answer = q.answer as IntegerAnswer;
        expect(answer.value, greaterThan(0), reason: q.id);
        expect(answer.unit, asks == 'area' ? '$unit²' : unit, reason: q.id);
        expect(sides.every((v) => v >= 2), isTrue, reason: q.id);
        switch (kind) {
          case 'rectangle':
            expect(sides[0], greaterThan(sides[1]), reason: q.id);
            expect(sides[0], lessThanOrEqualTo(12));
          case 'square':
            expect(sides[0], sides[1]);
          case 'l_shape':
            final [l, w, cl, cw] = sides;
            expect(l, greaterThan(w), reason: q.id);
            expect(cl, lessThanOrEqualTo(l - 2), reason: q.id);
            expect(cw, lessThanOrEqualTo(w - 2), reason: q.id);
          case 'parallelogram':
            expect(sides[1], greaterThan(sides[2]), reason: 'slant > height');
          case 'trapezium':
            expect(sides[0], lessThan(sides[1]), reason: q.id);
        }
      },
    );

    test('each kind and question appears at its difficulty', () {
      for (final (d, kinds) in [
        (
          Difficulty.easy,
          {
            'rectangle area',
            'rectangle perimeter',
            'square area',
            'square perimeter'
          }
        ),
        (
          Difficulty.medium,
          {
            'side_from_area length',
            'side_from_perimeter length',
            'triangle area'
          }
        ),
        (
          Difficulty.hard,
          {
            'l_shape area',
            'l_shape perimeter',
            'parallelogram area',
            'trapezium area'
          }
        ),
      ]) {
        final seen = {
          for (final q in sample(Topic.areaAndPerimeter, d, count: 200))
            '${_kind(q)} ${_asks(q)}',
        };
        expect(seen, kinds);
      }
    });

    test('lengths are in centimetres or, sometimes, metres', () {
      final units = [
        for (final q
            in sample(Topic.areaAndPerimeter, Difficulty.easy, count: 200))
          q.metadata['unit'],
      ];
      expect(units.where((u) => u == 'm').length, inInclusiveRange(20, 90));
      expect(units.toSet(), {'cm', 'm'});
    });

    test('worked steps for an L-shape area', () {
      final q = sample(Topic.areaAndPerimeter, Difficulty.hard)
          .firstWhere((q) => _kind(q) == 'l_shape' && _asks(q) == 'area');
      final [l, w, cl, cw] = _sides(q);
      expect(q.steps[0].expression, '$l × $w = ${l * w}');
      expect(q.steps[1].expression, '$cl × $cw = ${cl * cw}');
      expect(
          q.steps[2].expression, '${l * w} − ${cl * cw} = ${l * w - cl * cw}');
      expect(q.steps.last.explanation, 'So the area is ${q.answer.display}.');
    });

    test('square areas are worked as side × side', () {
      final q = sample(Topic.areaAndPerimeter, Difficulty.easy, count: 200)
          .firstWhere((q) => _kind(q) == 'square' && _asks(q) == 'area');
      expect(q.steps.first.explanation, contains('side × side'));
      final r = sample(Topic.areaAndPerimeter, Difficulty.easy, count: 200)
          .firstWhere((q) => _kind(q) == 'rectangle' && _asks(q) == 'area');
      expect(r.steps.first.explanation, contains('length × its width'));
    });

    test('worked steps for a missing side from the perimeter', () {
      final q = sample(Topic.areaAndPerimeter, Difficulty.medium)
          .firstWhere((q) => _kind(q) == 'side_from_perimeter');
      final [l, w] = _sides(q);
      expect(q.steps[0].expression, '${2 * (l + w)} ÷ 2 = ${l + w}');
      expect(q.steps[1].expression, '${l + w} − $w = $l');
      expect(q.steps.last.explanation,
          'So the rectangle is ${q.answer.display} long.');
    });

    test('prompts', () {
      const en = EnglishMathsStrings();
      expect(en.promptRectangle('7 cm', '4 cm', area: true),
          'A rectangle is 7 cm long and 4 cm wide. What is its area?');
      expect(en.promptRectangle('5 m', null, area: false),
          'A square has sides of 5 m. What is its perimeter?');
      expect(en.promptMissingSide('24 cm²', '4 cm', fromArea: true),
          'A rectangle has an area of 24 cm² and is 4 cm wide. How long is it?');
      expect(en.promptMissingSide('20 cm', '4 cm', fromArea: false),
          startsWith('A rectangle has a perimeter of 20 cm'));
      expect(en.promptLShape('10 cm', '8 cm', '4 cm', '3 cm', area: false),
          contains('What is the perimeter of the shape that is left?'));
      expect(
          en.promptLShape('10 cm', '8 cm', '4 cm', '3 cm', area: true),
          contains(
              'a corner cut out, 4 cm along its length and 3 cm along its width'));
      expect(en.withUnit('28', 'cm²'), '28 cm²');
    });

    test('typed answers accept the unit in several forms', () {
      final area = IntegerAnswer(28, unit: 'cm²');
      for (final typed in [
        '28',
        '28 cm²',
        '28cm²',
        '28 cm2',
        '28 cm^2',
        '28 sq cm',
        '28 sq. cm',
        '28 square cm',
        '28 square centimetres',
        '28 Square Centimeters',
        '28 square centimetre',
        '28 sq.cm',
        '28 sqcm',
        '28 cm sq',
        '28 cm ^2',
      ]) {
        expect(area.matches(typed), isTrue, reason: typed);
      }
      for (final typed in ['28 m²', '28 cm', '28 m', '27 cm²', '28 kg']) {
        expect(area.matches(typed), isFalse, reason: typed);
      }
      final length = IntegerAnswer(6, unit: 'm');
      for (final typed in [
        '6',
        '6 m',
        '6m',
        '6 metres',
        '6 meters',
        '6 metre',
        '6 meter'
      ]) {
        expect(length.matches(typed), isTrue, reason: typed);
      }
      for (final typed in ['6 cm', '6 m²', '6 mm']) {
        expect(length.matches(typed), isFalse, reason: typed);
      }
      expect(IntegerAnswer(4, unit: 'm²').matches('4 sq m'), isTrue);
      expect(IntegerAnswer(4, unit: 'cm').matches('4 centimetres'), isTrue);
      expect(IntegerAnswer(4, unit: 'cm').matches('4 cms'), isTrue);
      expect(IntegerAnswer(4, unit: 'cm').matches('4 centimetre'), isTrue);
      expect(IntegerAnswer(4, unit: 'm').matches('4 centimetre'), isFalse);
    });

    test('the same shape in another unit is a repeat', () {
      final q = sample(Topic.areaAndPerimeter, Difficulty.easy).first;
      final other = rebuilt(q, {
        ...q.metadata,
        'unit': q.metadata['unit'] == 'cm' ? 'm' : 'cm',
      });
      expect(generator.dedupeKey(other), generator.dedupeKey(q));
    });

    test('verify rejects a wrong answer or an unknown kind', () {
      final q = sample(Topic.areaAndPerimeter, Difficulty.hard).first;
      expect(generator.verify(q), isTrue);
      final wrong = Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: q.prompt,
        answer: IntegerAnswer((q.answer as IntegerAnswer).value + 1,
            unit: (q.answer as IntegerAnswer).unit),
        steps: q.steps,
        metadata: q.metadata,
      );
      expect(generator.verify(wrong), isFalse);
      expect(generator.verify(rebuilt(q, {...q.metadata, 'kind': 'circle'})),
          isFalse);
    });

    test('distractors: rectangle area and perimeter', () {
      Map<String, Object> rect(String asks) => {
            'kind': 'rectangle',
            'asks': asks,
            'unit': 'cm',
            'sides': [7, 4],
          };
      expect(
        candidates(rect('area'), IntegerAnswer(28, unit: 'cm²')),
        _firstThenAnyOrder(
            '22 cm²', ['22 cm²', '11 cm²', '56 cm²', '49 cm²', '16 cm²']),
      );
      expect(
        candidates(rect('perimeter'), IntegerAnswer(22, unit: 'cm')),
        _firstThenAnyOrder(
            '28 cm', ['28 cm', '11 cm', '18 cm', '28 cm', '16 cm']),
      );
    });

    test('distractors: missing side', () {
      // Perimeter 20 cm, 4 cm wide → 6 cm.
      expect(
        candidates({
          'kind': 'side_from_perimeter',
          'asks': 'length',
          'unit': 'cm',
          'sides': [6, 4],
        }, IntegerAnswer(6, unit: 'cm')),
        _firstThenAnyOrder(
            '16 cm', ['16 cm', '10 cm', '12 cm', '5 cm', '2 cm', '5 cm']),
      );
      // Area 24 cm², 4 cm wide → 6 cm.
      expect(
        candidates({
          'kind': 'side_from_area',
          'asks': 'length',
          'unit': 'cm',
          'sides': [6, 4],
        }, IntegerAnswer(6, unit: 'cm')),
        _firstThenAnyOrder(
            '20 cm', ['20 cm', '12 cm', '96 cm', '8 cm', '3 cm', '2 cm']),
      );
    });

    test('distractors: triangle, trapezium and parallelogram', () {
      expect(
        candidates({
          'kind': 'triangle',
          'asks': 'area',
          'unit': 'cm',
          'sides': [6, 4],
        }, IntegerAnswer(12, unit: 'cm²')),
        _firstThenAnyOrder('24 cm²', ['24 cm²', '10 cm²', '48 cm²', '6 cm²']),
      );
      expect(
        candidates({
          'kind': 'trapezium',
          'asks': 'area',
          'unit': 'm',
          'sides': [3, 5, 4],
        }, IntegerAnswer(16, unit: 'm²')),
        _firstThenAnyOrder(
            '32 m²', ['32 m²', '20 m²', '30 m²', '12 m²', '4 m²']),
      );
      expect(
        candidates({
          'kind': 'parallelogram',
          'asks': 'area',
          'unit': 'cm',
          'sides': [8, 6, 5],
        }, IntegerAnswer(40, unit: 'cm²')),
        _firstThenAnyOrder(
            '48 cm²', ['48 cm²', '20 cm²', '28 cm²', '14 cm²', '30 cm²']),
      );
    });

    test('distractors: L-shapes', () {
      // 10 by 8 with a 4 by 3 corner cut out.
      Map<String, Object> l(String asks) => {
            'kind': 'l_shape',
            'asks': asks,
            'unit': 'cm',
            'sides': [10, 8, 4, 3],
          };
      expect(
        candidates(l('area'), IntegerAnswer(68, unit: 'cm²')),
        _firstThenAnyOrder(
            '92 cm²', ['92 cm²', '80 cm²', '50 cm²', '48 cm²', '36 cm²']),
      );
      expect(
        candidates(l('perimeter'), IntegerAnswer(36, unit: 'cm')),
        _firstThenAnyOrder('29 cm', ['29 cm', '68 cm', '50 cm', '22 cm']),
      );
    });
  });
}
