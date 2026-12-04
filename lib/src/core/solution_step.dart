import 'package:meta/meta.dart';

/// One step of a worked solution.
@immutable
final class SolutionStep {
  /// Creates a step. [explanation] must not be empty.
  SolutionStep(this.explanation, {this.expression, this.latex}) {
    if (explanation.trim().isEmpty) {
      throw ArgumentError.value(
        explanation,
        'explanation',
        'must not be empty',
      );
    }
  }

  /// Rebuilds a step from [json] produced by [toJson].
  ///
  /// Unknown fields are ignored. Throws a [FormatException] if fields are
  /// missing or have the wrong type.
  factory SolutionStep.fromJson(Map<String, dynamic> json) {
    final explanation = json['explanation'];
    final expression = json['expression'];
    final latex = json['latex'];
    if (explanation is! String ||
        (expression != null && expression is! String) ||
        (latex != null && latex is! String)) {
      throw FormatException('Invalid solution step: $json');
    }
    try {
      return SolutionStep(
        explanation,
        expression: expression as String?,
        latex: latex as String?,
      );
    } on ArgumentError catch (e) {
      throw FormatException('Invalid solution step: ${e.message}');
    }
  }

  /// A child-friendly sentence, for example "Add the ones: 7 + 8 = 15.".
  final String explanation;

  /// The calculation for this step, for example `7 + 8 = 15`, if any.
  final String? expression;

  /// [expression] as simple LaTeX, present only when LaTeX was requested.
  final String? latex;

  /// Serialises this step; `null` fields are omitted.
  Map<String, dynamic> toJson() => {
        'explanation': explanation,
        if (expression != null) 'expression': expression,
        if (latex != null) 'latex': latex,
      };

  @override
  bool operator ==(Object other) =>
      other is SolutionStep &&
      other.explanation == explanation &&
      other.expression == expression &&
      other.latex == latex;

  @override
  int get hashCode => Object.hash(explanation, expression, latex);

  @override
  String toString() => expression == null
      ? 'SolutionStep($explanation)'
      : 'SolutionStep($explanation | $expression)';
}
