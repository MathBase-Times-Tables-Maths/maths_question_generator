/// Lenient parsing of what a learner types, used by `Answer.matches`.
///
/// English-only in v1 (spec §6.3). Numbers are parsed exactly from their
/// digits; `double` is never used, so matching is identical on every platform.
library;

/// The longest run of digits accepted in one number. Longer input is
/// rejected rather than risking precision loss on the web.
const int _maxDigits = 15;

/// Lower-cases [input], trims it, turns every run of whitespace (including
/// non-breaking spaces) into a single space, maps Unicode minus and dashes to
/// `-`, and removes a space after a leading sign.
String normaliseInput(String input) => input
    .toLowerCase()
    .replaceAll(RegExp('[\u2212\u2013\u2014]'), '-')
    .replaceAll(RegExp('[\\s\u00a0\u202f]+'), ' ')
    .trim()
    // A space typed after a leading sign ("- 5") is not meaningful.
    .replaceFirstMapped(RegExp(r'^([+-]) '), (m) => m.group(1)!);

final RegExp _plainInt = RegExp(r'^[+-]?\d+$');
final RegExp _commaInt = RegExp(r'^[+-]?\d{1,3}(,\d{3})+$');
final RegExp _spaceInt = RegExp(r'^[+-]?\d{1,3}( \d{3})+$');

/// Parses a whole number such as `42`, `+42`, `-5`, `1,250` or `1 250`.
///
/// Returns `null` for anything else, including decimals such as `42.0` (see
/// [stripZeroDecimals]).
int? parseInteger(String text) {
  if (!_plainInt.hasMatch(text) &&
      !_commaInt.hasMatch(text) &&
      !_spaceInt.hasMatch(text)) {
    return null;
  }
  final cleaned = text.replaceAll(RegExp('[, +]'), '');
  if (cleaned.replaceAll('-', '').length > _maxDigits) return null;
  return int.parse(cleaned);
}

final RegExp _decimal =
    RegExp(r'^([+-]?)(\d{1,3}(?:,\d{3})+|\d*)(?:\.(\d+))?$');
final RegExp _nonZeroDigit = RegExp('[1-9]');

/// Parses a decimal number such as `4.5`, `-0.25`, `.5` or `1,250.75`
/// exactly, with no rounding (D85).
///
/// Returns the value scaled by 10^[decimalPlaces] (for example `4.5` with 2
/// places gives 450), or `null` if [text] is not a number or has a non-zero
/// digit beyond [decimalPlaces] places (`4.574` with 2 places; `4.570` is
/// fine).
int? parseScaledDecimal(String text, int decimalPlaces) {
  final match = _decimal.firstMatch(text);
  if (match == null) return null;
  final negative = match.group(1) == '-';
  final whole = match.group(2)!.replaceAll(',', '');
  var fraction = match.group(3) ?? '';
  if (whole.isEmpty && fraction.isEmpty) return null;
  if (whole.length + decimalPlaces > _maxDigits) return null;
  if (fraction.length > decimalPlaces) {
    // More precise than the answer: only extra zeros are the same value,
    // however many there are.
    if (fraction.substring(decimalPlaces).contains(_nonZeroDigit)) {
      return null;
    }
    fraction = fraction.substring(0, decimalPlaces);
  }
  final kept = fraction.padRight(decimalPlaces, '0');
  final scaled = int.parse('${whole.isEmpty ? '0' : whole}$kept');
  return negative ? -scaled : scaled;
}

