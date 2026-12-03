import '../core/question_context.dart';
import '../core/solution_step.dart';
import '../l10n/maths_strings.dart';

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
  missing('?', r'\square');

  const Op(this.plain, this.latex);

  /// The symbol in plain text.
  final String plain;

  /// The symbol in LaTeX.
  final String latex;
}

/// A quotient with a remainder inside an [Expr].
typedef QuotientRemainder = (int quotient, int remainder);

/// A flat mathematical expression such as `47 + (−38) = 9`, rendered as
/// plain text through [MathsStrings] or as LaTeX.
///
/// Tokens are [int]s, [Op]s and [QuotientRemainder]s. A negative number that
/// follows an operator other than `=` is put in brackets.
final class Expr {
  /// Creates an expression from [tokens].
  Expr(this.tokens) {
    for (final t in tokens) {
      if (t is! int && t is! Op && t is! QuotientRemainder) {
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
      );

  /// The expression as LaTeX. Words (the remainder marker) come from
  /// [strings].
  String latex(MathsStrings strings) => _render(
        number: _latexNumber,
        op: (o) => o.latex,
        qr: (q, r) => '${_latexNumber(q)} '
            '\\text{ ${strings.remainderWord} } ${_latexNumber(r)}',
      );

  String _render({
    required String Function(int) number,
    required String Function(Op) op,
    required String Function(int, int) qr,
  }) {
    final parts = <String>[];
    Object? previous;
    for (final t in tokens) {
      parts.add(switch (t) {
        final int n when n < 0 && previous is Op && previous != Op.equals =>
          '(${number(n)})',
        final int n => number(n),
        final Op o => op(o),
        (final int q, final int r) => qr(q, r),
        _ => throw StateError('unreachable'),
      });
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
