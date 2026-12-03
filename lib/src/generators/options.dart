import 'package:meta/meta.dart';

import '../core/difficulty.dart';

/// The largest number an [OperandRange] may contain.
const int maxOperandValue = 999999;

/// An inclusive range of whole numbers, from [min] to [max].
@immutable
final class OperandRange {
  /// Creates a range.
  ///
  /// Throws an [ArgumentError] unless 1 ≤ [min] ≤ [max] ≤ 999,999.
  OperandRange(this.min, this.max) {
    if (min < 1 || min > maxOperandValue) {
      throw ArgumentError.value(min, 'min', 'must be 1 to $maxOperandValue');
    }
    if (max < min || max > maxOperandValue) {
      throw ArgumentError.value(
        max,
        'max',
        'must be $min (min) to $maxOperandValue',
      );
    }
  }

  /// The smallest number in the range.
  final int min;

  /// The largest number in the range.
  final int max;

  /// Whether [value] is in the range.
  bool contains(int value) => value >= min && value <= max;

  @override
  bool operator ==(Object other) =>
      other is OperandRange && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);

  @override
  String toString() => '$min-$max';
}

/// Ranges for the two numbers in a question; what each one means depends on
/// the generator (see its documentation).
@immutable
final class OperandRanges {
  /// Creates the ranges for the [first] and [second] number.
  const OperandRanges(this.first, this.second);

  /// The same [range] for both numbers.
  const OperandRanges.both(OperandRange range) : this(range, range);

  /// The range of the first number.
  final OperandRange first;

  /// The range of the second number.
  final OperandRange second;

  @override
  bool operator ==(Object other) =>
      other is OperandRanges && other.first == first && other.second == second;

  @override
  int get hashCode => Object.hash(first, second);

  @override
  String toString() => '$first.$second';
}

/// Options for the addition, subtraction, multiplication and division
/// generators: custom number ranges per difficulty (spec §7.7).
///
/// A difficulty without a custom range uses the defaults of spec §8. A
/// custom range **replaces** the difficulty's default numbers, including its
/// carrying or borrowing rule; the rules that keep questions sensible (no
/// zero operands, no `× 1` or `÷ 1` above easy, no answer equal to an operand
/// above easy) still apply.
@immutable
final class ArithmeticOptions {
  /// Creates options with custom ranges for some difficulties.
  const ArithmeticOptions({this.easy, this.medium, this.hard});

  /// The default options: every difficulty uses spec §8.
  static const ArithmeticOptions defaults = ArithmeticOptions();

  /// Custom ranges for easy questions, or `null` for the default.
  final OperandRanges? easy;

  /// Custom ranges for medium questions, or `null` for the default.
  final OperandRanges? medium;

  /// Custom ranges for hard questions, or `null` for the default.
  final OperandRanges? hard;

  /// The custom ranges for [difficulty], or `null` for the default.
  OperandRanges? rangesFor(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => easy,
        Difficulty.medium => medium,
        Difficulty.hard => hard,
      };

  /// The canonical, stable encoding of these options used in question ids:
  /// empty for the defaults, otherwise for example `e1-20.1-20_h100-999.2-9`.
  String get variant => [
        for (final d in Difficulty.values)
          if (rangesFor(d) case final r?) '${d.name[0]}$r',
      ].join('_');

  @override
  bool operator ==(Object other) =>
      other is ArithmeticOptions &&
      other.easy == easy &&
      other.medium == medium &&
      other.hard == hard;

  @override
  int get hashCode => Object.hash(easy, medium, hard);

  @override
  String toString() => 'ArithmeticOptions($variant)';
}

/// Options for the times-tables generator (spec §7.7).
///
/// Every option left `null` uses the difficulty's default from spec §8.
@immutable
final class TimesTablesOptions {
  /// Creates times-tables options.
  ///
  /// Throws an [ArgumentError] if [tables] is empty or contains a table
  /// outside 1–100, if [maxFactor] is outside 2–100, or if
  /// [missingFactorPercent] is outside 0–100.
  TimesTablesOptions({
    Set<int>? tables,
    this.maxFactor,
    this.missingFactorPercent,
  }) : tables =
            tables == null ? null : List.unmodifiable(tables.toList()..sort()) {
    final t = this.tables;
    if (t != null) {
      if (t.isEmpty) {
        throw ArgumentError.value(tables, 'tables', 'must not be empty');
      }
      if (t.first < 1 || t.last > 100) {
        throw ArgumentError.value(tables, 'tables', 'must be 1 to 100');
      }
    }
    if (maxFactor case final m? when m < 2 || m > 100) {
      throw ArgumentError.value(m, 'maxFactor', 'must be 2 to 100');
    }
    if (missingFactorPercent case final p? when p < 0 || p > 100) {
      throw ArgumentError.value(p, 'missingFactorPercent', 'must be 0 to 100');
    }
  }

  /// The default options: every difficulty uses spec §8.
  static final TimesTablesOptions defaults = TimesTablesOptions();

  /// The tables to practise, in increasing order, or `null` for the
  /// difficulty's default.
  final List<int>? tables;

  /// The largest number each table is multiplied by, or `null` for the
  /// difficulty's default (10 for easy and medium, 12 for hard).
  final int? maxFactor;

  /// The percentage of missing-factor questions (`7 × ? = 56`), or `null`
  /// for the difficulty's default (0 for easy and medium, 40 for hard).
  /// Stored as a whole percentage so no `double` affects generation.
  final int? missingFactorPercent;

  /// The canonical, stable encoding of these options used in question ids:
  /// empty for the defaults, otherwise for example `t7.8-m12-r50`.
  String get variant => [
        if (tables case final t?) 't${t.join('.')}',
        if (maxFactor case final m?) 'm$m',
        if (missingFactorPercent case final p?) 'r$p',
      ].join('-');

  @override
  bool operator ==(Object other) =>
      other is TimesTablesOptions && other.variant == variant;

  @override
  int get hashCode => variant.hashCode;

  @override
  String toString() => 'TimesTablesOptions($variant)';
}