/// Other ways learners write a unit, by normalised unit: `°C` may be typed
/// as `C`, `°` or `degrees` (D77). Longer forms come first.
const Map<String, List<String>> _unitAliases = {
  '°c': ['°c', 'degrees c', 'degrees', '°', 'c'],
  // Angles (D84).
  // `º` (the ordinal sign, Option+0 on a Mac) and `˚` (a ring above) are
  // often typed for the degree sign.
  '°': ['degrees', 'degree', 'degs', 'deg', '°', 'º', '˚'],
  // Times (D93); longer spellings first.
  'min': ['minutes', 'minute', 'mins', 'min'],
  's': ['seconds', 'second', 'secs', 'sec', 's'],
  // Lengths and areas (D82); longer spellings first.
  'cm': [
    'centimetres',
    'centimeters',
    'centimetre',
    'centimeter',
    'cms',
    'cm',
  ],
  'm': [
    'metres',
    'meters',
    'metre',
    'meter',
    'm',
  ],
  'cm²': [
    'square centimetres',
    'square centimeters',
    'square centimetre',
    'square centimeter',
    'sq centimetres',
    'sq centimeters',
    'sq centimetre',
    'sq centimeter',
    'square cm',
    'sq. cm',
    'sq.cm',
    'sq cm',
    'sqcm',
    'cm sq',
    'cm ^2',
    'cm²',
    'cm^2',
    'cm2',
  ],
  'm²': [
    'square metres',
    'square meters',
    'square metre',
    'square meter',
    'sq metres',
    'sq meters',
    'sq metre',
    'sq meter',
    'square m',
    'sq. m',
    'sq.m',
    'sq m',
    'sqm',
    'm sq',
    'm ^2',
    'm²',
    'm^2',
    'm2',
  ],
};

/// Removes an optional [unit] suffix (case-insensitive) from already
/// normalised [text]. Returns the remaining number text, or `null` if the text
/// carries some other unit.
///
/// When [unit] is `null`, text containing any letters or `%` is rejected.
String? stripUnit(String text, String? unit) {
  var rest = text;
  if (unit != null) {
    final u = normaliseInput(unit);
    for (final suffix in _unitAliases[u] ?? [u]) {
      if (rest.endsWith(suffix)) {
        rest = rest.substring(0, rest.length - suffix.length).trimRight();
        break;
      }
    }
  }
  if (RegExp(r'[a-z%£$€]').hasMatch(rest)) return null;
  return rest;
}

// No lookbehind: Safari before 16.4 does not support it.
final RegExp _zeroDecimals = RegExp(r'^(.*\d)\.0+$');

/// Removes decimal places that are all zeros from [text], so that `16.0`
/// is read as the whole number `16` (D89). `16.5` is left as it is.
String stripZeroDecimals(String text) =>
    _zeroDecimals.firstMatch(text)?.group(1) ?? text;

/// The names of what the built-in questions ask for, which a learner may
/// write before `=` (D89).
const List<String> _quantityNames = [
  'highest common factor',
  'lowest common multiple',
  'hcf',
  'lcm',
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
];

final RegExp _equationPrefix =
    RegExp('^(?:[a-z]|${_quantityNames.join('|')}) ?= ?');

/// Removes an equation prefix such as `x = `, `y=` or `mean = ` from
/// normalised [text].
String stripEquationPrefix(String text) =>
    text.replaceFirst(_equationPrefix, '');

const String _superscripts = '⁰¹²³⁴⁵⁶⁷⁸⁹';

final RegExp _typedPower = RegExp(
  '^(?:= ?)?([0-9, ]*[0-9]) ?'
  '(?:(?:\\^|\\*\\*|to the power(?: of)?) ?([0-9]+)|([$_superscripts]+))\$',
);

/// Parses a power typed as `2^7`, `2**7`, `2⁷` or `2 to the power of 7` in
/// normalised [text] into its base and exponent, or returns `null` (D91).
(int, int)? parsePower(String text) {
  final match = _typedPower.firstMatch(text);
  if (match == null) return null;
  final base = parseInteger(match[1]!);
  final exponent = parseInteger(
    match[2] ??
        [for (final c in match[3]!.split('')) _superscripts.indexOf(c)].join(),
  );
  return base == null || exponent == null ? null : (base, exponent);
}

final RegExp _ordinal = RegExp(r'^(?:the )?(\d+) ?(st|nd|rd|th)(?: term)?$');
final RegExp _termNumber = RegExp(r'^(?:term|position) ?(\d+)$');

