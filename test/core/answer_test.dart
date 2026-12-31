@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/src/core/answer.dart';
import 'package:maths_question_generator/src/l10n/maths_strings.dart';
import 'package:maths_question_generator/src/utils/fraction.dart';
import 'package:test/test.dart';

/// Checks every [accept] input matches and every [reject] input does not.
void expectMatching(
  Answer answer, {
  required List<String> accept,
  required List<String> reject,
}) {
  for (final input in accept) {
    expect(answer.matches(input), isTrue,
        reason: '"$input" should match $answer');
  }
  for (final input in reject) {
    expect(
      answer.matches(input),
      isFalse,
      reason: '"$input" should not match $answer',
    );
  }
}

void main() {
  group('IntegerAnswer', () {
    test('a temperature accepts the ways °C is typed (D77)', () {
      expectMatching(
        IntegerAnswer(-4, unit: '°C'),
        accept: [
          '-4',
          '−4°C',
          '-4 °c',
          '-4C',
          '-4 c',
          '-4°',
          '-4 degrees',
          '-4 Degrees C',
        ],
        reject: ['4', '-4 kg', '-4 f', '-4cc', 'c'],
      );
      expect(IntegerAnswer(-4, unit: '°C').display, '−4°C');
    });

    test('times (D93)', () {
      expectMatching(
        IntegerAnswer(60, unit: 'min'),
        accept: ['60', '60 min', '60 mins', '60 minutes', '60 Minute', '60min'],
        reject: ['60 s', '60 seconds', '60 m', '6 min', '60 cm'],
      );
      expectMatching(
        IntegerAnswer(36, unit: 's'),
        accept: ['36', '36 s', '36s', '36 sec', '36 secs', '36 seconds'],
        reject: ['36 min', '36 minutes', '36 cms', '35 s'],
      );
    });

    test('positions (D96)', () {
      expectMatching(
        IntegerAnswer(20),
        accept: [
          '20th', 'the 20th', '20th term', '20 th', 'n = 20', //
          'term 20', 'Position 20',
        ],
        reject: [
          'term 21',
          'term',
          'term 20th',
          '20st',
          '20rd',
          '21st',
          '20th cm',
          'th',
          '-20th'
        ],
      );
      for (final (n, text) in [
        (1, '1st'), (2, '2nd'), (3, '3rd'), (11, '11th'), (12, '12th'), //
        (13, '13th'), (22, '22nd'), (111, '111th'), (121, '121st'),
      ]) {
        expect(IntegerAnswer(n).matches(text), isTrue, reason: text);
      }
      expect(IntegerAnswer(22).matches('22th'), isFalse);
      expect(IntegerAnswer(20, unit: 'cm').matches('20th'), isFalse);
    });

    test('after HCF or LCM (D93)', () {
      expectMatching(
        IntegerAnswer(6),
        accept: ['HCF = 6', 'lcm=6', 'highest common factor = 6'],
        reject: ['HCF = 7', 'HCF'],
      );
    });

    test('as a power (D91)', () {
      final a = IntegerAnswer(7, powerBase: 2);
      expect(a.display, '7');
      expectMatching(
        a,
        accept: [
          '7',
          '2^7',
          '2 ^ 7',
          '2**7',
          '2⁷',
          '= 2⁷',
          '2 to the power 7',
          '2 to the power of 7',
        ],
        reject: ['3^7', '2^8', '2⁸', '27', '2 7', '7^2', '^7', '128', '2^'],
      );
      expect(IntegerAnswer(12, powerBase: 10).matches('10¹²'), isTrue);
      expect(IntegerAnswer(7).matches('2^7'), isFalse);
      expect(a.toJson(), containsPair('powerBase', 2));
      expect(Answer.fromJson(a.toJson()), a);
      expect(a, isNot(IntegerAnswer(7)));
      expect(IntegerAnswer(7).toJson().containsKey('powerBase'), isFalse);
      expect(() => IntegerAnswer(7, powerBase: 1), throwsArgumentError);
    });

    test('with a variable (D36)', () {
      final a = IntegerAnswer(-5, variable: 'x');
      expect(a.display, 'x = −5');
      expect(a.variable, 'x');
      expectMatching(a,
          accept: ['x = -5', '-5', '−5', 'y=-5'], reject: ['5', 'x = 5']);
      expect(a.toJson(), containsPair('variable', 'x'));
      expect(Answer.fromJson(a.toJson()), a);
      expect(a, isNot(IntegerAnswer(-5)));
      expect(a.hashCode, IntegerAnswer(-5, variable: 'x').hashCode);
      expect(IntegerAnswer(3).toJson().containsKey('variable'), isFalse);
      for (final bad in ['', 'X', 'xy', '1']) {
        expect(() => IntegerAnswer(1, variable: bad), throwsArgumentError,
            reason: bad);
      }
    });

    test('matching', () {
      expectMatching(
        IntegerAnswer(42),
        accept: ['42', ' 42 ', '+42', 'x = 42', 'x=42', 'Y = 42', '042'],
        reject: ['4 2', '43', '', 'forty-two', '42g', 'xy = 42', '42%'],
      );
      // Decimal places that are all zeros are the same value (D89).
      expectMatching(
        IntegerAnswer(42),
        accept: ['42.0', '42.00', '42.${'0' * 30}', 'x = 42.0'],
        reject: ['42.5', '42.01', '42.', '.42', '.0', '4.2', '42.0.0', '420'],
      );
      expectMatching(
        IntegerAnswer(0),
        accept: ['0', '0.0'],
        reject: ['.0', '.', ''],
      );
      expectMatching(
        IntegerAnswer(28, unit: 'cm²'),
        accept: ['28.0', '28.0 cm²', '28.00cm2', 'area = 28 sq cm'],
        reject: ['28.5 cm²', '28.0 cm', 'area = 28 cm'],
      );
      expectMatching(
        IntegerAnswer(1250),
        accept: ['1250', '1,250', '1 250', '1\u00a0250', '1,250.0'],
        reject: ['1,25', '12,50', '1.250', '125,0'],
      );
      expectMatching(
        IntegerAnswer(-5),
        accept: ['-5', '\u22125', '\u2212 5', 'x = -5', '\u20135'],
        reject: ['5', '+5', '--5'],
      );
      expectMatching(
        IntegerAnswer(250, unit: 'g'),
        accept: ['250', '250g', '250 g', '250 G'],
        reject: ['250kg', '250 ml', '250 gg'],
      );
      expectMatching(
        IntegerAnswer(15, unit: '%'),
        accept: ['15', '15%', '15 %'],
        reject: ['15p', '0.15'],
      );
    });

    test('the name of what was asked for may come before =', () {
      for (final name in [
        'mean',
        'median',
        'mode',
        'range',
        'area',
        'perimeter',
        'length',
        'radius',
        'diameter',
        'circumference',
        'angle',
      ]) {
        expect(IntegerAnswer(16).matches('$name = 16'), isTrue, reason: name);
        expect(DecimalAnswer(165, 1).matches('$name=16.5'), isTrue,
            reason: name);
        expect(IntegerAnswer(16).matches('$name = 17'), isFalse, reason: name);
      }
      expectMatching(
        IntegerAnswer(16),
        accept: ['Mean = 16', ' MEAN  =  16.0 '],
        reject: ['mean 16', 'mean', 'mean =', 'average = 16', 'xmean = 16'],
      );
    });

    test('display', () {
      expect(IntegerAnswer(42).display, '42');
      expect(IntegerAnswer(1250).display, '1,250');
      expect(IntegerAnswer(1234567).display, '1,234,567');
      expect(IntegerAnswer(-5).display, '\u22125');
      expect(IntegerAnswer(250, unit: 'g').display, '250 g');
      expect(IntegerAnswer(15, unit: '%').display, '15%');
    });

    test('rejects an empty unit', () {
      expect(() => IntegerAnswer(1, unit: ' '), throwsArgumentError);
    });

    test('rejects absurdly long input instead of losing precision', () {
      expect(IntegerAnswer(1).matches('1' * 30), isFalse);
    });
  });

  group('DecimalAnswer', () {
    test('matching needs the exact value (D85)', () {
      expectMatching(
        DecimalAnswer(450, 2),
        accept: ['4.5', '4.50', '4.500', '4.5000', '+4.5', 'x = 4.5'],
        reject: [
          '4.495',
          '4.4950001',
          '4.501',
          '4.494',
          '4.51',
          '4',
          '4,5',
          'four',
          '.',
        ],
      );
      expectMatching(
        DecimalAnswer(-25, 2),
        accept: ['-0.25', '-.25', '\u22120.25', '-0.250'],
        reject: ['0.25', '-0.245', '-0.254', '-0.244'],
      );
      expectMatching(
        DecimalAnswer(125075, 2, unit: 'kg'),
        accept: ['1250.75', '1,250.75', '1250.75kg', '1250.75 kg'],
        reject: ['1250.75 g', '12,50.75', '1250.754 kg'],
      );
      expectMatching(
        DecimalAnswer(5, 1),
        accept: ['.5', '0.5', '0.50'],
        reject: ['5', '0.45', '0.54', '0.44'],
      );
    });

    test('a wrong answer that rounds to the right one is rejected', () {
      // 2.45 and 2.54 both round to 2.5 at 1 decimal place.
      final answer = DecimalAnswer(25, 1);
      expect(answer.matches('2.45'), isFalse);
      expect(answer.matches('2.54'), isFalse);
      expect(DecimalAnswer(457, 2).matches('4.574'), isFalse);
      expect(DecimalAnswer(457, 2).matches('4.565'), isFalse);
    });

    test('any number of extra zeros still matches', () {
      final answer = DecimalAnswer(450, 2);
      expect(answer.matches('4.5${'0' * 30}'), isTrue);
      expect(answer.matches('4.5${'0' * 30}1'), isFalse);
    });

    test('display and value', () {
      expect(DecimalAnswer(450, 2).display, '4.50');
      expect(DecimalAnswer(5, 2).display, '0.05');
      expect(DecimalAnswer(-125075, 2).display, '\u22121,250.75');
      expect(DecimalAnswer(25, 1, unit: 'kg').display, '2.5 kg');
      expect(DecimalAnswer(450, 2).value, 4.5);
    });

    test('validates decimal places', () {
      expect(() => DecimalAnswer(1, 0), throwsArgumentError);
      expect(() => DecimalAnswer(1, 7), throwsArgumentError);
    });
  });

  group('FractionAnswer', () {
    test('lenient matching accepts equivalent forms', () {
      expectMatching(
        FractionAnswer(3, 4),
        accept: ['3/4', ' 3 / 4 ', '6/8', '75/100', '3/ 4'],
        reject: ['4/3', '0.75', '3/0', '3', '3 / 4 / 5', '1 3/4'],
      );
      expectMatching(
        FractionAnswer(3, 2),
        accept: ['3/2', '1 1/2', '6/4', '1 2/4'],
        reject: ['1 3/2', '1 0/2', '2/3', '1.5'],
      );
      expectMatching(
        FractionAnswer(2, 1),
        accept: ['2', '2/1', '4/2'],
        reject: ['1/2'],
      );
      expectMatching(
        FractionAnswer(-3, 4),
        accept: ['-3/4', '\u22123/4', '-6/8'],
        reject: ['3/4', '3/-4'],
      );
      expectMatching(
        FractionAnswer(-7, 4),
        accept: ['-1 3/4', '-7/4'],
        reject: ['1 3/4', '-1 -3/4'],
      );
    });

    test('requireSimplest accepts only the simplest form', () {
      expectMatching(
        FractionAnswer(3, 4, requireSimplest: true),
        accept: ['3/4', ' 3 / 4 '],
        reject: ['6/8', '75/100'],
      );
      expectMatching(
        FractionAnswer(3, 2, requireSimplest: true),
        accept: ['3/2', '1 1/2'],
        reject: ['6/4', '1 2/4'],
      );
      expectMatching(
        FractionAnswer(2, 1, requireSimplest: true),
        accept: ['2'],
        reject: ['4/2', '2/1'],
      );
    });

    test('display', () {
      expect(FractionAnswer(3, 4).display, '3/4');
      expect(FractionAnswer(3, 2).display, '3/2');
      expect(FractionAnswer(3, 2, preferMixed: true).display, '1 1/2');
      expect(FractionAnswer(-7, 4, preferMixed: true).display, '\u22121 3/4');
      expect(FractionAnswer(4, 2, preferMixed: true).display, '2');
      expect(FractionAnswer(6, 8).display, '6/8');
      expect(FractionAnswer(5, 1).display, '5');
      expect(FractionAnswer(0, 3).display, '0/3');
    });

    test('value, of() and invariants', () {
      expect(FractionAnswer(6, 8).value, Fraction(3, 4));
      expect(FractionAnswer.of(Fraction(6, 8)), FractionAnswer(3, 4));
      expect(() => FractionAnswer(1, 0), throwsArgumentError);
      expect(() => FractionAnswer(1, -2), throwsArgumentError);
    });
  });

  group('QuotientRemainderAnswer', () {
    test('matching', () {
      expectMatching(
        QuotientRemainderAnswer(7, 2),
        accept: [
          '7 r 2',
          '7r2',
          '7 R 2',
          '7 remainder 2',
          '7 rem 2',
          ' 7  r  2 '
        ],
        reject: ['7.2', '7 2', '7', '7 r 3', 'r 2', '7 r'],
      );
      expectMatching(
        QuotientRemainderAnswer(8, 0),
        accept: ['8', '8 r 0'],
        reject: ['8 r 1'],
      );
      // Regression: found by property tests. Large quotients display with a
      // thousands separator, and that display must be accepted.
      expectMatching(
        QuotientRemainderAnswer(30342, 28),
        accept: ['30,342 r 28', '30342 r 28', '30,342r28'],
        reject: ['30,34 r 28', '3,0342 r 28'],
      );
      expectMatching(
        QuotientRemainderAnswer(1000, 0),
        accept: ['1,000', '1000 r 0'],
        reject: ['8 r 1'],
      );
    });

    test('display and invariants', () {
      expect(QuotientRemainderAnswer(7, 2).display, '7 r 2');
      expect(QuotientRemainderAnswer(1250, 3).display, '1,250 r 3');
      expect(() => QuotientRemainderAnswer(-1, 0), throwsArgumentError);
      expect(() => QuotientRemainderAnswer(1, -1), throwsArgumentError);
    });
  });

  group('LinearExpressionAnswer (D95)', () {
    test('accepts every usual way of writing the rule', () {
      expectMatching(
        LinearExpressionAnswer(3, 2),
        accept: [
          '3n + 2', '3n+2', '3N+2', ' 3n  +  2 ', '+3n+2', '2 + 3n', '2+3n', //
          '3 n + 2', '3×n+2', '3 x n + 2', '3xn+2', '3*n + 2', '3 · n + 2',
          'n × 3 + 2', 'nx3+2', '2 + n*3',
          'nth term = 3n + 2', 'the nth term is 3n+2', 'Nth term: 3n+2',
          'Tn = 3n + 2', 'T(n) = 3n+2', 'u_n = 3n + 2', 'rule = 3n+2',
          '3n + 2.', '(3n + 2)', 'nth term = (3n+2)', '( 3n+2 ).',
        ],
        reject: [
          '3n - 2', '2n + 3', '3n', '3n + 3', '3 + 2n', '3x + 2', '5n', //
          '3(n+1) - 1', '2n + n + 2', '3n + 1 + 1', '6n/2 + 2', '3 + 2',
          'n3 + 2', '3 2n', '3n2', '3n + 2n', '3n + 2 cm', 'n = 3n + 2',
          '3n +', '+ 2', 'n', '', '3nn + 2', '3n 2', '3.0n + 2',
          '3n + 2..', '(3n) + 2)', '(3n + 2', '3n + (2n)', '()', '.',
          '3(n + 2)',
          '9999999999999999n + 2', '3n + 9999999999999999',
        ],
      );
    });

    test('minus signs', () {
      expectMatching(
        LinearExpressionAnswer(4, -1),
        accept: [
          '4n − 1', '4n - 1', '4n-1', '4n – 1', '-1 + 4n', '4n + -1', //
          '4n + (-1)', '4n+(−1)', '(4n + (-1))', '(-1) + 4n',
        ],
        reject: [
          '4n - (-1)',
          '4n (-1)',
          '1 - 4n',
          '4n + 1',
          '1 + 4n',
          '-4n - 1',
          '4n - -1'
        ],
      );
      expectMatching(
        LinearExpressionAnswer(-3, 23),
        accept: [
          '23 − 3n', '23-3n', '-3n + 23', '- 3n+23', '23 + -3n', //
          '23 + (-3n)', '23+(-3n)', '23 + ( - 3n )', '(-3n) + 23', '((−3n)+23)',
        ],
        reject: [
          '23 - (-3n)',
          '(-3n) 23',
          '(-3n)(23)',
          '3n - 23',
          '23 + 3n',
          '3n + 23',
          '-3n - 23',
          '23n - 3'
        ],
      );
      expectMatching(
        LinearExpressionAnswer(-1, -4),
        accept: ['−n − 4', '-n-4', '-1n - 4', '-4 - n'],
        reject: ['n - 4', '4 - n', '-n + 4'],
      );
    });

    test('no constant, 1 as the number, thousands and another letter', () {
      expectMatching(
        LinearExpressionAnswer(5, 0),
        accept: ['5n', '5 × n', 'n × 5', '5n + 0'],
        reject: ['5', 'n', '5n + 5', 'n5'],
      );
      expectMatching(
        LinearExpressionAnswer(1, 6),
        accept: ['n + 6', '1n + 6', '6 + n'],
        reject: ['6n', 'n', '6'],
      );
      expectMatching(
        LinearExpressionAnswer(1250, 1000),
        accept: ['1,250n + 1,000', '1250n+1000', '1 250n + 1 000'],
        reject: ['12,50n + 1,000'],
      );
      expectMatching(
        LinearExpressionAnswer(3, 2, variable: 'x'),
        accept: ['3x + 2', '3*x+2', '3 × x + 2', '2 + 3x'],
        reject: ['3n + 2', '3xx + 2', '32'],
      );
    });

    test('display, equality and arguments', () {
      expect(LinearExpressionAnswer(3, 2).display, '3n + 2');
      expect(LinearExpressionAnswer(4, -1).display, '4n − 1');
      expect(LinearExpressionAnswer(-3, 23).display, '23 − 3n');
      expect(LinearExpressionAnswer(-1, 5).display, '5 − n');
      expect(LinearExpressionAnswer(-3, -2).display, '−3n − 2');
      expect(LinearExpressionAnswer(-1, 0).display, '−n');
      expect(LinearExpressionAnswer(1, 1250).display, 'n + 1,250');
      for (var a = -12; a <= 12; a++) {
        for (var b = -12; a != 0 && b <= 12; b++) {
          final answer = LinearExpressionAnswer(a, b);
          expect(answer.matches(answer.display), isTrue, reason: '$answer');
        }
      }
      expect(LinearExpressionAnswer(3, 2), LinearExpressionAnswer(3, 2));
      expect(LinearExpressionAnswer(3, 2), isNot(LinearExpressionAnswer(2, 3)));
      expect(LinearExpressionAnswer(3, 2),
          isNot(LinearExpressionAnswer(3, 2, variable: 'x')));
      expect(() => LinearExpressionAnswer(0, 2), throwsArgumentError);
      expect(() => LinearExpressionAnswer(3, 2, variable: 'nn'),
          throwsArgumentError);
    });
  });

  group('QuadraticExpressionAnswer (D98)', () {
    test('accepts the parts in any order', () {
      expectMatching(
        QuadraticExpressionAnswer(1, 5, 6),
        accept: [
          'x² + 5x + 6', 'x^2+5x+6', 'X^2 + 5X + 6', 'x2 + 5x + 6', //
          '1x² + 5x + 6', '6 + 5x + x²', '5x + x^2 + 6', '+x² + 5 x + 6',
          'x ^ 2 + 5×x + 6', 'x² + 5*x + 6.',
        ],
        reject: [
          'x² + 6x + 5', 'x² + 5x', 'x² + 6', '5x + 6', 'x² + 2x + 3x + 6', //
          'x² − 5x + 6', '2x² + 5x + 6', '(x + 2)(x + 3)', 'n² + 5n + 6',
          'x³ + 5x + 6', 'x^3 + 5x + 6', 'x^22 + 5x + 6', 'x² 5x 6', '',
          'x² + 5x + 6 +', 'x² ++ 5x + 6', 'x²2 + 5x + 6', '.',
          'x² + 5x + 6 cm',
          '9999999999999999x² + 5x + 6',
        ],
      );
      expectMatching(
        QuadraticExpressionAnswer(2, -8, 0),
        accept: ['2x² − 8x', '2x^2-8x', '-8x + 2x²', '2x² - 8x + 0'],
        reject: ['2x² + 8x', '2x² − 8', '2x(x − 4)', '2x²'],
      );
      expectMatching(
        QuadraticExpressionAnswer(-1, 1, -1250),
        accept: ['−x² + x − 1,250', '-x^2 + x - 1250'],
        reject: ['x² + x − 1250'],
      );
    });

    test('display and arguments', () {
      expect(QuadraticExpressionAnswer(1, -1, 0).display, 'x² − x');
      expect(QuadraticExpressionAnswer(4, 0, -9).display, '4x² − 9');
      expect(
          QuadraticExpressionAnswer(3, 12, 1000).display, '3x² + 12x + 1,000');
      expect(QuadraticExpressionAnswer(1, 2, 3, variable: 'y').display,
          'y² + 2y + 3');
      expect(() => QuadraticExpressionAnswer(0, 1, 2), throwsArgumentError);
      expect(() => QuadraticExpressionAnswer(1, 1, 2, variable: 'X'),
          throwsArgumentError);
    });
  });

  group('FactorisedAnswer (D99)', () {
    test('accepts the factors in any order', () {
      expectMatching(
        FactorisedAnswer([(1, 2), (1, -3)]),
        accept: [
          '(x + 2)(x − 3)', '(x-3)(x+2)', '(x + 2) (x - 3)', //
          '(x + 2) × (x − 3)', '(x+2)*(x-3)', '(2 + x)(x − 3)',
          '(X+2)(X-3)', '1(x + 2)(x − 3)', '(x + 2)(x − 3).',
          '( x + 2 )( x - 3 )',
        ],
        reject: [
          '(x − 2)(x + 3)', '(x + 2)', '(x + 2)(x + 3)', 'x² − x − 6', //
          '(x + 2)(x − 3', 'x + 2(x − 3)', '2(x + 2)(x − 3)', '',
          '(x + 2)(x − 3) = 0', '()(x − 3)', '(x + 2)² (x − 3)', '(5)(x)',
          '(n + 2)(n − 3)',
        ],
      );
      expectMatching(
        FactorisedAnswer([(2, 3)], factor: 6, timesVariable: true),
        accept: [
          '6x(2x + 3)', '6x(2x+3)', '6 × x × (2x + 3)', '(2x + 3)6x', //
          'x(2x+3)6', '6x(3 + 2x)', '6 x (2x + 3)',
        ],
        reject: [
          '3x(4x + 6)', '6(2x + 3)', '6x(2x − 3)', 'x(12x + 18)', //
          '2 × 3x(2x + 3)', '12x² + 18x', '6xx(2x + 3)', 'x6(2x + 3)',
        ],
      );
      expectMatching(
        FactorisedAnswer([(1, 3), (1, 3)]),
        accept: ['(x + 3)²', '(x+3)^2', '(x+3)(x+3)', '(x + 3) ^ 2'],
        reject: ['(x + 3)', '(x − 3)²', '(x + 3)2', '(x + 3)²²'],
      );
    });

    test('display, order and arguments', () {
      expect(FactorisedAnswer([(2, 5)], factor: 3).display, '3(2x + 5)');
      expect(
          FactorisedAnswer([(1, 4)], timesVariable: true).display, 'x(x + 4)');
      expect(FactorisedAnswer([(1, 4)], factor: -1).display, '−(x + 4)');
      expect(FactorisedAnswer([(1, 3), (2, -1)]).display, '(2x − 1)(x + 3)');
      expect(FactorisedAnswer([(1, 3), (1, -2)]),
          FactorisedAnswer([(1, -2), (1, 3)]));
      expect(FactorisedAnswer([(1, 3)]),
          isNot(FactorisedAnswer([(1, 3), (1, 3)])));
      expect(FactorisedAnswer([(1, 3)]), isNot(FactorisedAnswer([(1, 4)])));
      for (final brackets in [
        <(int, int)>[],
        [(0, 1)],
        [(1, 0)],
        [(1, 1), (1, 2), (1, 3)],
      ]) {
        expect(() => FactorisedAnswer(brackets), throwsArgumentError);
      }
      expect(() => FactorisedAnswer([(1, 1)], factor: 0), throwsArgumentError);
    });
  });

  group('SolutionsAnswer (D100)', () {
    test('needs every solution, in any order', () {
      expectMatching(
        SolutionsAnswer([const Fraction.whole(2), const Fraction.whole(-3)]),
        accept: [
          'x = −3 or x = 2', 'x = 2 or x = -3', '2, -3', '-3,2', '2 and -3', //
          'x=2, x=-3', 'x = 2 or -3', 'X = 2; X = - 3', 'x1 = 2, x2 = -3',
          '2 or -3.', '2.0, -3',
        ],
        reject: [
          'x = 2', '2', '-3', '2, 3', '-2, 3', '2, -3, 4', '2 -3', '', //
          'or', '2 or', '2,,−3', 'y = 2 or y = −3', '±2', '±', '±-3',
        ],
      );
    });

    test('plus or minus', () {
      expectMatching(
        SolutionsAnswer([const Fraction.whole(7), const Fraction.whole(-7)]),
        accept: ['±7', 'x = ±7', 'x = ± 7', '+/-7', '+-7', '7 and −7', '7, -7'],
        reject: ['7', '-7', '±6', '7, 7'],
      );
    });

    test('one solution and fractions', () {
      expectMatching(
        SolutionsAnswer([const Fraction.whole(-6)]),
        accept: ['x = −6', '-6', '−6 or −6'],
        reject: ['6', '±6'],
      );
      expectMatching(
        SolutionsAnswer([Fraction(-3, 2), const Fraction.whole(1)]),
        accept: ['x = −3/2 or x = 1', '-1.5, 1', '1, -1 1/2', '-6/4, 1'],
        reject: ['3/2, 1', '-2/3, 1', '-1.6, 1'],
      );
      expectMatching(
        SolutionsAnswer([Fraction(1, 3), Fraction.zero]),
        accept: ['0, 1/3'],
        reject: ['0, 0.33', '0, 0.333333'],
      );
    });

    test('rounded solutions', () {
      final rounded = SolutionsAnswer(
        [Fraction(119, 100), Fraction(-450, 100)],
        decimalPlaces: 2,
      );
      expect(rounded.display, 'x = −4.50 or x = 1.19');
      expectMatching(
        rounded,
        accept: ['1.19, -4.50', '1.19 or -4.5', 'x = 1.190, x = -4.5'],
        reject: ['1.2, -4.5', '1.193, -4.5', '1.19', '119/100, -4.5'],
      );
    });

    test('arguments and equality', () {
      expect(() => SolutionsAnswer([]), throwsArgumentError);
      expect(() => SolutionsAnswer([Fraction.one, Fraction(2, 2)]),
          throwsArgumentError);
      expect(() => SolutionsAnswer([Fraction(1, 3)], decimalPlaces: 2),
          throwsArgumentError);
      expect(() => SolutionsAnswer([Fraction.one], decimalPlaces: 0),
          throwsArgumentError);
      expect(SolutionsAnswer([Fraction.one, Fraction.zero]),
          SolutionsAnswer([Fraction.zero, Fraction.one]));
      expect(SolutionsAnswer([Fraction.one]),
          isNot(SolutionsAnswer([Fraction.one], decimalPlaces: 2)));
    });
  });

  group('RatioAnswer', () {
    test('matching', () {
      expectMatching(
        RatioAnswer([2, 3]),
        accept: [
          '2:3',
          '2 : 3',
          ' 2 :3 ',
          '2 to 3',
          '2 TO 3',
          '2to3',
          '2\u22363',
          '2 \uff1a 3',
        ],
        reject: ['3:2', '4:6', '2:3:1', '2', '2/3', '2:', ':3', '2 : 3 : '],
      );
      expectMatching(
        RatioAnswer([1, 8, 4]),
        accept: ['1:8:4', '1 : 8 : 4', '1 to 8 to 4'],
        reject: ['1:8', '2:16:8', '4:8:1'],
      );
      expectMatching(
        RatioAnswer([1250, 3]),
        accept: ['1,250:3', '1250:3'],
        reject: ['125:3'],
      );
    });

    test('display and invariants', () {
      expect(RatioAnswer([2, 3]).display, '2:3');
      expect(RatioAnswer([1250, 3, 4]).display, '1,250:3:4');
      expect(() => RatioAnswer([2]), throwsArgumentError);
      expect(() => RatioAnswer([1, 2, 3, 4]), throwsArgumentError);
      expect(() => RatioAnswer([0, 2]), throwsArgumentError);
      expect(() => RatioAnswer([-1, 2]), throwsArgumentError);
      final parts = [2, 3];
      final answer = RatioAnswer(parts);
      parts[0] = 9;
      expect(answer.display, '2:3', reason: 'the parts are copied');
      expect(() => answer.parts[0] = 1, throwsUnsupportedError);
      expect(RatioAnswer([2, 3]), RatioAnswer([2, 3]));
      expect(RatioAnswer([2, 3]), isNot(RatioAnswer([3, 2])));
      expect(RatioAnswer([2, 3]), isNot(RatioAnswer([2, 3, 1])));
    });
  });

  group('MoneyAnswer', () {
    test('matching pounds and pence', () {
      expectMatching(
        MoneyAnswer(1250),
        accept: [
          '£12.50',
          '12.50',
          '12.5',
          '£12.5',
          '1250p',
          '1250 p',
          '£ 12.50'
        ],
        reject: [
          '12.505',
          '£1250',
          '1250',
          '12',
          '£12.05',
          '12.50p',
          '£-12.50'
        ],
      );
      expectMatching(
        MoneyAnswer(45),
        accept: ['£0.45', '45p', '.45', '0.45', '45'],
        reject: ['£45', '4.5', '£.4', '45c'],
      );
      expectMatching(
        MoneyAnswer(1200),
        accept: ['£12', '12', '£12.00', '1200p', '£12.0'],
        reject: ['1200', '12p'],
      );
      expectMatching(
        MoneyAnswer(125000),
        accept: ['£1,250', '£1,250.00', '1250'],
        reject: ['£1.250'],
      );
      expectMatching(
        MoneyAnswer(-350),
        accept: ['-£3.50', '\u2212£3.50', '-3.50', '-350p'],
        reject: ['£3.50'],
      );
    });

    test('other currencies', () {
      expectMatching(
        MoneyAnswer(1250, currency: 'EUR'),
        accept: ['€12.50', '12.50', '1250c'],
        reject: ['£12.50', '1250p'],
      );
      expect(MoneyAnswer(1250, currency: 'USD').display, r'$12.50');
      expect(MoneyAnswer(45, currency: 'USD').display, '45c');
      expect(() => MoneyAnswer(1, currency: 'XYZ'), throwsArgumentError);
    });

    test('display', () {
      expect(MoneyAnswer(1250).display, '£12.50');
      expect(MoneyAnswer(45).display, '45p');
      expect(MoneyAnswer(100).display, '£1.00');
      expect(MoneyAnswer(0).display, '£0.00');
      expect(MoneyAnswer(125000).display, '£1,250.00');
      expect(MoneyAnswer(-350).display, '\u2212£3.50');
    });
  });

  group('DurationAnswer', () {
    test('matching', () {
      expectMatching(
        DurationAnswer(80),
        accept: [
          '1 hour 20 minutes',
          '1 hr 20 min',
          '1h 20m',
          '1h20m',
          '1 hour and 20 minutes',
          '1 hour 20',
          '80 minutes',
          '80 mins',
          '80m',
          '80',
          '1 Hour 20 Minutes',
        ],
        reject: ['1.20', '1:20', '1 hour', '1 hour 80 minutes', '2 hours', 'm'],
      );
      expectMatching(
        DurationAnswer(120),
        accept: ['2 hours', '2h', '2 hrs', '120 minutes'],
        reject: ['2', '2 minutes', '1 hour 60 minutes'],
      );
    });

    test('display and invariants', () {
      expect(DurationAnswer(80).display, '1 hour 20 minutes');
      expect(DurationAnswer(45).display, '45 minutes');
      expect(DurationAnswer(1).display, '1 minute');
      expect(DurationAnswer(60).display, '1 hour');
      expect(DurationAnswer(121).display, '2 hours 1 minute');
      expect(DurationAnswer(0).display, '0 minutes');
      expect(() => DurationAnswer(-1), throwsArgumentError);
    });
  });

  group('ClockTimeAnswer', () {
    test('matching an afternoon time', () {
      expectMatching(
        ClockTimeAnswer.hm(15, 45),
        accept: [
          '3:45 pm',
          '3:45pm',
          '3.45pm',
          '3:45 p.m.',
          '3:45 PM',
          '15:45',
          '15.45',
          '3:45',
        ],
        reject: ['3:45 am', '03:45', '3:46 pm', '13:45 pm', '345', '3 45'],
      );
    });

    test('bare 12-hour times can be disabled', () {
      expectMatching(
        ClockTimeAnswer.hm(15, 45, acceptBare12Hour: false),
        accept: ['3:45 pm', '15:45'],
        reject: ['3:45'],
      );
    });

    test('midnight, noon and whole hours', () {
      expectMatching(
        ClockTimeAnswer(0),
        accept: ['12:00 am', '00:00', '12 am', '0:00', '12:00'],
        reject: ['12:00 pm', '24:00'],
      );
      expectMatching(
        ClockTimeAnswer.hm(12, 0),
        accept: ['12:00 pm', '12 pm', '12:00', '12pm'],
        reject: ['12:00 am', '0:00 pm'],
      );
      expectMatching(
        ClockTimeAnswer.hm(9, 5),
        accept: ['9:05 am', '09:05', '9.05', '9:05'],
        reject: ['9:5', '9:05 pm', '21:05'],
      );
    });

    test('display and invariants', () {
      expect(ClockTimeAnswer.hm(15, 45).display, '3:45 pm');
      expect(ClockTimeAnswer(0).display, '12:00 am');
      expect(ClockTimeAnswer.hm(12, 0).display, '12:00 pm');
      expect(ClockTimeAnswer.hm(9, 5).display, '9:05 am');
      expect(() => ClockTimeAnswer(-1), throwsArgumentError);
      expect(() => ClockTimeAnswer(1440), throwsArgumentError);
      expect(() => ClockTimeAnswer.hm(24, 0), throwsArgumentError);
      expect(() => ClockTimeAnswer.hm(1, 60), throwsArgumentError);
    });
  });

  group('JSON', () {
    final samples = <Answer>[
      IntegerAnswer(42),
      IntegerAnswer(-5, unit: 'g'),
      DecimalAnswer(450, 2, unit: 'kg'),
      FractionAnswer(3, 4),
      FractionAnswer(6, 8, requireSimplest: true, preferMixed: true),
      QuotientRemainderAnswer(7, 2),
      RatioAnswer([2, 3]),
      RatioAnswer([1, 8, 4]),
      LinearExpressionAnswer(3, 2),
      LinearExpressionAnswer(-1, 0, variable: 'x'),
      QuadraticExpressionAnswer(1, -5, 6),
      QuadraticExpressionAnswer(2, 0, -8, variable: 'y'),
      FactorisedAnswer([(1, 2), (3, -5)]),
      FactorisedAnswer([(2, 5)], factor: 3, timesVariable: true, variable: 'y'),
      SolutionsAnswer([Fraction(-1, 2), const Fraction.whole(3)]),
      SolutionsAnswer([Fraction(119, 100)], decimalPlaces: 2, variable: 'y'),
      MoneyAnswer(1250),
      MoneyAnswer(99, currency: 'EUR'),
      DurationAnswer(80),
      ClockTimeAnswer(945),
      ClockTimeAnswer(945, acceptBare12Hour: false),
    ];

    test('round-trips every answer type', () {
      for (final a in samples) {
        expect(Answer.fromJson(a.toJson()), a, reason: '$a');
        expect(Answer.fromJson(a.toJson()).hashCode, a.hashCode);
      }
    });

    test('type comes first and defaults are omitted', () {
      expect(IntegerAnswer(42).toJson(), {'type': 'integer', 'value': 42});
      expect(IntegerAnswer(42).toJson().keys.first, 'type');
      expect(MoneyAnswer(1).toJson(), {'type': 'money', 'minorUnits': 1});
      expect(FractionAnswer(1, 2).toJson(),
          {'type': 'fraction', 'numerator': 1, 'denominator': 2});
      expect(ClockTimeAnswer(1).toJson(),
          {'type': 'clock_time', 'minutesSinceMidnight': 1});
      expect(LinearExpressionAnswer(3, -2).toJson(), {
        'type': 'linear_expression',
        'coefficient': 3,
        'constant': -2,
      });
      expect(RatioAnswer([2, 3]).toJson(), {
        'type': 'ratio',
        'parts': [2, 3],
      });
    });

    test('ignores unknown fields', () {
      expect(
        Answer.fromJson({'type': 'integer', 'value': 3, 'future': 'field'}),
        IntegerAnswer(3),
      );
    });

    test('accepts whole doubles from web JSON decoders', () {
      expect(
          Answer.fromJson({'type': 'integer', 'value': 3.0}), IntegerAnswer(3));
    });

    test('rejects bad input with FormatException', () {
      final bad = <Map<String, dynamic>>[
        {'type': 'nope'},
        {'value': 1},
        {'type': 'integer'},
        {'type': 'integer', 'value': 1.5},
        {'type': 'integer', 'value': '1'},
        {'type': 'integer', 'value': 1, 'unit': 5},
        {'type': 'fraction', 'numerator': 1, 'denominator': 0},
        {
          'type': 'fraction',
          'numerator': 1,
          'denominator': 2,
          'preferMixed': 1
        },
        {'type': 'money', 'minorUnits': 1, 'currency': 'XYZ'},
        {'type': 'clock_time', 'minutesSinceMidnight': 2000},
        {'type': 'linear_expression', 'coefficient': 3},
        {'type': 'linear_expression', 'coefficient': 0, 'constant': 1},
        {
          'type': 'linear_expression',
          'coefficient': 3,
          'constant': 1,
          'variable': 'nn',
        },
        {'type': 'quadratic_expression', 'a': 0, 'b': 1, 'c': 1},
        {'type': 'quadratic_expression', 'a': 1, 'b': 1},
        {'type': 'factorised'},
        {'type': 'factorised', 'brackets': <Object>[]},
        {
          'type': 'factorised',
          'brackets': [
            [1, 2, 3],
          ],
        },
        {
          'type': 'factorised',
          'brackets': [
            [1, 'x'],
          ],
        },
        {'type': 'solutions', 'values': <Object>[]},
        {
          'type': 'solutions',
          'values': [
            [1, 3],
          ],
          'decimalPlaces': 2,
        },
        {'type': 'ratio'},
        {'type': 'ratio', 'parts': '2:3'},
        {
          'type': 'ratio',
          'parts': [2, '3'],
        },
        {
          'type': 'ratio',
          'parts': [2],
        },
        {
          'type': 'ratio',
          'parts': [0, 3],
        },
      ];
      for (final json in bad) {
        expect(() => Answer.fromJson(json), throwsFormatException,
            reason: '$json');
      }
    });
  });

  group('equality and display', () {
    test('different types are never equal', () {
      expect(IntegerAnswer(1), isNot(DecimalAnswer(10, 1)));
      expect(FractionAnswer(1, 1), isNot(IntegerAnswer(1)));
      expect(IntegerAnswer(1), isNot(IntegerAnswer(1, unit: 'g')));
      expect(FractionAnswer(3, 4), isNot(FractionAnswer(6, 8)));
    });

    test('displayWith uses the given strings', () {
      expect(IntegerAnswer(5).displayWith(const _Brackets()), '[5]');
      expect(IntegerAnswer(5).toString(), 'IntegerAnswer(5)');
    });
  });
}

final class _Brackets extends EnglishMathsStrings {
  const _Brackets();

  @override
  String formatInteger(int value) => '[$value]';
}
