import '../core/question_context.dart';
import '../core/solution_step.dart';
import '../l10n/maths_strings.dart';
import '../utils/fraction.dart';

/// Operators an [Expr] can contain.
enum Op {
  /// Addition.
  plus('+', '+'),

  /// Subtraction.
  minus('\u2212', '-'),

  /// Multiplication.
  times('\u00d7', r'\times'),

  /// Division.
  divide('\u00f7', r'\div'),

  /// Equals.
  equals('=', '='),

  /// A missing number.
  missing('?', r'\square'),

  /// An opening bracket.
  open('(', '('),

  /// A closing bracket.
  close(')', ')'),

  /// π.
  pi('π', r'\pi'),

  /// Approximately equals, after rounding.
  approx('≈', r'\approx');

  const Op(this.plain, this.latex);

  /// The symbol in plain text.
  final String plain;

  /// The symbol in LaTeX.
  final String latex;
}

/// A quotient with a remainder inside an [Expr].
typedef QuotientRemainder = (int quotient, int remainder);

/// A fraction inside an [Expr], written exactly as given (not simplified),
/// so steps can show forms such as `6/8` before simplifying.
final class FractionTerm {
  /// Creates the fraction [numerator]/[denominator]; when [mixed] is true
  /// and it is improper, it is written as a mixed number.
  FractionTerm(this.numerator, this.denominator, {this.mixed = false}) {
    if (denominator <= 0) {
      throw ArgumentError.value(denominator, 'denominator', 'must be > 0');
    }
  }

  /// The simplified [fraction], written as a mixed number when [mixed].
  FractionTerm.of(Fraction fraction, {bool mixed = false})
      : this(fraction.numerator, fraction.denominator, mixed: mixed);

  /// The numerator; carries the sign.
  final int numerator;

  /// The denominator; always positive.
  final int denominator;

  /// Whether an improper fraction is written as a mixed number.
  final bool mixed;

  /// Whether the fraction is negative.
  bool get isNegative => numerator < 0;

  String _latex() {
    final sign = numerator < 0 ? '-' : '';
    final n = numerator.abs();
    if (denominator == 1) return '$sign$n';
    if (mixed && n > denominator) {
      final rest = n % denominator;
      final whole = n ~/ denominator;
      return rest == 0
          ? '$sign$whole'
          : '$sign$whole\\frac{$rest}{$denominator}';
    }
    return '$sign\\frac{$n}{$denominator}';
  }
}

/// A term such as `3x` or `3x²` inside an [Expr]: [coefficient] times
/// [variable], squared when [squared].
final class VarTerm {
  /// Creates the term [coefficient][variable]; the coefficient is not 0.
  VarTerm(this.coefficient, [this.variable = 'x', this.squared = false]) {
    if (coefficient == 0) {
      throw ArgumentError.value(coefficient, 'coefficient', 'must not be 0');
    }
  }

  /// The number in front of the variable; carries the sign.
  final int coefficient;

  /// The variable, such as `x`.
  final String variable;

  /// Whether the variable is squared, as in `3x²`.
  final bool squared;
}

/// A product with brackets inside an [Expr], such as `3(2x + 5)`,
/// `2x(x − 4)` or `(x + 2)(x − 3)`. A bracket that comes twice is written
/// once, squared, unless [writtenOut].
final class ProductTerm {
  /// Creates [factor] (times [variable] when [timesVariable]) times each of
  /// the [brackets], which hold the number of [variable]s and the constant.
  ProductTerm(
    this.brackets, {
    this.factor = 1,
    this.timesVariable = false,
    this.variable = 'x',
    this.writtenOut = false,
  }) {
    if (factor == 0) {
      throw ArgumentError.value(factor, 'factor', 'must not be 0');
    }
  }

  /// The brackets: `(2, 5)` is `(2x + 5)`.
  final List<(int coefficient, int constant)> brackets;

  /// The number in front; carries the sign.
  final int factor;

  /// Whether the variable is in front of the brackets too.
  final bool timesVariable;

  /// The variable, such as `x`.
  final String variable;

  /// Whether a bracket that comes twice is written twice.
  final bool writtenOut;

