@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/engine/distractor_pipeline.dart';
import 'package:test/test.dart';

/// A random source whose first draw puts [below] of [count] choices below
/// the answer (D86), so a test can choose the answer's place.
SeededRandom _placing(int below, int count) {
  for (var seed = 1;; seed++) {
    if (SeededRandom(seed).nextInt(count + 1) == below) {
      return SeededRandom(seed);
    }
  }
}

/// One answer of every type, including edge cases near zero and midnight.
final _answers = <String, Answer>{
  'integer': IntegerAnswer(7),
  'integer zero': IntegerAnswer(0),
  'integer with unit': IntegerAnswer(12, unit: 'cm'),
  'decimal': DecimalAnswer(125, 2),
  'decimal small': DecimalAnswer(1, 1),
  'fraction': FractionAnswer(3, 4),
  'fraction simplest': FractionAnswer(1, 2, requireSimplest: true),
  'fraction mixed': FractionAnswer(7, 3, preferMixed: true),
  'quotient remainder': QuotientRemainderAnswer(4, 3),
  'quotient remainder zero': QuotientRemainderAnswer(0, 0),
  'money': MoneyAnswer(250),
  'money euro': MoneyAnswer(3, currency: 'EUR'),
  'duration': DurationAnswer(45),
  'duration zero': DurationAnswer(0),
  'clock': ClockTimeAnswer.hm(9, 30),
  'clock midnight': ClockTimeAnswer(0),
  'clock late': ClockTimeAnswer(1435),
  'ratio': RatioAnswer([2, 3]),
  'ratio of ones': RatioAnswer([1, 1, 1]),
  'expression': LinearExpressionAnswer(3, 2),
  'expression going down': LinearExpressionAnswer(-3, 1),
  'quadratic': QuadraticExpressionAnswer(1, 5, 6),
  'factorised': FactorisedAnswer([(1, 2), (1, -1)]),
  'one bracket': FactorisedAnswer([(2, 5)], factor: 3, timesVariable: true),
  'solutions': SolutionsAnswer([const Fraction.whole(-3), Fraction(1, 2)]),
  'rounded solutions': SolutionsAnswer([Fraction(119, 100)], decimalPlaces: 2),
};

