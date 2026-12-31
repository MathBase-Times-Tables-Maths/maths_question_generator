import 'package:maths_question_generator/src/core/difficulty.dart';
import 'package:maths_question_generator/src/core/topic.dart';
import 'package:maths_question_generator/src/utils/fraction.dart';
import 'package:maths_question_generator/src/utils/number_utils.dart';
import 'package:test/test.dart';

void main() {
  group('number utils', () {
    test('gcd and lcm', () {
      expect(gcd(12, 18), 6);
      expect(gcd(-12, 18), 6);
      expect(gcd(0, 5), 5);
      expect(gcd(0, 0), 0);
      expect(lcm(4, 6), 12);
      expect(lcm(-4, 6), 12);
      expect(lcm(0, 6), 0);
    });

    test('digitsOf', () {
      expect(digitsOf(305), [5, 0, 3]);
      expect(digitsOf(-42), [2, 4]);
      expect(digitsOf(0), [0]);
    });

    test('carryCount', () {
      expect(carryCount(47, 38), 1);
      expect(carryCount(999, 1), 3);
      expect(carryCount(12, 34), 0);
      expect(carryCount(0, 0), 0);
      expect(() => carryCount(-1, 2), throwsArgumentError);
    });

    test('borrowCount', () {
      expect(borrowCount(52, 38), 1);
      expect(borrowCount(1000, 1), 3);
      expect(borrowCount(4003, 1758), 3);
      expect(borrowCount(58, 23), 0);
      expect(() => borrowCount(3, 5), throwsArgumentError);
      expect(() => borrowCount(5, -1), throwsArgumentError);
    });

    test('isPrime', () {
      expect([
        for (var i = -1; i < 20; i++)
          if (isPrime(i)) i
      ], [
        2,
        3,
        5,
        7,
        11,
        13,
        17,
        19
      ]);
      expect(isPrime(97), isTrue);
      expect(isPrime(91), isFalse);
    });
  });

  group('Fraction', () {
    test('is normalised with a positive denominator', () {
      final f = Fraction(6, -8);
      expect(f.numerator, -3);
      expect(f.denominator, 4);
      expect(Fraction(0, 5), Fraction.zero);
      expect(Fraction(5, 5), Fraction.one);
    });

    test('rejects a zero denominator', () {
      expect(() => Fraction(1, 0), throwsArgumentError);
    });

    test('arithmetic is exact', () {
      expect(Fraction(1, 2) + Fraction(1, 3), Fraction(5, 6));
      expect(Fraction(1, 2) - Fraction(3, 4), Fraction(-1, 4));
      expect(Fraction(2, 3) * Fraction(3, 4), Fraction(1, 2));
      expect(Fraction(1, 2) / Fraction(1, 4), const Fraction.whole(2));
      expect(-Fraction(1, 2), Fraction(-1, 2));
      expect(() => Fraction(1, 2) / Fraction.zero, throwsArgumentError);
    });

    test('comparison', () {
      expect(Fraction(1, 3) < Fraction(1, 2), isTrue);
      expect(Fraction(1, 2) <= Fraction(2, 4), isTrue);
      expect(Fraction(3, 4) > Fraction(2, 3), isTrue);
      expect(Fraction(3, 4) >= Fraction(3, 4), isTrue);
      expect(Fraction(-1, 2).compareTo(Fraction(1, 3)), lessThan(0));
    });

    test('whole and mixed parts', () {
      expect(Fraction(7, 4).wholePart, 1);
      expect(Fraction(7, 4).fractionalPart, Fraction(3, 4));
      expect(Fraction(-7, 4).wholePart, -1);
      expect(Fraction(-7, 4).fractionalPart, Fraction(-3, 4));
      expect(Fraction(7, 4).isImproper, isTrue);
      expect(Fraction(3, 4).isImproper, isFalse);
      expect(const Fraction.whole(2).isImproper, isFalse);
      expect(const Fraction.whole(2).isWhole, isTrue);
      expect(Fraction(-1, 3).isNegative, isTrue);
    });

    test('equality, hashCode and toString', () {
      expect(Fraction(2, 4), Fraction(1, 2));
      expect(Fraction(2, 4).hashCode, Fraction(1, 2).hashCode);
      expect(Fraction(3, 4).toString(), '3/4');
      expect(const Fraction.whole(5).toString(), '5');
    });
  });

  group('Difficulty', () {
    test('fromName round-trips and rejects unknown names', () {
      for (final d in Difficulty.values) {
        expect(Difficulty.fromName(d.name), d);
      }
      expect(() => Difficulty.fromName('extreme'), throwsFormatException);
    });
  });

  group('topics', () {
    test('built-in ids are stable', () {
      expect({
        for (final t in Topic.values) t: t.id
      }, {
        Topic.addition: 'addition',
        Topic.subtraction: 'subtraction',
        Topic.multiplication: 'multiplication',
        Topic.division: 'division',
        Topic.timesTables: 'times_tables',
        Topic.fractions: 'fractions',
        Topic.percentages: 'percentages',
        Topic.orderOfOperations: 'order_of_operations',
        Topic.linearEquations: 'linear_equations',
        Topic.wordProblems: 'word_problems',
        Topic.decimals: 'decimals',
        Topic.negativeNumbers: 'negative_numbers',
        Topic.ratio: 'ratio',
        Topic.areaAndPerimeter: 'area_and_perimeter',
        Topic.angles: 'angles',
        Topic.circles: 'circles',
        Topic.statistics: 'statistics',
        Topic.powersAndRoots: 'powers_and_roots',
        Topic.factorsAndPrimes: 'factors_and_primes',
        Topic.sequences: 'sequences',
        Topic.expandingBrackets: 'expanding_brackets',
        Topic.factorising: 'factorising',
        Topic.quadraticEquations: 'quadratic_equations',
      });
    });

    test('every built-in id is valid and fromId finds it', () {
      for (final t in Topic.values) {
        expect(isValidTopicId(t.id), isTrue);
        expect(Topic.fromId(t.id), t);
      }
      expect(Topic.fromId('acme_decimals'), isNull);
    });

    test('id validation', () {
      expect(isValidTopicId('acme_decimals2'), isTrue);
      for (final bad in ['', 'Addition', '1abc', 'a-b', 'a:b', 'a~b', 'a b']) {
        expect(isValidTopicId(bad), isFalse, reason: bad);
        expect(() => checkTopicId(bad), throwsArgumentError, reason: bad);
      }
      expect(() => checkTopicId('ok_id'), returnsNormally);
    });

    test('CustomTopic equality', () {
      const a = CustomTopic('acme_decimals');
      expect(a, const CustomTopic('acme_decimals'));
      expect(a.hashCode, const CustomTopic('acme_decimals').hashCode);
      expect(a, isNot(const CustomTopic('acme_ratio')));
      expect(a.toString(), 'CustomTopic(acme_decimals)');
      expect(a, isA<TopicKey>());
    });
  });
}