  String _latex() {
    final front = timesVariable
        ? switch (factor) {
            1 => variable,
            -1 => '-$variable',
            _ => '$factor$variable',
          }
        : switch (factor) { 1 => '', -1 => '-', _ => '$factor' };
    String bracket((int, int) b) {
      final (a, c) = b;
      final term = switch (a) {
        1 => variable,
        -1 => '-$variable',
        _ => '$a$variable',
      };
      if (a < 0 && c > 0) return '($c - ${term.substring(1)})';
      return c == 0 ? '($term)' : '($term ${c < 0 ? '-' : '+'} ${c.abs()})';
    }

    if (!writtenOut && brackets.length == 2 && brackets[0] == brackets[1]) {
      return '$front${bracket(brackets[0])}^{2}';
    }
    return '$front${brackets.map(bracket).join()}';
  }
}

/// The square or cube root of a whole number inside an [Expr], such as
/// `√81` or `∛64`.
final class RootTerm {
  /// Creates the [degree]th root (2 or 3) of [number].
  RootTerm(this.number, this.degree) {
    if (degree != 2 && degree != 3) {
      throw ArgumentError.value(degree, 'degree', 'must be 2 or 3');
    }
  }

  /// The number under the root sign.
  final int number;

  /// 2 for a square root, 3 for a cube root.
  final int degree;
}

/// A whole number to a power inside an [Expr], such as `3²`. A negative
/// base is written in brackets: `(−2)²`.
final class PowerTerm {
  /// Creates [base] to the power [exponent] (at least 0), all to the power
  /// [outer] when given, such as `(2³)⁴`.
  PowerTerm(this.base, this.exponent, {this.outer}) {
    if (exponent < 0) {
      throw ArgumentError.value(exponent, 'exponent', 'must be at least 0');
    }
    if (outer case final o? when o < 0) {
      throw ArgumentError.value(o, 'outer', 'must be at least 0');
    }
  }

  /// The base.
  final int base;

  /// The exponent.
  final int exponent;

  /// The power the whole term is raised to, or `null`.
  final int? outer;
}

/// A decimal number inside an [Expr], stored as [scaledValue] /
/// 10^[decimalPlaces] so no `double` is involved (for example an amount of
/// money in pounds, `4.35`).
final class DecimalTerm {
  /// Creates the decimal [scaledValue] / 10^[decimalPlaces], followed by
  /// "…" when it [continues] (a value cut off, such as π × 8 = 25.132…).
  ///
  /// Throws an [ArgumentError] if [decimalPlaces] is negative.
  DecimalTerm(this.scaledValue, this.decimalPlaces, {this.continues = false}) {
    if (decimalPlaces < 0) {
      throw ArgumentError.value(decimalPlaces, 'decimalPlaces', 'must be >= 0');
    }
  }

  /// The value times 10^[decimalPlaces].
  final int scaledValue;

  /// The number of digits after the decimal point.
  final int decimalPlaces;

  /// Whether more digits follow, shown as "…".
  final bool continues;
}

/// An amount of money inside an [Expr], in [minorUnits] of [currency]:
/// written like `£1.45` or `45p` in plain text and as a decimal in LaTeX.
final class MoneyTerm {
  /// Creates the amount [minorUnits] (pence for GBP) in [currency].
  const MoneyTerm(this.minorUnits, this.currency);

  /// The amount in minor units.
  final int minorUnits;

  /// The ISO 4217 currency code.
  final String currency;
}

/// A ratio inside an [Expr], such as `2:3`.
final class RatioTerm {
  /// Creates a ratio of positive [parts].
  RatioTerm(List<int> parts) : parts = List.unmodifiable(parts) {
    if (parts.length < 2 || parts.any((p) => p <= 0)) {
      throw ArgumentError.value(parts, 'parts', 'must be 2 or more positive');
    }
  }

  /// The parts, in order.
  final List<int> parts;
}

/// A length of time inside an [Expr], such as `1 hour 25 minutes`; words
/// come from [MathsStrings] (in `\text{…}` in LaTeX).
final class DurationTerm {
  /// Creates a length of [minutes], which must not be negative.
  DurationTerm(this.minutes) {
    if (minutes < 0) {
      throw ArgumentError.value(minutes, 'minutes', 'must not be negative');
    }
  }

  /// The length in minutes.
  final int minutes;
}