/// Parses a position typed as `20th`, `the 20th`, `20th term`, `term 20` or
/// `position 20` in normalised [text], or returns `null` (D96). The ending must be the right
/// one: `22th` is not accepted.
int? parseOrdinal(String text) {
  if (_termNumber.firstMatch(text) case final m?) return parseInteger(m[1]!);
  final match = _ordinal.firstMatch(text);
  if (match == null) return null;
  final number = parseInteger(match[1]!);
  return number != null && match[2] == ordinalSuffix(number) ? number : null;
}

/// The English ending of [number] as an ordinal: `st`, `nd`, `rd` or `th`.
String ordinalSuffix(int number) => switch ((number % 100, number % 10)) {
      (11 || 12 || 13, _) => 'th',
      (_, 1) => 'st',
      (_, 2) => 'nd',
      (_, 3) => 'rd',
      _ => 'th',
    };

/// What a learner may write before a rule such as `3n + 2`.
final RegExp _rulePrefix = RegExp(
  r'^(?:the )?(?:(?:nth|n-th) term|rule|[tua] ?(?:_?n|\(n\))) ?(?:=|:|is) ?',
);

const String _number = r'\d(?:[\d, ]*\d)?';

/// Parses an expression with one [variable] and at most one other number,
/// such as `3n + 2`, `2+3n`, `3 × n + 2`, `n` or `23 - 3n`, in normalised
/// [text] into its coefficient and constant, or returns `null` (D95).
///
/// Brackets round the whole rule or round a negative part (`53 + (-7n)`) and
/// a full stop at the end are allowed. Anything not simplified
/// (`3(n + 1) - 1`, `n + 2n`) is `null`.
(int coefficient, int constant)? parseLinearExpression(
  String text,
  String variable,
) {
  // `x` cannot be a multiplication sign when it is the letter.
  final times = '[×*·⋅${variable == 'x' ? '' : 'x'}]';
  final term = '(?:($_number) ?$times? ?)?$variable'
      '|$variable ?$times ?($_number)';
  final body = text
      .replaceFirst(_rulePrefix, '')
      .replaceFirst(RegExp(r' ?\.$'), '')
      .replaceFirstMapped(
        RegExp(r'\+ ?\( ?- ?([^()+-]+?) ?\)'),
        (m) => '+ -${m[1]}',
      )
      .replaceFirstMapped(
        RegExp(r'^(\( ?)?\( ?- ?([^()+-]+?) ?\)(?= ?[+-])'),
        (m) => '${m[1] ?? ''}-${m[2]}',
      )
      .replaceFirstMapped(RegExp(r'^\( ?([^()]+?) ?\)$'), (m) => m[1]!);

  int? signed(String? sign, String? digits) {
    final value = digits == null ? 1 : parseInteger(digits);
    // `+ -2` is minus two.
    return value == null || !(sign ?? '').contains('-') ? value : -value;
  }

  final termFirst = RegExp(
    '^([+-])? ?(?:$term)(?: ?(\\+ ?-|[+-]) ?($_number))?\$',
  ).firstMatch(body);
  if (termFirst != null) {
    final a = signed(termFirst[1], termFirst[2] ?? termFirst[3]);
    final b = termFirst[5] == null ? 0 : signed(termFirst[4], termFirst[5]);
    return a == null || b == null ? null : (a, b);
  }
  final numberFirst = RegExp(
    '^([+-])? ?($_number) ?(\\+ ?-|[+-]) ?(?:$term)\$',
  ).firstMatch(body);
  if (numberFirst == null) return null;
  final b = signed(numberFirst[1], numberFirst[2]);
  final a = signed(numberFirst[3], numberFirst[4] ?? numberFirst[5]);
  return a == null || b == null ? null : (a, b);
}

