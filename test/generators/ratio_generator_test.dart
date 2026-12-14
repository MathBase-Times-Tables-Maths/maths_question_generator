@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

List<int> _parts(Question q) =>
    [for (final p in q.metadata['parts']! as List<Object>) p as int];

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

void main() {
  final generator = RatioGenerator();

  /// The displays of [generator]'s candidates for a question with this
  /// [metadata] and [answer], built on the id of a real question.
  List<String> candidates(Map<String, Object> metadata, Answer answer) {
    final real = sample(Topic.ratio, Difficulty.easy, count: 1).single;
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

  group('RatioGenerator', () {
    sharedGeneratorTests(
      Topic.ratio,
      generator,
      negativesPossible: (d) => false,
      wordPrompt: (q) => true,
      check: (q, d, negatives) {
        final kind = _kind(q);
        final parts = _parts(q);
        expect(
          kind,
          switch (d) {
            Difficulty.easy => anyOf('simplify', 'scale'),
            Difficulty.medium => anyOf('share', 'from_part'),
            Difficulty.hard => anyOf('share', 'difference', 'fraction'),
          },
          reason: q.id,
        );
        expect(parts.every((p) => p > 0), isTrue, reason: q.id);
        switch (kind) {
          case 'simplify':
            expect(parts.every((p) => p <= 60), isTrue, reason: q.id);
            final h = _gcd(parts[0], parts[1]);
            expect(h, inInclusiveRange(2, 10), reason: q.id);
            expect(
              (q.answer as RatioAnswer).parts,
              [parts[0] ~/ h, parts[1] ~/ h],
            );
          case 'scale':
            expect(intAnswer(q), greaterThan(0));
          case 'fraction':
            expect(q.answer, isA<FractionAnswer>());
          default:
            final money = q.answer as MoneyAnswer;
            expect(money.currency, 'GBP');
            expect(money.minorUnits % 100, 0, reason: 'whole pounds');
            expect(
                parts.length, kind == 'share' && d == Difficulty.hard ? 3 : 2);
        }
      },
    );

    test('each kind appears at its difficulty', () {
      for (final (d, kinds) in [
        (Difficulty.easy, {'simplify', 'scale'}),
        (Difficulty.medium, {'share', 'from_part'}),
        (Difficulty.hard, {'share', 'difference', 'fraction'}),
      ]) {
        expect(
          {for (final q in sample(Topic.ratio, d, count: 200)) _kind(q)},
          kinds,
        );
      }
    });

    test('worked steps for sharing', () {
      final q = sample(Topic.ratio, Difficulty.medium)
          .firstWhere((q) => _kind(q) == 'share');
      final parts = _parts(q);
      final total = q.metadata['value']! as int;
      expect(
          q.steps[0].expression,
          '${parts[0]} + ${parts[1]} = '
          '${parts[0] + parts[1]}');
      expect(q.steps[1].explanation, contains('one part'));
      expect(q.steps[1].expression, startsWith('£${total ~/ 100}.00 ÷ '));
      expect(q.steps.last.explanation, startsWith('So '));
    });

    test('simplify steps name the highest common factor', () {
      final q = sample(Topic.ratio, Difficulty.easy)
          .firstWhere((q) => _kind(q) == 'simplify');
      final [a, b] = _parts(q);
      final h = _gcd(a, b);
      expect(q.steps.first.explanation, contains('is $h.'));
      expect(q.steps.last.expression, '$a:$b = ${q.answer.display}');
    });

    test('one part is singular', () {
      const en = EnglishMathsStrings();
      expect(en.stepOnePartFromDifference(1, '£17.00'),
          startsWith('The difference of 1 part is worth'));
      expect(en.stepOnePartFrom('Femi', 1, '£7.00'),
          "Femi's 1 part is worth £7.00, so divide to find one part.");
      expect(en.stepPartsOf('Femi', 1), startsWith('Femi gets 1 part,'));
      expect(en.stepPartsOf('Femi', 3), startsWith('Femi gets 3 parts,'));
    });

    test('three-part ratios have three different parts', () {
      for (final q in sample(Topic.ratio, Difficulty.hard)) {
        final parts = _parts(q);
        if (parts.length == 3) expect(parts.toSet(), hasLength(3));
      }
    });

    test('the same question with other names is a repeat', () {
      final q = sample(Topic.ratio, Difficulty.medium)
          .firstWhere((q) => _kind(q) == 'share');
      final renamed = Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: 'another prompt',
        answer: q.answer,
        steps: q.steps,
        metadata: {
          ...q.metadata,
          'names': ['X', 'Y']
        },
      );
      expect(generator.dedupeKey(renamed), generator.dedupeKey(q));
      final batch = MathsGenerator(config: GeneratorConfig(seed: 5))
          .generateMany(Topic.ratio, Difficulty.medium, count: 40);
      expect({for (final q in batch) generator.dedupeKey(q)}, hasLength(40));
    });

    test('distractors: simplify', () {
      expect(
        candidates({
          'kind': 'simplify',
          'parts': [12, 18],
        }, RatioAnswer([2, 3])),
        ['3:2', '4:6', '6:9', '12:18'],
      );
    });

    test('distractors: for every', () {
      // 3 red for every 2 blue; 12 red → 8 blue.
      expect(
        candidates({
          'kind': 'scale',
          'parts': [3, 2],
          'known': 0,
          'value': 12,
          'story': 0,
        }, IntegerAnswer(8)),
        ['11', '18', '4'],
      );
    });

    test('distractors: share', () {
      // £40 in 3:5, the larger share is £25.
      final c = candidates({
        'kind': 'share',
        'parts': [3, 5],
        'value': 4000,
        'asked': 1,
        'names': ['Aisha', 'Ben'],
      }, MoneyAnswer(2500));
      // 40 × 5 ÷ 3 is not whole pence, so that mistake is left out.
      expect(c.take(3), ['£15.00', '£20.00', '£5.00']);
    });

    test('distractors: share, divided by the wrong part', () {
      // £40 in 3:5, the smaller share is £15: £40 ÷ 5 × 3 = £24.
      final c = candidates({
        'kind': 'share',
        'parts': [3, 5],
        'value': 4000,
        'asked': 0,
        'names': ['Aisha', 'Ben'],
      }, MoneyAnswer(1500));
      expect(c.take(4), ['£24.00', '£25.00', '£20.00', '£5.00']);
    });

    test('distractors: from one share', () {
      // 3:5, the first gets £15.
      final total = candidates({
        'kind': 'from_part',
        'parts': [3, 5],
        'known': 0,
        'value': 1500,
        'asked': -1,
        'names': ['Aisha', 'Ben'],
      }, MoneyAnswer(4000));
      expect(total.take(4), ['£25.00', '£120.00', '£23.00', '£5.00']);
      final other = candidates({
        'kind': 'from_part',
        'parts': [3, 5],
        'known': 0,
        'value': 1500,
        'asked': 1,
        'names': ['Aisha', 'Ben'],
      }, MoneyAnswer(2500));
      expect(other.take(4), ['£15.00', '£17.00', '£9.00', '£5.00']);
    });

    test('distractors: difference', () {
      // 2:5, the second gets £18 more; the first gets £12.
      final c = candidates({
        'kind': 'difference',
        'parts': [2, 5],
        'value': 1800,
        'asked': 0,
        'names': ['Aisha', 'Ben'],
      }, MoneyAnswer(1200));
      expect(c.take(4), ['£30.00', '£18.00', '£36.00', '£6.00']);
    });

    test('distractors: ratio to fraction', () {
      final c = candidates({
        'kind': 'fraction',
        'parts': [3, 5],
        'asked': 0,
        'story': 0,
      }, FractionAnswer(3, 8));
      expect(c.take(4), ['3/5', '5/8', '4/8', '2/8']);
      // Part over part is left out when it would be 1 or more.
      expect(
        candidates({
          'kind': 'fraction',
          'parts': [5, 3],
          'asked': 0,
          'story': 0,
        }, FractionAnswer(5, 8)),
        isNot(contains('5/3')),
      );
      // Part over part is left out when it would be a whole number.
      expect(
        candidates({
          'kind': 'fraction',
          'parts': [8, 1],
          'asked': 0,
          'story': 0,
        }, FractionAnswer(8, 9)),
        isNot(contains('8')),
      );
    });

    test('no wrong answer is a whole-number fraction or a bad ratio', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.ratio, d, distractorCount: 6)) {
          for (final c in q.distractors) {
            expect(c.runtimeType, q.answer.runtimeType);
            if (c is FractionAnswer) {
              expect(c.numerator, inExclusiveRange(0, c.denominator));
            }
            if (c is MoneyAnswer) expect(c.minorUnits, greaterThan(0));
          }
        }
      }
    });

    test('currency option', () {
      final options = RatioOptions(currency: 'EUR');
      expect(options.variant, 'ceur');
      expect(RatioOptions().variant, '');
      expect(options, RatioOptions(currency: 'EUR'));
      expect(options.hashCode, RatioOptions(currency: 'EUR').hashCode);
      expect(options.toString(), 'RatioOptions(ceur)');
      expect(() => RatioOptions(currency: 'XYZ'), throwsArgumentError);
      final euro = RatioGenerator(options: options);
      final gen = MathsGenerator(config: GeneratorConfig(seed: 3))
        ..registry.replace(euro);
      for (final q
          in gen.generateMany(Topic.ratio, Difficulty.medium, count: 20)) {
        expect((q.answer as MoneyAnswer).currency, 'EUR');
        expect(q.id, contains('~ceur'));
        expect(gen.fromId(q.id), q);
        expect(euro.verify(q), isTrue);
        expect(generator.verify(q), isFalse, reason: 'another currency');
      }
    });

    test('verify rejects a wrong answer', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.ratio, d, count: 50)) {
          final wrong = switch (q.answer) {
            RatioAnswer(:final parts) => RatioAnswer([parts[0] + 1, parts[1]]),
            IntegerAnswer(:final value) => IntegerAnswer(value + 1),
            FractionAnswer(:final numerator, :final denominator) =>
              FractionAnswer(numerator + 1, denominator),
            MoneyAnswer(:final minorUnits) => MoneyAnswer(minorUnits + 100),
            _ => throw StateError('unexpected'),
          };
          final bad = Question(
            id: q.id,
            topicId: q.topicId,
            difficulty: q.difficulty,
            prompt: q.prompt,
            answer: wrong,
            steps: q.steps,
            metadata: q.metadata,
          );
          expect(generator.verify(bad), isFalse, reason: q.id);
        }
      }
    });
  });
}