/// A time of day inside an [Expr], such as `3:15 pm`; written by
/// [MathsStrings] (in `\\text{…}` in LaTeX).
final class ClockTimeTerm {
  /// Creates the time [minutesSinceMidnight] (0 to 1439).
  ClockTimeTerm(this.minutesSinceMidnight) {
    if (minutesSinceMidnight < 0 || minutesSinceMidnight > 1439) {
      throw ArgumentError.value(
        minutesSinceMidnight,
        'minutesSinceMidnight',
        'must be 0 to 1439',
      );
    }
  }

  /// Minutes since midnight.
  final int minutesSinceMidnight;
}

/// A flat mathematical expression such as `47 + (−38) = 9`, rendered as
/// plain text through [MathsStrings] or as LaTeX.
///
/// Tokens are [int]s, [Op]s, [QuotientRemainder]s, [FractionTerm]s,
/// [DecimalTerm]s, [VarTerm]s, [ProductTerm]s, [PowerTerm]s, [RootTerm]s, [MoneyTerm]s, [DurationTerm]s
/// and [ClockTimeTerm]s. A negative number that
/// follows an operator other than `=` or `(` is put in brackets. Brackets
/// ([Op.open], [Op.close]) are written without spaces inside them.
final class Expr {
  /// Creates an expression from [tokens].
  Expr(this.tokens) {
    for (final t in tokens) {
      if (t is! int &&
          t is! Op &&
          t is! QuotientRemainder &&
          t is! FractionTerm &&
          t is! DecimalTerm &&
          t is! VarTerm &&
          t is! ProductTerm &&
          t is! PowerTerm &&
          t is! RootTerm &&
          t is! MoneyTerm &&
          t is! RatioTerm &&
          t is! DurationTerm &&
          t is! ClockTimeTerm) {
        throw ArgumentError.value(t, 'tokens', 'unsupported token');
      }
    }
  }

  /// The tokens.
  final List<Object> tokens;

  /// Returns this expression followed by `=` and [result].
  Expr equals(Object result) => Expr([...tokens, Op.equals, result]);

  /// The expression as plain text, with numbers formatted by [strings].
  String plain(MathsStrings strings) => _render(
        number: strings.formatInteger,
        op: (o) => o.plain,
        qr: (q, r) => strings.formatQuotientRemainder(q, r),
        fraction: (f) => strings.formatFraction(
          f.numerator,
          f.denominator,
          mixed: f.mixed,
        ),
        decimal: (x) {
          final text = strings.formatDecimal(x.scaledValue, x.decimalPlaces);
          return x.continues ? strings.unroundedValue(text) : text;
        },
        term: (t) => strings.formatTerm(
          t.coefficient,
          t.squared ? strings.formatPower(t.variable, 2) : t.variable,
        ),
        product: (p) => strings.formatProduct(
          p.brackets,
          factor: p.factor,
          timesVariable: p.timesVariable,
          variable: p.variable,
          writtenOut: p.writtenOut,
        ),
        power: (p) => _outer(
            p,
            strings.formatPower(
              p.base < 0
                  ? '(${strings.formatInteger(p.base)})'
                  : strings.formatInteger(p.base),
              p.exponent,
            ),
            strings.formatPower),
        root: (r) =>
            strings.formatRoot(strings.formatInteger(r.number), r.degree),
        money: (m) => strings.formatMoney(m.minorUnits, m.currency),
        ratio: (r) => strings.formatRatio(r.parts),
        duration: (d) => strings.formatDuration(d.minutes),
        clock: (c) => strings.formatClockTime(c.minutesSinceMidnight),
      );

  /// The expression as LaTeX. Words (the remainder marker) come from
  /// [strings].
  String latex(MathsStrings strings) => _render(
        number: _latexNumber,
        op: (o) => o.latex,
        qr: (q, r) => '${_latexNumber(q)} '
            '\\text{ ${strings.remainderWord} } ${_latexNumber(r)}',
        fraction: (f) => f._latex(),
        decimal: (x) =>
            x.continues ? '${_latexDecimal(x)}\\ldots' : _latexDecimal(x),
        term: (t) {
          final shown = t.squared ? '${t.variable}^{2}' : t.variable;
          return switch (t.coefficient) {
            1 => shown,
            -1 => '-$shown',
            _ => '${_latexNumber(t.coefficient)}$shown',
          };
        },
        product: (p) => p._latex(),
        power: (p) => _outer(
            p,
            p.base < 0
                ? '(${_latexNumber(p.base)})^{${p.exponent}}'
                : '${_latexNumber(p.base)}^{${p.exponent}}',
            (base, e) => '$base^{$e}'),
        root: (r) => '\\sqrt${r.degree == 3 ? '[3]' : ''}'
            '{${_latexNumber(r.number)}}',
        money: (m) => _latexDecimal(DecimalTerm(m.minorUnits, 2)),
        ratio: (r) => r.parts.map(_latexNumber).join(':'),
        duration: (d) => '\\text{${strings.formatDuration(d.minutes)}}',
        clock: (c) =>
            '\\text{${strings.formatClockTime(c.minutesSinceMidnight)}}',
      );

