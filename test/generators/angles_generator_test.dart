@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

String _detail(Question q) => q.metadata['detail']! as String;

List<int> _angles(Question q) =>
    [for (final v in q.metadata['angles']! as List<Object>) v as int];

/// Every mistake is offered, among nearby angles.
Matcher _offers(List<String> mistakes) => containsAll(mistakes);

void main() {
  final generator = AnglesGenerator();

  /// The displays of [generator]'s candidates for a question with this
  /// [metadata] and [answer], built on the id of a real question.
  List<String> candidates(Map<String, Object> metadata, int answer) {
    final real = sample(Topic.angles, Difficulty.easy, count: 1).single;
    final q = Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: IntegerAnswer(answer, unit: '°'),
      steps: real.steps,
      metadata: metadata,
    );
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [
      for (final c in generator.distractorCandidates(q, ctx)) c.display,
    ];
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

  group('AnglesGenerator', () {
    sharedGeneratorTests(
      Topic.angles,
      generator,
      negativesPossible: (d) => false,
      wordPrompt: (q) => true,
      check: (q, d, negatives) {
        final kind = _kind(q);
        final detail = _detail(q);
        final angles = _angles(q);
        final answer = q.answer as IntegerAnswer;
        expect(answer.unit, '°');
        expect(answer.value, greaterThan(0), reason: q.id);
        expect(
          kind,
          switch (d) {
            Difficulty.easy => 'missing',
            Difficulty.medium =>
              anyOf('triangle', 'quadrilateral', 'isosceles', 'crossing'),
            Difficulty.hard => anyOf('parallel', 'polygon'),
          },
          reason: q.id,
        );
        switch (kind) {
          case 'missing':
            expect(angles.every((a) => a % 5 == 0), isTrue, reason: q.id);
            expect(answer.value % 5, 0, reason: q.id);
            expect(
                answer.value, greaterThanOrEqualTo(detail == 'right' ? 5 : 10));
            expect(
                angles.length,
                switch (detail) {
                  'right' => 1,
                  'line' => anyOf(1, 2),
                  _ => anyOf(2, 3),
                });
          case 'triangle' || 'quadrilateral':
            expect(answer.value, greaterThanOrEqualTo(10), reason: q.id);
          case 'crossing' || 'parallel':
            expect(angles.single, isNot(90), reason: q.id);
          case 'polygon':
            final n = q.metadata['sides']! as int;
            if (detail != 'sum') {
              expect(AnglesGenerator.regularPolygonSides, contains(n));
            }
        }
      },
    );

    test('each kind appears at its difficulty', () {
      for (final (d, kinds) in [
        (Difficulty.easy, {'missing line', 'missing point', 'missing right'}),
        (
          Difficulty.medium,
          {
            'triangle ',
            'quadrilateral ',
            'isosceles apex',
            'isosceles base',
            'crossing opposite',
            'crossing adjacent',
          }
        ),
        (
          Difficulty.hard,
          {
            'parallel alternate',
            'parallel corresponding',
            'parallel co_interior',
            'polygon exterior',
            'polygon interior',
            'polygon sum',
          }
        ),
      ]) {
        expect(
          {
            for (final q in sample(Topic.angles, d, count: 300))
              '${_kind(q)} ${_detail(q)}',
          },
          kinds,
        );
      }
    });

    test('worked steps for a missing angle around a point', () {
      final q = sample(Topic.angles, Difficulty.easy)
          .firstWhere((q) => _detail(q) == 'point' && _angles(q).length == 3);
      final known = _angles(q);
      final sum = known.reduce((a, b) => a + b);
      expect(q.steps[0].explanation, 'Angles around a point add up to 360°.');
      expect(q.steps[1].expression, '${known.join(' + ')} = $sum');
      expect(q.steps[2].expression, '360 − $sum = ${360 - sum}');
      expect(q.steps.last.explanation, 'So the angle is ${q.answer.display}.');
    });

    test('worked steps for an isosceles triangle', () {
      final q = sample(Topic.angles, Difficulty.medium)
          .firstWhere((q) => _detail(q) == 'apex');
      final apex = _angles(q).single;
      expect(q.steps[0].expression, '180 − $apex = ${180 - apex}');
      expect(q.steps[1].expression, '${180 - apex} ÷ 2 = ${(180 - apex) ~/ 2}');
      expect(q.steps.last.explanation,
          'So each of the other two angles is ${q.answer.display}.');
    });

    test('worked steps for a regular polygon', () {
      final q = sample(Topic.angles, Difficulty.hard, count: 200)
          .firstWhere((q) => _detail(q) == 'interior');
      final n = q.metadata['sides']! as int;
      expect(q.steps[0].expression, '360 ÷ $n = ${360 ~/ n}');
      expect(q.steps[1].expression, '180 − ${360 ~/ n} = ${180 - 360 ~/ n}');
    });

    test('prompts and names', () {
      const en = EnglishMathsStrings();
      expect(
          en.promptMissingAngle('line', ['70°']),
          'Two angles make a straight line. One of them is 70°. What is the '
          'other angle?');
      expect(
          en.promptMissingAngle('point', ['75°', '105°', '155°']),
          contains('Four angles meet at a point. Three of them are 75°, 105° '
              'and 155°.'));
      expect(en.promptMissingAngle('right', ['30°']),
          startsWith('A right angle is split into two angles.'));
      expect(en.promptParallelLines('65°', 'co_interior'),
          endsWith('What is its co-interior angle?'));
      expect(en.promptCrossingLines('65°', opposite: true),
          endsWith('What is the angle vertically opposite it?'));
      expect(en.promptIsoscelesAngle('70°', apex: false),
          contains('the two equal angles are 70° each'));
      expect(en.regularPolygon(3), 'an equilateral triangle');
      expect(en.regularPolygon(4), 'a square');
      expect(en.regularPolygon(8), 'a regular octagon');
      expect(en.regularPolygon(11), 'a regular 11-sided shape');
      expect(en.polygon(4), 'a quadrilateral');
      expect(en.polygon(8), 'an octagon');
      expect(en.polygon(11), 'an 11-sided shape');
      expect(
          en.stepPolygonTriangles(3, 1), startsWith('A triangle is a single'));
      expect(en.stepPolygonTriangles(12, 10),
          startsWith('A shape with 12 sides splits into 10 triangles'));
      expect(en.stepParallelRule('alternate'), 'Alternate angles are equal.');
      expect(en.stepParallelRule('corresponding'),
          'Corresponding angles are equal.');
      expect(en.stepAngleFact('right', '90°'), 'A right angle is 90°.');
      expect(en.withUnit('35', '°'), '35°');
    });

    test('typed answers accept degrees in several forms', () {
      final a = IntegerAnswer(35, unit: '°');
      for (final typed in [
        '35',
        '35°',
        '35 °',
        '35º',
        '35˚',
        '35 degrees',
        '35 Degrees',
        '35 degree',
        '35 deg',
        '35 degs'
      ]) {
        expect(a.matches(typed), isTrue, reason: typed);
      }
      for (final typed in ['35°C', '35 cm', '36°', '35 radians']) {
        expect(a.matches(typed), isFalse, reason: typed);
      }
      expect(IntegerAnswer(1800, unit: '°').matches('1,800°'), isTrue);
      expect(IntegerAnswer(1800, unit: '°').matches('1800'), isTrue);
    });

    test('the same angles in another order are a repeat', () {
      final q = sample(Topic.angles, Difficulty.medium)
          .firstWhere((q) => _kind(q) == 'triangle');
      final swapped = rebuilt(q, {
        ...q.metadata,
        'angles': _angles(q).reversed.toList(),
      });
      expect(generator.dedupeKey(swapped), generator.dedupeKey(q));
    });

    test('verify rejects answers that would not be whole', () {
      final q = sample(Topic.angles, Difficulty.medium)
          .firstWhere((q) => _detail(q) == 'apex');
      final odd = Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: q.prompt,
        answer: IntegerAnswer(69, unit: '°'),
        steps: q.steps,
        metadata: {
          ...q.metadata,
          'angles': [41]
        },
      );
      expect(generator.verify(odd), isFalse);
      final h = sample(Topic.angles, Difficulty.hard, count: 200)
          .firstWhere((q) => _detail(q) == 'exterior');
      for (final (sides, answer) in [(7, 51), (2, 180)]) {
        final bad = Question(
          id: h.id,
          topicId: h.topicId,
          difficulty: h.difficulty,
          prompt: h.prompt,
          answer: IntegerAnswer(answer, unit: '°'),
          steps: h.steps,
          metadata: {...h.metadata, 'sides': sides},
        );
        expect(generator.verify(bad), isFalse, reason: '$sides sides');
      }
    });

    test('verify rejects a wrong answer or an unknown kind', () {
      for (final q in sample(Topic.angles, Difficulty.hard, count: 30)) {
        expect(generator.verify(q), isTrue);
        final wrong = Question(
          id: q.id,
          topicId: q.topicId,
          difficulty: q.difficulty,
          prompt: q.prompt,
          answer:
              IntegerAnswer((q.answer as IntegerAnswer).value + 1, unit: '°'),
          steps: q.steps,
          metadata: q.metadata,
        );
        expect(generator.verify(wrong), isFalse);
      }
      final q = sample(Topic.angles, Difficulty.easy).first;
      expect(generator.verify(rebuilt(q, {...q.metadata, 'kind': 'circle'})),
          isFalse);
    });

    test('arrange lists mistakes first, then nearby angles on both sides', () {
      for (var seed = 0; seed < 60; seed++) {
        final order =
            AnglesGenerator.arrange([290, 20, 300], 110, SeededRandom(seed));
        expect(order.every((v) => v > 0 && v != 110), isTrue);
        expect(order.first, 290, reason: 'the most instructive mistake');
        expect(order.take(3), containsAll([290, 20, 300]));
        expect(order.toSet(), hasLength(order.length));
        // Nearby angles keep the answer's last digit, and the first ones on
        // each side never mirror each other.
        final nearby = order.skip(3).take(6).toList();
        for (final v in nearby) {
          expect(v % 10, 0, reason: '$v');
          expect(nearby, isNot(contains(220 - v)), reason: '$v');
        }
        expect(nearby.any((v) => v < 110), isTrue);
        expect(nearby.any((v) => v > 110), isTrue);
      }
      expect(AnglesGenerator.arrange([90, -5, 10], 10, SeededRandom(1)),
          isNot(anyOf(contains(-5), contains(10))));
    });

    test('arrange keeps nearby angles below the limit, with enough choices',
        () {
      for (var seed = 0; seed < 30; seed++) {
        final order = AnglesGenerator.arrange(
            [120, 300], 30, SeededRandom(seed),
            limit: 90);
        final nearby = order.where((v) => v != 120 && v != 300);
        expect(nearby.every((v) => v < 90 && v % 5 == 0), isTrue);
        expect(
            order.length, greaterThanOrEqualTo(GeneratorConfig.maxDistractors));
      }
      final sums =
          AnglesGenerator.arrange([900], 720, SeededRandom(2), step: 180);
      expect(sums.take(6).every((v) => v % 90 == 0), isTrue);
    });

    test('with one wrong answer, it is below the answer about half the time',
        () {
      var below = 0, total = 0;
      for (final d in Difficulty.values) {
        for (final q
            in sample(Topic.angles, d, count: 400, distractorCount: 1)) {
          total++;
          final x = (q.distractors.single as IntegerAnswer).value;
          if (x < (q.answer as IntegerAnswer).value) below++;
        }
      }
      expect(below / total, inInclusiveRange(0.35, 0.65),
          reason: '$below/$total');
    });

    test('choices: spread of the answer and share of mistakes (D83, D86)', () {
      final places = [0, 0, 0, 0];
      var wrong = 0, mistaken = 0;
      for (final d in Difficulty.values) {
        for (final q
            in sample(Topic.angles, d, count: 400, distractorCount: 3)) {
          final value = (q.answer as IntegerAnswer).value;
          final sorted = [
            for (final c in q.choices) (c as IntegerAnswer).value,
          ]..sort();
          places[sorted.indexOf(value)]++;
          final mistakes = generator.mistakes(q).toSet();
          for (final x in q.distractors) {
            wrong++;
            if (mistakes.contains((x as IntegerAnswer).value)) mistaken++;
            if (d == Difficulty.easy) expect(x.value % 5, 0, reason: q.id);
            if (q.metadata['detail'] == 'right') {
              expect(x.value < 90 || mistakes.contains(x.value), isTrue,
                  reason: q.id);
            }
          }
        }
      }
      final total = places.reduce((a, b) => a + b);
      for (final p in places) {
        expect(p / total, inInclusiveRange(0.18, 0.32), reason: '$places');
      }
      // About 57% measured: most angle mistakes are above the answer, so
      // the choices below it are mostly nearby angles.
      expect(mistaken / wrong, greaterThan(0.5), reason: '$mistaken/$wrong');
    });

    test('distractors: missing angles', () {
      expect(
        candidates({
          'kind': 'missing',
          'detail': 'line',
          'angles': [70]
        }, 110),
        _offers(['290°', '20°']),
      );
      expect(
        candidates({
          'kind': 'missing',
          'detail': 'line',
          'angles': [10, 50]
        }, 120),
        _offers(['300°', '30°', '170°', '130°']),
      );
      expect(
        candidates({
          'kind': 'missing',
          'detail': 'point',
          'angles': [160, 95],
        }, 105),
        // 180° − 255° is negative, so it is left out.
        allOf(_offers(['200°', '265°']), isNot(contains('-75°'))),
      );
      expect(
        candidates({
          'kind': 'missing',
          'detail': 'right',
          'angles': [30]
        }, 60),
        _offers(['150°', '330°']),
      );
    });

    test('distractors: triangles, quadrilaterals and isosceles', () {
      expect(
        candidates({
          'kind': 'triangle',
          'detail': '',
          'angles': [50, 70]
        }, 60),
        _offers(['240°', '130°', '110°']),
      );
      expect(
        candidates({
          'kind': 'quadrilateral',
          'detail': '',
          'angles': [100, 80, 90],
        }, 90),
        _offers(['180°', '190°', '170°']),
      );
      expect(
        candidates({
          'kind': 'isosceles',
          'detail': 'apex',
          'angles': [40]
        }, 70),
        _offers(['140°', '40°', '100°', '160°']),
      );
      expect(
        candidates({
          'kind': 'isosceles',
          'detail': 'base',
          'angles': [70]
        }, 40),
        _offers(['110°', '70°', '55°', '220°']),
      );
    });

    test('distractors: crossing and parallel lines', () {
      expect(
        candidates({
          'kind': 'parallel',
          'detail': 'alternate',
          'angles': [65]
        }, 65),
        _offers(['115°', '295°', '230°']),
      );
      expect(
        candidates({
          'kind': 'parallel',
          'detail': 'co_interior',
          'angles': [65]
        }, 115),
        _offers(['65°', '295°']),
      );
      expect(
        candidates({
          'kind': 'crossing',
          'detail': 'adjacent',
          'angles': [77]
        }, 103),
        _offers(['77°', '283°']),
      );
    });

    test('distractors: polygons', () {
      Map<String, Object> poly(String detail, int n) => {
            'kind': 'polygon',
            'detail': detail,
            'angles': <int>[],
            'sides': n,
          };
      expect(
        candidates(poly('exterior', 6), 60),
        _offers(['120°', '720°', '300°']),
      );
      expect(
        candidates(poly('interior', 6), 120),
        _offers(['60°', '720°', '300°']),
      );
      expect(
        candidates(poly('sum', 5), 540),
        _offers(['900°', '720°', '108°', '360°', '1,080°']),
      );
    });
  });
}