/// Parses a quadratic expression in [variable], such as `x² + 5x + 6`,
/// `6 + 5x + x^2` or `2x2 - 8x`, in normalised [text] into its numbers of
/// x², x and 1, or returns `null` (D98).
///
/// The parts may come in any order, but each kind only once, so an
/// expression that is not simplified is `null`.
(int a, int b, int c)? parseQuadraticExpression(String text, String variable) {
  final times = '[×*·⋅${variable == 'x' ? '' : 'x'}]';
  final part = RegExp(
    '^ ?([+-])? ?(?:(?:($_plainNumber) ?$times? ?)?'
    '($variable)( ?\\^ ?2|²|2)?(?![\\d²^])|($_plainNumber))(?= ?[+-]| ?\$)',
  );
  var rest = text.replaceFirst(RegExp(r' ?\.$'), '');
  final found = <int, int>{};
  while (rest.trim().isNotEmpty) {
    final match = part.firstMatch(rest);
    if (match == null) return null;
    // Every part after the first needs a sign.
    if (found.isNotEmpty && match[1] == null) return null;
    final power = match[3] == null ? 0 : (match[4] == null ? 1 : 2);
    final digits = match[2] ?? match[5];
    final value = digits == null ? 1 : parseInteger(digits);
    if (value == null || found.containsKey(power)) return null;
    found[power] = match[1] == '-' ? -value : value;
    rest = rest.substring(match.end);
  }
  return found.isEmpty ? null : (found[2] ?? 0, found[1] ?? 0, found[0] ?? 0);
}

const String _plainNumber = r'\d+(?:,\d{3})*';

/// Parses a product such as `3(2x + 5)`, `2x(x - 4)`, `(x+2)(x-3)` or
/// `(x + 3)²` in normalised [text], or returns `null` (D99).
///
/// The factors may come in any order. `variables` counts how many times
/// [variable] is a factor on its own.
({int factor, int variables, List<(int, int)> brackets})? parseProduct(
  String text,
  String variable,
) {
  final part = RegExp(
    '^ ?[×*·⋅]? ?(?:($_plainNumber)|($variable)(?!\\d)'
    '|\\(([^()]*)\\)( ?\\^ ?2|²)?)',
  );
  var rest = text.replaceFirst(RegExp(r' ?\.$'), '');
  var factor = 1;
  var variables = 0;
  final brackets = <(int, int)>[];
  while (rest.isNotEmpty) {
    final match = part.firstMatch(rest);
    if (match == null) return null;
    if (match[1] case final digits?) {
      final value = parseInteger(digits);
      // One number is enough: 2 × 3(x + 1) is not finished.
      if (value == null || factor != 1) return null;
      factor = value;
    } else if (match[2] != null) {
      variables++;
    } else {
      final bracket = parseLinearExpression(match[3]!.trim(), variable);
      if (bracket == null) return null;
      brackets.add(bracket);
      if (match[4] != null) brackets.add(bracket);
    }
    rest = rest.substring(match.end);
  }
  return brackets.isEmpty
      ? null
      : (factor: factor, variables: variables, brackets: brackets);
}

/// Splits typed solutions such as `x = 2 or x = -3`, `2, -3` or `±7` in
/// normalised [text] into the values, or returns `null` if one is missing
/// (D100).
List<String>? splitSolutions(String text, String variable) {
  final name = RegExp('^$variable ?[12₁₂]? ?= ?');
  final values = <String>[];
  for (final piece in text
      .replaceFirst(RegExp(r' ?\.$'), '')
      .split(RegExp(r' ?(?:,|;|\bor\b|\band\b) ?'))) {
    final value = normaliseInput(piece.replaceFirst(name, ''));
    if (value.isEmpty) return null;
    if (RegExp(r'^(?:±|\+/-|\+-) ?').firstMatch(value) case final sign?) {
      final size = value.substring(sign.end);
      if (!size.startsWith(RegExp(r'[\d.]'))) return null;
      values.addAll([size, '-$size']);
    } else {
      values.add(value);
    }
  }
  return values;
}