  /// [shown], the term without [PowerTerm.outer], raised to it if given.
  static String _outer(
    PowerTerm term,
    String shown,
    String Function(String base, int exponent) format,
  ) =>
      switch (term.outer) {
        null => shown,
        final outer => format('($shown)', outer),
      };

  String _render({
    required String Function(int) number,
    required String Function(Op) op,
    required String Function(int, int) qr,
    required String Function(FractionTerm) fraction,
    required String Function(DecimalTerm) decimal,
    required String Function(VarTerm) term,
    required String Function(ProductTerm) product,
    required String Function(PowerTerm) power,
    required String Function(RootTerm) root,
    required String Function(MoneyTerm) money,
    required String Function(RatioTerm) ratio,
    required String Function(DurationTerm) duration,
    required String Function(ClockTimeTerm) clock,
  }) {
    final parts = <String>[];
    Object? previous;
    for (final t in tokens) {
      final text = switch (t) {
        final int n => number(n),
        final Op o => op(o),
        (final int q, final int r) => qr(q, r),
        final FractionTerm f => fraction(f),
        final DecimalTerm x => decimal(x),
        final VarTerm v => term(v),
        final ProductTerm p => product(p),
        final PowerTerm p => power(p),
        final RootTerm r => root(r),
        final MoneyTerm m => money(m),
        final RatioTerm r => ratio(r),
        final DurationTerm d => duration(d),
        final ClockTimeTerm c => clock(c),
        _ => throw StateError('unreachable'),
      };
      final negative = switch (t) {
        final int n => n < 0,
        final FractionTerm f => f.isNegative,
        final DecimalTerm x => x.scaledValue < 0,
        final VarTerm v => v.coefficient < 0,
        final ProductTerm p => p.factor < 0,
        final MoneyTerm m => m.minorUnits < 0,
        _ => false,
      };
      final bracketed = negative &&
              previous is Op &&
              previous != Op.equals &&
              previous != Op.open
          ? '($text)'
          : text;
      // No space after an opening bracket or before a closing one.
      if (parts.isNotEmpty && (previous == Op.open || t == Op.close)) {
        parts.last = '${parts.last}$bracketed';
      } else {
        parts.add(bracketed);
      }
      previous = t;
    }
    return parts.join(' ');
  }

  static String _latexNumber(int n) {
    final digits = n.abs().toString();
    final buffer = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('{,}');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static String _latexDecimal(DecimalTerm x) {
    if (x.decimalPlaces == 0) return _latexNumber(x.scaledValue);
    final digits =
        x.scaledValue.abs().toString().padLeft(x.decimalPlaces + 1, '0');
    final split = digits.length - x.decimalPlaces;
    final whole = _latexNumber(int.parse(digits.substring(0, split)));
    return '${x.scaledValue < 0 ? '-' : ''}$whole.${digits.substring(split)}';
  }
}

/// Collects the worked steps of one question.
final class StepWriter {
  /// Creates a writer for the question being built in [ctx].
  StepWriter(this.ctx);

  /// The context of the question.
  final QuestionContext ctx;

  /// The steps written so far.
  final List<SolutionStep> steps = [];

  /// The strings in use.
  MathsStrings get strings => ctx.strings;

  /// Formats [n] with the strings in use.
  String n(int value) => strings.formatInteger(value);

  /// Adds a step explained by [explanation], showing [expr] if given.
  void add(String explanation, [Expr? expr]) => steps.add(
        SolutionStep(
          explanation,
          expression: expr?.plain(strings),
          latex: ctx.includeLatex ? expr?.latex(strings) : null,
        ),
      );

  /// Adds the closing "So …" step for [equation].
  void so(Expr equation) =>
      add(strings.stepSo(equation.plain(strings)), equation);
}