void main() {
  group('selectDistractors', () {
    for (final MapEntry(key: name, value: answer) in _answers.entries) {
      for (final allowNegatives in [false, true]) {
        test('$name, allowNegatives: $allowNegatives', () {
          for (var count = 0;
              count <= GeneratorConfig.maxDistractors;
              count++) {
            final chosen = selectDistractors(
              answer: answer,
              candidates: const [],
              count: count,
              allowNegatives: allowNegatives,
              rng: SeededRandom(count),
            );
            expect(chosen, hasLength(count));
            expect(chosen.map((d) => d.display).toSet(), hasLength(count));
            for (final d in chosen) {
              expect(d.runtimeType, answer.runtimeType);
              expect(answer.matches(d.display), isFalse, reason: d.display);
              if (!allowNegatives) expect(isNegativeAnswer(d), isFalse);
            }
          }
        });
      }
    }

    test('candidates come first, in order, after filtering', () {
      final answer = IntegerAnswer(20);
      final chosen = selectDistractors(
        answer: answer,
        candidates: [
          IntegerAnswer(30),
          DecimalAnswer(200, 1), // wrong type
          IntegerAnswer(20), // the answer
          IntegerAnswer(30), // duplicate
          IntegerAnswer(-20), // negative
          IntegerAnswer(2),
        ],
        count: 2,
        allowNegatives: false,
        rng: _placing(1, 2),
      );
      expect(chosen, [IntegerAnswer(30), IntegerAnswer(2)]);
    });

    test('a decimal that only rounds to the answer is a fair distractor (D85)',
        () {
      final answer = DecimalAnswer(5, 1); // 0.5
      final chosen = selectDistractors(
        answer: answer,
        candidates: [
          DecimalAnswer(50, 2), // 0.50: the same value, dropped
          DecimalAnswer(45, 2), // 0.45: a different value, kept
          DecimalAnswer(54, 2), // 0.54: a different value, kept
        ],
        count: 2,
        allowNegatives: false,
        rng: _placing(1, 2),
      );
      expect(chosen, [DecimalAnswer(45, 2), DecimalAnswer(54, 2)]);
    });

    test('accepts a list of a specific answer type', () {
      // Regression: a List<IntegerAnswer> used to make followedBy throw.
      final chosen = selectDistractors(
        answer: IntegerAnswer(20),
        candidates: <IntegerAnswer>[IntegerAnswer(30)],
        count: 3,
        allowNegatives: false,
        rng: SeededRandom(1),
      );
      expect(chosen, hasLength(3));
      expect(chosen.first, IntegerAnswer(30));
    });

    test('negative candidates are kept when allowed', () {
      final chosen = selectDistractors(
        answer: IntegerAnswer(20),
        candidates: [IntegerAnswer(-20)],
        count: 1,
        allowNegatives: true,
        rng: _placing(1, 1),
      );
      expect(chosen, [IntegerAnswer(-20)]);
    });

    test('equivalent fractions are dropped unless simplest form is required',
        () {
      List<Answer> pick(FractionAnswer answer) => selectDistractors(
            answer: answer,
            candidates: [FractionAnswer(2, 4)],
            count: 1,
            allowNegatives: false,
            rng: SeededRandom(1),
          );
      expect(pick(FractionAnswer(1, 2)).single, isNot(FractionAnswer(2, 4)));
      expect(pick(FractionAnswer(1, 2, requireSimplest: true)).single,
          FractionAnswer(2, 4));
    });

    test('is deterministic for the same stream', () {
      List<String> run() => selectDistractors(
            answer: MoneyAnswer(999),
            candidates: const [],
            count: 6,
            allowNegatives: false,
            rng: SeededRandom(77),
          ).map((d) => d.display).toList();
      expect(run(), run());
    });

    test('gives up with a StateError instead of looping forever', () {
      // Nearby values never run out for real answer types, so trip the guard
      // with more useless candidates than it will examine.
      final answer = IntegerAnswer(5);
      expect(
        () => selectDistractors(
          answer: answer,
          candidates:
              Iterable.generate(maxDistractorCandidates + 1, (_) => answer),
          count: 1,
          allowNegatives: false,
          rng: SeededRandom(1),
        ),
        throwsStateError,
      );
    });
  });

  group('nearbyValues', () {
    test('typical slips come first', () {
      Set<String> first(Answer a, int n) => nearbyValues(a, SeededRandom(3))
          .take(n)
          .map((d) => d.display)
          .toSet();
      expect(first(IntegerAnswer(50), 8),
          {'49', '51', '48', '52', '47', '53', '40', '60'});
      expect(first(QuotientRemainderAnswer(4, 3), 2), {'4 r 4', '4 r 2'});
      expect(first(DurationAnswer(60), 12), hasLength(12));
      expect(first(ClockTimeAnswer(0), 10), contains('11:55 pm'));
      expect(first(RatioAnswer([2, 3]), 3), {'2:4', '2:2', '2:5'});
      expect(
        nearbyValues(RatioAnswer([1, 1]), SeededRandom(1)).take(30),
        everyElement(
          isA<RatioAnswer>()
              .having((r) => r.parts.last, 'last part', isPositive),
        ),
      );
    });

    test('never yields invalid values near zero', () {
      for (final a in [
        QuotientRemainderAnswer(0, 0),
        DurationAnswer(0),
      ]) {
        final values = nearbyValues(a, SeededRandom(1)).take(50).toList();
        expect(values, hasLength(50));
      }
    });

    test('keeps units, currency and display options', () {
      final rng = SeededRandom(1);
      expect(
        nearbyValues(IntegerAnswer(3, unit: 'kg'), rng).take(5),
        everyElement(isA<IntegerAnswer>().having((a) => a.unit, 'unit', 'kg')),
      );
      expect(
        nearbyValues(MoneyAnswer(3, currency: 'USD'), rng).take(5),
        everyElement(
            isA<MoneyAnswer>().having((a) => a.currency, 'currency', 'USD')),
      );
      expect(
        nearbyValues(FractionAnswer(7, 3, preferMixed: true), rng).take(5),
        everyElement(isA<FractionAnswer>()
            .having((a) => a.preferMixed, 'preferMixed', isTrue)),
      );
      expect(
        nearbyValues(ClockTimeAnswer(600, acceptBare12Hour: false), rng)
            .take(5),
        everyElement(isA<ClockTimeAnswer>()
            .having((a) => a.acceptBare12Hour, 'acceptBare12Hour', isFalse)),
      );
    });
  });

  group('valueKey and mirrorKey', () {
    test('keys ignore formatting', () {
      expect(valueKey(FractionAnswer(4, 8)), valueKey(FractionAnswer(1, 2)));
      expect(
        valueKey(FractionAnswer(5, 4)),
        valueKey(FractionAnswer(5, 4, preferMixed: true)),
      );
      expect(valueKey(DecimalAnswer(85, 1)), valueKey(DecimalAnswer(850, 2)));
      expect(
        valueKey(IntegerAnswer(86, unit: 'cm')),
        valueKey(IntegerAnswer(86)),
      );
      expect(valueKey(MoneyAnswer(5)),
          isNot(valueKey(MoneyAnswer(5, currency: 'EUR'))));
      expect(valueKey(QuotientRemainderAnswer(7, 2)), isNull);
    });

    test('mirrors', () {
      String? key(Answer a) => valueKey(a);
      expect(mirrorKey(IntegerAnswer(85), IntegerAnswer(84)),
          key(IntegerAnswer(86)));
      expect(mirrorKey(DecimalAnswer(125, 2), DecimalAnswer(12, 1)),
          key(DecimalAnswer(13, 1)));
      expect(
          mirrorKey(MoneyAnswer(250), MoneyAnswer(240)), key(MoneyAnswer(260)));
      expect(
        mirrorKey(MoneyAnswer(250), MoneyAnswer(240, currency: 'EUR')),
        isNull,
      );
      expect(mirrorKey(DurationAnswer(30), DurationAnswer(25)),
          key(DurationAnswer(35)));
      expect(mirrorKey(DurationAnswer(5), DurationAnswer(15)), isNull);
      expect(mirrorKey(ClockTimeAnswer(5), ClockTimeAnswer(15)),
          key(ClockTimeAnswer(1435)));
      expect(mirrorKey(FractionAnswer(1, 2), FractionAnswer(1, 4)),
          key(FractionAnswer(3, 4)));
      expect(
        mirrorKey(QuotientRemainderAnswer(7, 2), QuotientRemainderAnswer(7, 3)),
        isNull,
      );
      expect(mirrorKey(IntegerAnswer(1), MoneyAnswer(1)), isNull);
    });

    test('the pipeline never picks both sides of the answer', () {
      final chosen = selectDistractors(
        answer: IntegerAnswer(50),
        candidates: [IntegerAnswer(51), IntegerAnswer(49), IntegerAnswer(60)],
        count: 2,
        allowNegatives: false,
        rng: _placing(1, 2),
      );
      expect(chosen.first, IntegerAnswer(51));
      expect(chosen, isNot(contains(IntegerAnswer(49))));
      expect((chosen.last as IntegerAnswer).value, lessThan(50));
    });

    test('values shown differently still count (review finding)', () {
      // 3/4 is halfway between 4/8 (= 1/2) and 1.
      final fractions = selectDistractors(
        answer: FractionAnswer(3, 4),
        candidates: [FractionAnswer(4, 8), FractionAnswer(1, 1)],
        count: 2,
        allowNegatives: false,
        rng: _placing(1, 2),
      );
      expect(fractions.first, FractionAnswer(4, 8));
      expect(fractions, isNot(contains(FractionAnswer(1, 1))));
      // 1 is halfway between 5/4 and 3/4, whatever the display settings.
      final mixed = selectDistractors(
        answer: FractionAnswer(1, 1, preferMixed: true),
        candidates: [FractionAnswer(5, 4), FractionAnswer(3, 4)],
        count: 2,
        allowNegatives: false,
        rng: _placing(1, 2),
      );
      expect(mixed, isNot(contains(FractionAnswer(3, 4))));
      // 86 cm and 84 around 85 cm.
      final units = selectDistractors(
        answer: IntegerAnswer(85, unit: 'cm'),
        candidates: [IntegerAnswer(86), IntegerAnswer(84, unit: 'cm')],
        count: 2,
        allowNegatives: false,
        rng: _placing(1, 2),
      );
      expect(units, isNot(contains(IntegerAnswer(84, unit: 'cm'))));
    });
  });

  group('the answer\'s place (D86)', () {
    test('is spread evenly over every place', () {
      final places = List.filled(4, 0);
      for (var seed = 1; seed <= 2000; seed++) {
        final chosen = selectDistractors(
          answer: IntegerAnswer(50),
          candidates: [IntegerAnswer(60), IntegerAnswer(70), IntegerAnswer(80)],
          count: 3,
          allowNegatives: false,
          rng: SeededRandom(seed),
        );
        places[chosen.where((c) => (c as IntegerAnswer).value < 50).length]++;
      }
      for (final n in places) {
        expect(n, inInclusiveRange(400, 600), reason: '$places');
      }
    });

    test('each side takes its earliest candidates, then nearby values', () {
      final chosen = selectDistractors(
        answer: IntegerAnswer(50),
        candidates: [
          IntegerAnswer(65),
          IntegerAnswer(40),
          IntegerAnswer(70),
          IntegerAnswer(30),
        ],
        count: 3,
        allowNegatives: false,
        rng: _placing(2, 3),
      );
      expect(chosen, [IntegerAnswer(65), IntegerAnswer(40), IntegerAnswer(30)]);
    });

    test('a side that cannot be filled gives up the place', () {
      // Nothing positive is below 1, so all three go above.
      final chosen = selectDistractors(
        answer: IntegerAnswer(1),
        candidates: [IntegerAnswer(5)],
        count: 3,
        allowNegatives: false,
        allowZero: false,
        rng: _placing(3, 3),
      );
      expect(chosen, hasLength(3));
      expect(chosen.first, IntegerAnswer(5));
      for (final c in chosen) {
        expect((c as IntegerAnswer).value, greaterThan(1));
      }
    });

    test('own nearby values are used instead of the engine\'s', () {
      // Only 0.2 is below 0.3, so the place is given up and the skipped
      // candidates fill in (0.4 is left out: 0.3 is halfway between it and
      // 0.2), never the engine's own values such as 0.1 or 0.5.
      final chosen = selectDistractors(
        answer: DecimalAnswer(3, 1),
        candidates: [
          DecimalAnswer(4, 1),
          DecimalAnswer(2, 1),
          DecimalAnswer(6, 1),
          DecimalAnswer(7, 1),
        ],
        count: 3,
        allowNegatives: false,
        allowZero: false,
        ownNearbyValues: true,
        rng: _placing(3, 3),
      );
      expect(
        chosen.map((c) => c.display).toSet(),
        {'0.2', '0.6', '0.7'},
      );
    });

    test('keepFirst always keeps the first candidate', () {
      for (final (first, count) in [(0, 1), (0, 3), (9, 1), (9, 3)]) {
        for (var seed = 0; seed < 50; seed++) {
          final chosen = selectDistractors(
            answer: IntegerAnswer(1),
            candidates: [IntegerAnswer(first), IntegerAnswer(5)],
            count: count,
            allowNegatives: false,
            keepFirst: true,
            rng: SeededRandom(seed),
          );
          expect(chosen, hasLength(count));
          expect(chosen, contains(IntegerAnswer(first)));
        }
      }
    });

    test('answers with no order keep the candidates\' order', () {
      final chosen = selectDistractors(
        answer: RatioAnswer([2, 3]),
        candidates: [
          RatioAnswer([3, 2]),
          RatioAnswer([4, 6])
        ],
        count: 2,
        allowNegatives: false,
        rng: SeededRandom(1),
      );
      expect(chosen, [
        RatioAnswer([3, 2]),
        RatioAnswer([4, 6])
      ]);
    });
  });

  test('compareToAnswer', () {
    expect(compareToAnswer(IntegerAnswer(5), IntegerAnswer(3)), lessThan(0));
    expect(compareToAnswer(DecimalAnswer(5, 1), DecimalAnswer(51, 2)),
        greaterThan(0));
    expect(compareToAnswer(MoneyAnswer(100), MoneyAnswer(99)), lessThan(0));
    expect(compareToAnswer(MoneyAnswer(100), MoneyAnswer(99, currency: 'EUR')),
        isNull);
    expect(
        compareToAnswer(DurationAnswer(5), DurationAnswer(6)), greaterThan(0));
    expect(compareToAnswer(FractionAnswer(1, 2), FractionAnswer(1, 3)),
        lessThan(0));
    expect(compareToAnswer(ClockTimeAnswer(5), ClockTimeAnswer(6)), isNull);
    expect(compareToAnswer(IntegerAnswer(5), DecimalAnswer(5, 1)), isNull);
  });

  test('isNegativeAnswer', () {
    expect(isNegativeAnswer(IntegerAnswer(-1)), isTrue);
    expect(isNegativeAnswer(IntegerAnswer(0)), isFalse);
    expect(isNegativeAnswer(DecimalAnswer(-5, 1)), isTrue);
    expect(isNegativeAnswer(FractionAnswer(-1, 2)), isTrue);
    expect(isNegativeAnswer(MoneyAnswer(-1)), isTrue);
    expect(isNegativeAnswer(QuotientRemainderAnswer(1, 0)), isFalse);
    expect(isNegativeAnswer(DurationAnswer(5)), isFalse);
    expect(isNegativeAnswer(ClockTimeAnswer(5)), isFalse);
    expect(isNegativeAnswer(LinearExpressionAnswer(3, -2)), isFalse);
    expect(isNegativeAnswer(LinearExpressionAnswer(-3, 2)), isFalse,
        reason: '2 − 3n');
    expect(isNegativeAnswer(LinearExpressionAnswer(-3, 0)), isTrue);
    expect(isZeroAnswer(LinearExpressionAnswer(3, 0)), isFalse);
    expect(valueKey(LinearExpressionAnswer(3, 2)), 'ln3,2');
    expect(
      mirrorKey(LinearExpressionAnswer(3, 2), LinearExpressionAnswer(3, 5)),
      valueKey(LinearExpressionAnswer(3, -1)),
    );
    expect(
      mirrorKey(
        LinearExpressionAnswer(3, 2),
        LinearExpressionAnswer(3, 5, variable: 'x'),
      ),
      isNull,
    );
    expect(isNegativeAnswer(QuadraticExpressionAnswer(-1, 5, 6)), isTrue);
    expect(isNegativeAnswer(QuadraticExpressionAnswer(1, -5, -6)), isFalse);
    expect(isNegativeAnswer(FactorisedAnswer([(1, -2)], factor: 3)), isFalse);
    expect(isNegativeAnswer(FactorisedAnswer([(1, 2)], factor: -3)), isTrue);
    expect(isNegativeAnswer(SolutionsAnswer([Fraction(-1, 2)])), isTrue);
    expect(isNegativeAnswer(SolutionsAnswer([Fraction.zero])), isFalse);
    expect(isZeroAnswer(SolutionsAnswer([Fraction.zero])), isTrue);
    expect(
      isZeroAnswer(SolutionsAnswer([Fraction.zero, Fraction.one])),
      isFalse,
    );
    expect(isZeroAnswer(QuadraticExpressionAnswer(1, 0, 0)), isFalse);
    expect(isZeroAnswer(FactorisedAnswer([(1, 2)])), isFalse);
    expect(
      mirrorKey(
        QuadraticExpressionAnswer(1, 5, 6),
        QuadraticExpressionAnswer(1, 7, 6),
      ),
      valueKey(QuadraticExpressionAnswer(1, 3, 6)),
    );
    expect(isNegativeAnswer(RatioAnswer([1, 2])), isFalse);
    expect(isZeroAnswer(RatioAnswer([1, 2])), isFalse);
    expect(valueKey(RatioAnswer([1, 2])), 'r1:2');
    expect(mirrorKey(RatioAnswer([2, 3]), RatioAnswer([2, 4])), 'r2:2');
    expect(mirrorKey(RatioAnswer([2, 3]), RatioAnswer([1, 3])), 'r3:3');
    expect(mirrorKey(RatioAnswer([2, 3]), RatioAnswer([3, 2])), isNull);
    expect(mirrorKey(RatioAnswer([2, 3]), RatioAnswer([2, 3, 1])), isNull);
  });
}
