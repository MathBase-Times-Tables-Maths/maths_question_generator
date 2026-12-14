import 'package:meta/meta.dart';

import '../core/difficulty.dart';
import '../core/seeded_random.dart';
import '../l10n/maths_strings.dart';
import 'word_problem_data.dart';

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

/// The groups of hard word problems (spec §8, D48).
enum WordContext {
  /// Buying things: change from a note, or the total of two items.
  money('m'),

  /// Clock times and lengths of time.
  time('t'),

  /// Mass, volume and length, with a unit conversion.
  measures('s');

  const WordContext(this.code);

  /// The letter used for this context in variants.
  final String code;
}

/// An extra thing to count in word problems (spec D51), such as
/// `WordItem('kite', 'kites')`.
///
/// Give a price range in minor units (pence) to use it in money questions
/// too; prices are then whole multiples of 5p where the range allows.
@immutable
final class WordItem {
  /// Creates an item with its [singular] and [plural] names and, for money
  /// questions, an optional price range from [minPrice] to [maxPrice] in
  /// minor units.
  ///
  /// Throws an [ArgumentError] if a name is not 1–30 letters, spaces,
  /// hyphens and apostrophes starting with a letter, if only one price is
  /// given, or if the prices are not 1 to 999 with [minPrice] ≤
  /// [maxPrice] (so two always cost less than the largest note, 20 major
  /// units).
  WordItem(this.singular, this.plural, {this.minPrice, this.maxPrice}) {
    checkWordName(singular, 'singular');
    checkWordName(plural, 'plural');
    if ((minPrice == null) != (maxPrice == null)) {
      throw ArgumentError('Give both minPrice and maxPrice, or neither');
    }
    if (minPrice case final min?) {
      final max = maxPrice!;
      if (min < 1 || max > 999 || min > max) {
        throw ArgumentError.value(
          '$min–$max',
          'minPrice/maxPrice',
          'must be 1 to 999 with minPrice ≤ maxPrice',
        );
      }
    }
  }

  /// The name of one, such as `kite`.
  final String singular;

  /// The name of several, such as `kites`.
  final String plural;

  /// The lowest price in minor units, or `null` if the item is not sold.
  final int? minPrice;

  /// The highest price in minor units, or `null` if the item is not sold.
  final int? maxPrice;

  /// The canonical form used in the options fingerprint.
  String get canonical =>
      '$singular|$plural|${minPrice ?? ''}|${maxPrice ?? ''}';

  @override
  bool operator ==(Object other) =>
      other is WordItem && other.canonical == canonical;

  @override
  int get hashCode => canonical.hashCode;

  @override
  String toString() => 'WordItem($canonical)';
}

final RegExp _wordName =
    RegExp(r"^\p{L}[\p{L}\p{M} '\-]{0,29}$", unicode: true);

/// Throws an [ArgumentError] (naming [argument]) unless [name] is 1–30
/// letters (with any accents or other combining marks), spaces, hyphens and
/// apostrophes, starting with a letter and not ending with a space (spec
/// D51).
void checkWordName(String name, String argument) {
  if (!_wordName.hasMatch(name) || name.endsWith(' ')) {
    throw ArgumentError.value(
      name,
      argument,
      'must be 1–30 letters, spaces, hyphens and apostrophes',
    );
  }
}

