@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/generators/expression.dart';
import 'package:test/test.dart';

void main() {
  group('Expr', () {
    const strings = EnglishMathsStrings();

    test('renders plain text and LaTeX', () {
      final e = Expr([1234, Op.plus, -38]).equals(1196);
      expect(e.plain(strings), '1,234 + (−38) = 1,196');
      expect(e.latex(strings), '1{,}234 + (-38) = 1{,}196');
    });

    test('terms, powers and brackets', () {
      final e = Expr([
        VarTerm(3),
        Op.plus,
        VarTerm(-1),
        Op.minus,
        VarTerm(1, 'y'),
        Op.equals,
        Op.open,
        PowerTerm(2, 3),
        Op.plus,
        PowerTerm(-4, 12),
        Op.close,
        Op.times,
        VarTerm(-12),
      ]);
      expect(e.plain(strings), '3x + (−x) − y = (2³ + (−4)¹²) × (−12x)');
      expect(e.latex(strings),
          '3x + (-x) - y = (2^{3} + (-4)^{12}) \\times (-12x)');
      expect(Expr([Op.open, -2, Op.close]).plain(strings), '(−2)');
      expect(() => VarTerm(0), throwsArgumentError);
      expect(() => PowerTerm(2, -1), throwsArgumentError);
      expect(Expr([PowerTerm(5, 0)]).latex(strings), '5^{0}');
      final nested = Expr([PowerTerm(2, 3, outer: 4)]);
      expect(nested.plain(strings), '(2³)⁴');
      expect(nested.latex(strings), '(2^{3})^{4}');
      expect(() => PowerTerm(2, 3, outer: -1), throwsArgumentError);
      expect(strings.formatTerm(-7, 'x'), '−7x');
      expect(strings.formatPower('10', 10), '10¹⁰');
    });

    test('square and cube roots', () {
      final e = Expr([RootTerm(1024, 2), Op.plus, RootTerm(64, 3)]);
      expect(e.plain(strings), '√1,024 + ∛64');
      expect(e.latex(strings), r'\sqrt{1{,}024} + \sqrt[3]{64}');
      expect(() => RootTerm(16, 4), throwsArgumentError);
    });

    test('money and lengths of time', () {
      final money = Expr([
        3,
        Op.times,
        const MoneyTerm(45, 'GBP'),
        Op.equals,
        const MoneyTerm(135, 'GBP'),
        Op.minus,
        const MoneyTerm(-5, 'EUR'),
      ]);
      expect(money.plain(strings), '3 × 45p = £1.35 − (−5c)');
      expect(money.latex(strings), '3 \\times 0.45 = 1.35 - (-0.05)');
      final ratio = Expr([
        RatioTerm([12, 1800]),
        Op.equals,
        RatioTerm([1, 150]),
      ]);
      expect(ratio.plain(strings), '12:1,800 = 1:150');
      expect(ratio.latex(strings), '12:1{,}800 = 1:150');
      expect(() => RatioTerm([2]), throwsArgumentError);
      expect(() => RatioTerm([2, 0]), throwsArgumentError);
      final time = Expr([DurationTerm(85), Op.plus, DurationTerm(60)]);
      expect(time.plain(strings), '1 hour 25 minutes + 1 hour');
      expect(time.latex(strings), '\\text{1 hour 25 minutes} + \\text{1 hour}');
      expect(() => DurationTerm(-1), throwsArgumentError);
      final clock = Expr([
        ClockTimeTerm(15 * 60 + 15),
        Op.plus,
        DurationTerm(60),
        Op.equals,
        ClockTimeTerm(16 * 60 + 15),
      ]);
      expect(clock.plain(strings), '3:15 pm + 1 hour = 4:15 pm');
      expect(clock.latex(strings),
          '\\text{3:15 pm} + \\text{1 hour} = \\text{4:15 pm}');
      expect(() => ClockTimeTerm(-1), throwsArgumentError);
      expect(() => ClockTimeTerm(1440), throwsArgumentError);
    });

    test('a leading negative number has no brackets', () {
      expect(Expr([-5, Op.times, 3]).plain(strings), '−5 × 3');
    });

    test('missing numbers and remainders', () {
      final e = Expr([Op.missing, Op.times, 7, Op.equals, 56]);
      expect(e.plain(strings), '? × 7 = 56');
      expect(e.latex(strings), r'\square \times 7 = 56');
      final qr = Expr([23, Op.divide, 7]).equals((3, 2));
      expect(qr.plain(strings), '23 ÷ 7 = 3 r 2');
      expect(qr.latex(strings), r'23 \div 7 = 3 \text{ r } 2');
    });

    test('rejects unsupported tokens', () {
      expect(() => Expr(['x']), throwsArgumentError);
      expect(() => Expr([1.5]), throwsArgumentError);
    });
  });

  group('FractionTerm and DecimalTerm', () {
    const en = EnglishMathsStrings();

    test('fractions in plain text and LaTeX', () {
      final e = Expr([
        FractionTerm(7, 4, mixed: true),
        Op.minus,
        FractionTerm(-1, 2),
      ]).equals(FractionTerm.of(Fraction(9, 4), mixed: true));
      expect(e.plain(en), '1 3/4 − (−1/2) = 2 1/4');
      expect(e.latex(en), r'1\frac{3}{4} - (-\frac{1}{2}) = 2\frac{1}{4}');
      expect(
        Expr([FractionTerm(8, 4, mixed: true), Op.equals, FractionTerm(2, 1)])
            .latex(en),
        '2 = 2',
      );
      expect(() => FractionTerm(1, 0), throwsArgumentError);
    });

    test('decimals in plain text and LaTeX', () {
      final e = Expr([
        DecimalTerm(123465, 2),
        Op.times,
        DecimalTerm(-5, 1),
        Op.equals,
        DecimalTerm(7, 0),
      ]);
      expect(e.plain(en), '1,234.65 × (−0.5) = 7');
      expect(e.latex(en), '1{,}234.65 \\times (-0.5) = 7');
      expect(() => DecimalTerm(5, -2), throwsArgumentError);
      final pi = Expr([
        Op.pi,
        Op.times,
        8,
        Op.equals,
        DecimalTerm(25132, 3, continues: true),
        Op.approx,
        DecimalTerm(251, 1),
      ]);
      expect(pi.plain(const EnglishMathsStrings()), 'π × 8 = 25.132… ≈ 25.1');
      expect(
        pi.latex(const EnglishMathsStrings()),
        r'\pi \times 8 = 25.132\ldots \approx 25.1',
      );
    });
  });

  group('options', () {
    test('equality, hash codes and toString', () {
      final a = OperandRanges(OperandRange(1, 5), OperandRange(2, 6));
      final b = OperandRanges(OperandRange(1, 5), OperandRange(2, 6));
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), '1-5.2-6');
      expect(OperandRange(1, 5).hashCode, OperandRange(1, 5).hashCode);
      expect(a, isNot(OperandRanges.both(OperandRange(1, 5))));

      final o1 = ArithmeticOptions(medium: a);
      final o2 = ArithmeticOptions(medium: b);
      expect(o1, o2);
      expect(o1.hashCode, o2.hashCode);
      expect(o1.toString(), 'ArithmeticOptions(m1-5.2-6)');
      expect(o1, isNot(ArithmeticOptions(hard: a)));

      final t1 = TimesTablesOptions(tables: {3}, maxFactor: 5);
      final t2 = TimesTablesOptions(tables: {3}, maxFactor: 5);
      expect(t1.hashCode, t2.hashCode);
      expect(t1.toString(), 'TimesTablesOptions(t3-m5)');
      expect(t1.tables, [3]);
      expect(() => t1.tables!.add(4), throwsUnsupportedError);
    });

    test('ranges per difficulty', () {
      final r = OperandRanges.both(OperandRange(1, 5));
      final o = ArithmeticOptions(easy: r);
      expect(o.rangesFor(Difficulty.easy), r);
      expect(o.rangesFor(Difficulty.medium), isNull);
      expect(o.rangesFor(Difficulty.hard), isNull);
    });
  });
}