/// Options for the word-problems generator (spec §7.7, D25, D49, D51).
@immutable
final class WordProblemsOptions {
  /// Creates word-problem options.
  ///
  /// [currency] is an ISO 4217 code supported by `MoneyAnswer`. [contexts]
  /// chooses the groups of hard questions (all by default; easy and medium
  /// are always counting stories). [extraNames] and [extraItems] are added
  /// to the built-in names and items.
  ///
  /// Throws an [ArgumentError] for an unsupported currency, empty
  /// [contexts], an invalid name, or a name or item given twice or already
  /// built in (ignoring case).
  WordProblemsOptions({
    this.currency = 'GBP',
    Set<WordContext>? contexts,
    List<String> extraNames = const [],
    List<WordItem> extraItems = const [],
  })  : contexts = List.unmodifiable(
          (contexts ?? WordContext.values.toSet()).toList()
            ..sort((a, b) => a.index.compareTo(b.index)),
        ),
        extraNames = List.unmodifiable([...extraNames]..sort()),
        extraItems = List.unmodifiable(
          <WordItem>[...extraItems]
            ..sort((a, b) => a.canonical.compareTo(b.canonical)),
        ) {
    if (!EnglishMathsStrings.currencySymbols.containsKey(currency)) {
      throw ArgumentError.value(
        currency,
        'currency',
        'must be one of '
            '${EnglishMathsStrings.currencySymbols.keys.join(', ')}',
      );
    }
    if (this.contexts.isEmpty) {
      throw ArgumentError.value(contexts, 'contexts', 'must not be empty');
    }
    final names = {for (final n in builtInWordNames) n.toLowerCase()};
    for (final name in this.extraNames) {
      checkWordName(name, 'extraNames');
      if (!names.add(name.toLowerCase())) {
        throw ArgumentError.value(name, 'extraNames', 'is already a name');
      }
    }
    final builtIn = {
      for (final key in builtInItemKeys)
        for (final word in [
          const EnglishMathsStrings().itemNoun(key).singular,
          const EnglishMathsStrings().itemNoun(key).plural,
        ])
          word.toLowerCase(),
    };
    final items = <String>{};
    for (final item in this.extraItems) {
      if (builtIn.contains(item.singular.toLowerCase()) ||
          builtIn.contains(item.plural.toLowerCase())) {
        throw ArgumentError.value(
          item.singular,
          'extraItems',
          'is already a built-in item',
        );
      }
      if (!items.add(item.singular.toLowerCase()) ||
          !items.add(item.plural.toLowerCase())) {
        throw ArgumentError.value(
          item.singular,
          'extraItems',
          'is given twice',
        );
      }
    }
  }

  /// The default options.
  static final WordProblemsOptions defaults = WordProblemsOptions();

  /// The currency of money answers.
  final String currency;

  /// The groups of hard questions, in [WordContext] order.
  final List<WordContext> contexts;

  /// Names added to the built-in ones, sorted.
  final List<String> extraNames;

  /// Items added to the built-in ones, in canonical order.
  final List<WordItem> extraItems;

  /// The canonical, stable encoding of these options used in question ids:
  /// empty for the defaults, otherwise for example `ceur-xmt-n1a2b3c4d`.
  /// Names and items enter as FNV-1a fingerprints (D25).
  String get variant => [
        if (currency != 'GBP') 'c${currency.toLowerCase()}',
        if (contexts.length != WordContext.values.length)
          'x${contexts.map((c) => c.code).join()}',
        if (extraNames.isNotEmpty) 'n${_fingerprint(extraNames)}',
        if (extraItems.isNotEmpty)
          'i${_fingerprint([for (final i in extraItems) i.canonical])}',
      ].join('-');

  static String _fingerprint(List<String> parts) =>
      fnv1a32(parts.join('\u0000')).toRadixString(16).padLeft(8, '0');

  @override
  bool operator ==(Object other) =>
      other is WordProblemsOptions &&
      other.variant == variant &&
      _sameNames(other) &&
      _sameItems(other);

  bool _sameNames(WordProblemsOptions other) =>
      other.extraNames.join('\u0000') == extraNames.join('\u0000');

  bool _sameItems(WordProblemsOptions other) =>
      other.extraItems.map((i) => i.canonical).join('\u0000') ==
      extraItems.map((i) => i.canonical).join('\u0000');

  @override
  int get hashCode => variant.hashCode;

  @override
  String toString() => 'WordProblemsOptions($variant)';
}

/// Options for the ratio generator (spec D79).
@immutable
final class RatioOptions {
  /// Creates ratio options.
  ///
  /// [currency] is an ISO 4217 code supported by `MoneyAnswer`, used for
  /// the money in sharing questions. Throws an [ArgumentError] for an
  /// unsupported currency.
  RatioOptions({this.currency = 'GBP'}) {
    if (!EnglishMathsStrings.currencySymbols.containsKey(currency)) {
      throw ArgumentError.value(
        currency,
        'currency',
        'must be one of '
            '${EnglishMathsStrings.currencySymbols.keys.join(', ')}',
      );
    }
  }

  /// The default options.
  static final RatioOptions defaults = RatioOptions();

  /// The currency of money answers.
  final String currency;

  /// The canonical, stable encoding of these options used in question ids:
  /// empty for the defaults, otherwise for example `ceur`.
  String get variant => currency == 'GBP' ? '' : 'c${currency.toLowerCase()}';

  @override
  bool operator ==(Object other) =>
      other is RatioOptions && other.currency == currency;

  @override
  int get hashCode => currency.hashCode;

  @override
  String toString() => 'RatioOptions($variant)';
}
